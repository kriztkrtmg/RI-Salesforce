/**
 * @description REST endpoint for the Renegade policy-submission API.
 *              POST /api/v2/submissions                — full schema ingest (202 + submissionId)
 *              GET  /api/v2/submissions/{submissionId} — returns ingest status + per-policy results
 *
 *              Account + Contacts are created synchronously; each policy is enqueued into
 *              RI_SubmissionPolicyQueueable. Reads/writes use the Submission__c SObject
 *              (see ADR-011).
 */
@SuppressWarnings('PMD.AvoidGlobalModifier')
@RestResource(urlMapping='/api/v2/submissions/*')
global with sharing class RI_SubmissionRestApi {
    private static final String BASE_PATH = '/api/v2/submissions';

    @HttpPost
    global static void handlePost() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');

        try {
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();
            Logger.info('Received submission POST (' + rawBody.length() + ' bytes)');
            RI_SubmissionDTO dto = parseBody(rawBody);
            if (dto == null) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'Empty or invalid request body');
                return;
            }
            Map<String, Object> result = RI_SubmissionIngestService.ingest(dto, rawBody);
            Object cachedFlag = result.get('cached');
            Boolean cached = cachedFlag == true;
            RI_ResponseCode code = cached ? RI_ResponseCode.OK : RI_ResponseCode.PARTIAL_SUCCESS;
            sendSuccess(code, cached ? 'Submission already processed' : 'Submission accepted; policies queued', result);
        } catch (RI_SubmissionValidationException ve) {
            Logger.error('Submission POST validation: ' + ve.getMessage());
            sendValidationErrors(ve.getValidationErrors());
        } catch (Exception e) {
            Logger.error('Submission POST failure: ' + e.getMessage());
            sendError(e);
        } finally {
            Logger.saveLog();
        }
    }

    private static void sendValidationErrors(List<RI_SubmissionValidationException.ValidationError> errors) {
        List<RI_ApiError> apiErrors = new List<RI_ApiError>();
        for (RI_SubmissionValidationException.ValidationError e : errors) {
            apiErrors.add(new RI_ApiError(e.code, e.message, e.fields));
        }
        RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(RI_ResponseCode.BAD_REQUEST, apiErrors));
    }

    @HttpGet
    global static void handleGet() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            String submissionId = extractSubmissionId(req.requestURI);
            if (String.isBlank(submissionId)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'submissionId path parameter is required');
                return;
            }
            String trimmed = submissionId.trim();
            Boolean internalForm = RI_RestPathUtil.looksLikeInternalId(trimmed);
            String soql =
                'SELECT Id, Submission_External_Id__c, Ingest_Status__c, ' +
                'Policy_Outcomes_JSON__c, Canonical_Envelope_JSON__c, ' +
                'Duplicate_Summary_JSON__c, Raw_Payload_JSON__c, Account__c, ' +
                'Primary_Contact__c, Source__c, Channel__c, Agent_Code__c, ' +
                'Submitted_At__c, Remarks__c, API_Version__c, ' +
                'Cached_Replay_At__c, CreatedDate, LastModifiedDate ' +
                'FROM Submission__c ' +
                (internalForm
                    ? 'WHERE (Id = :trimmed OR Submission_External_Id__c = :trimmed) '
                    : 'WHERE Submission_External_Id__c = :trimmed ') +
                'LIMIT 1';
            List<Submission__c> found = Database.queryWithBinds(
                soql,
                new Map<String, Object>{ 'trimmed' => trimmed },
                AccessLevel.SYSTEM_MODE
            );
            if (found.isEmpty()) {
                sendError(RI_ResponseCode.NOT_FOUND, 'No submission with id ' + submissionId);
                return;
            }
            Submission__c env = found[0];
            sendSuccess(RI_ResponseCode.OK, 'ok', buildSubmissionDetail(env));
        } catch (Exception e) {
            Logger.error('Submission GET failure: ' + e.getMessage());
            sendError(e);
        } finally {
            Logger.saveLog();
        }
    }

    @TestVisible
    private static RI_SubmissionDTO parseBody(String rawBody) {
        if (String.isBlank(rawBody)) {
            return null;
        }
        String normalized = normalizeReservedKeys(rawBody);
        // Accept lookup-backed policy identity fields as either bare strings
        // (back-compat) or objects (symmetric with response).
        normalized = RI_SubmissionPolicyDTO.normalizeLookupRefs(normalized);
        try {
            return (RI_SubmissionDTO) JSON.deserialize(normalized, RI_SubmissionDTO.class);
        } catch (Exception e) {
            throw new RI_MissingParamException('Invalid JSON: ' + e.getMessage());
        }
    }

    /**
     * @description Renames JSON keys whose names collide with Apex reserved words before
     *              typed deserialization. The DTO fields carry the renamed forms.
     */
    public static String normalizeReservedKeys(String body) {
        if (body == null) {
            return body;
        }
        String out = body;
        out = out.replaceAll('"currency"\\s*:', '"currencyIso":');
        out = out.replaceAll('"limit"\\s*:', '"limit_x":');
        out = out.replaceAll('"use"\\s*:', '"use_x":');
        return out;
    }

    @TestVisible
    private static String extractSubmissionId(String uri) {
        if (String.isBlank(uri)) {
            return null;
        }
        String tail = uri.substringAfter(BASE_PATH);
        if (String.isBlank(tail)) {
            return null;
        }
        if (tail.startsWith('/')) {
            tail = tail.substring(1);
        }
        if (tail.endsWith('/')) {
            tail = tail.substring(0, tail.length() - 1);
        }
        return String.isBlank(tail) ? null : tail;
    }

    private static Object parseJsonSafe(String val) {
        if (String.isBlank(val)) {
            return new List<Object>();
        }
        try {
            return JSON.deserializeUntyped(val);
        } catch (Exception e) {
            return val;
        }
    }

    /**
     * @description Builds the SubmissionDetail response body from a Submission__c
     *              envelope. Replays the canonicalized envelope (Phase 6 / ADR-010)
     *              when available and augments it with ingest metadata and
     *              per-policy outcomes. Falls back to the raw payload with a
     *              warning when the canonical cache is empty.
     */
    @TestVisible
    private static Map<String, Object> buildSubmissionDetail(Submission__c env) {
        Map<String, Object> result = new Map<String, Object>();
        result.put('submissionId', env.Submission_External_Id__c);
        result.put('envelopeId', env.Id);
        result.put('accountId', env.Account__c);
        result.put('ingestStatus', env.Ingest_Status__c);
        result.put('source', env.Source__c);
        result.put('channel', env.Channel__c);
        result.put('agentCode', env.Agent_Code__c);
        result.put('submittedAt', env.Submitted_At__c);
        result.put('remarks', env.Remarks__c);
        result.put('apiVersion', env.API_Version__c);
        result.put('createdAt', env.CreatedDate);
        result.put('updatedAt', env.LastModifiedDate);

        Boolean usingCache = String.isNotBlank(env.Canonical_Envelope_JSON__c);
        result.put('dataSource', usingCache ? 'cached' : 'reconstructed');

        if (usingCache) {
            Object canonical = parseJsonSafe(env.Canonical_Envelope_JSON__c);
            if (canonical instanceof Map<String, Object>) {
                Map<String, Object> envelope = (Map<String, Object>) canonical;
                if (envelope.containsKey('account')) {
                    result.put('account', envelope.get('account'));
                }
                if (envelope.containsKey('business')) {
                    result.put('business', envelope.get('business'));
                }
                if (envelope.containsKey('contacts')) {
                    result.put('contacts', envelope.get('contacts'));
                }
                if (envelope.containsKey('policies')) {
                    result.put('policies', envelope.get('policies'));
                }
                if (envelope.containsKey('submission')) {
                    result.put('submission', envelope.get('submission'));
                }
            }
        } else if (String.isNotBlank(env.Raw_Payload_JSON__c)) {
            // Graceful-degradation fallback per ADR-010 D5.
            result.put('rawPayload', parseJsonSafe(env.Raw_Payload_JSON__c));
        }

        result.put('policyOutcomes', parseJsonSafe(env.Policy_Outcomes_JSON__c));
        if (String.isNotBlank(env.Duplicate_Summary_JSON__c)) {
            result.put('duplicates', parseJsonSafe(env.Duplicate_Summary_JSON__c));
        }

        // Enriched live-state blocks: the original envelope above replays what
        // the caller sent at ingest time. These additional blocks surface the
        // CURRENT persisted state (account + policies with rep-info objects,
        // branch metadata, status, premium) so a single read returns both the
        // audit trail and the live view.
        attachCurrentSnapshots(result, env);
        return result;
    }

    private static void attachCurrentSnapshots(Map<String, Object> result, Submission__c env) {
        if (env.Account__c == null) {
            return;
        }
        try {
            // Live account snapshot, projected through RI_AccountReadDTO so the
            // shape matches GET /accounts/{accountId} exactly (UserRef rep info
            // with phone + 8x8 agent id, recordType, business block, etc.).
            List<Account> accts = [
                SELECT Legacy_AccountId__c
                FROM Account
                WHERE Id = :env.Account__c
                LIMIT 1
            ];
            if (!accts.isEmpty() && String.isNotBlank(accts[0].Legacy_AccountId__c)) {
                Account live = RI_AccountService.read(accts[0].Legacy_AccountId__c);
                result.put('currentAccount', RI_AccountReadDTO.fromRecordWithContacts(live));
            }
        } catch (Exception ignored) {
            // Live-state enrichment is best-effort; the replayed envelope
            // already provides the audit view if the live read fails.
        }
        try {
            // Live policy snapshots for every policy linked back to this
            // submission envelope. Each carries the full Phase-A projection
            // (UserRef rep info, AgencyMetaRef branch metadata, lookup objects).
            List<VRNA__Policy__c> linked = RI_PolicyApiService.findBySubmissionId(env.Id);
            if (!linked.isEmpty()) {
                result.put('currentPolicies', RI_PolicyReadDTO.fromRecords(linked));
            }
        } catch (Exception ignored) {
            // Same best-effort policy as above.
        }
    }

    private static void sendSuccess(RI_ResponseCode code, String message, Map<String, Object> data) {
        RI_SuccessResponse resp = new RI_SuccessResponse(code);
        resp.setMessage(message);
        resp.setData(data);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendError(Exception e) {
        RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(e));
    }

    private static void sendError(RI_ResponseCode code, String message) {
        CalloutException e = new CalloutException(message);
        RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(code, new List<RI_ApiError>{ new RI_ApiError(e) }));
    }
}
