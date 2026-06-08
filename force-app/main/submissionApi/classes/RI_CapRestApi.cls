/**
 * @description REST endpoint for the CAP (Carrier Application Platform) API.
 *              POST  /api/v2/cap                              — ingest the CAP envelope
 *                  (account + business + contacts + policies + submission meta + underwriting + callbackUrl).
 *                  Idempotent on the natural-key hash of the envelope — same hash returns
 *                  the existing Submission__c.Id without modification.
 *              GET   /api/v2/cap/{accountId}                  — returns the merged CAP envelope:
 *                  account, business, contacts[], policies[] live state overlaid
 *                  on the most recent ingest snapshot.
 *              GET   /api/v2/cap/submissions/{id}             — returns the same envelope shape
 *                  keyed by Submission__c.Id OR External_Submission_Id__c (caller-supplied
 *                  xSubmissionId). Auto-detects which key was supplied.
 *              GET   /api/v2/cap/list                         — paged envelopes.
 *              POST  /api/v2/cap/search                       — multi-criteria search.
 *              PATCH /api/v2/cap/submissions/{salesforceId}   — update an existing Submission__c
 *                  by SF Id. Mutable fields: status, remarks.
 *
 *              Support-only operations (callback retry) live in
 *              RI_CapSupportRestApi at /api/v2/cap/support/* — separate class
 *              with its own class-access permission boundary, granted only
 *              by RI_CAP_Support_User.
 *
 *              Account + Contacts are created synchronously; each policy is enqueued
 *              into RI_CapPolicyQueueable.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier')
@RestResource(urlMapping='/api/v2/cap/*')
global with sharing class RI_CapRestApi {
    private static final String BASE_PATH = '/api/v2/cap';

    @HttpPost
    global static void handlePost() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');

        try {
            String tail = extractAccountId(req.requestURI);
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();
            if ('search'.equalsIgnoreCase(tail)) {
                handleSearch(rawBody);
                return;
            }
            Logger.info('Received CAP POST (' + rawBody.length() + ' bytes)');
            RI_CapDTO dto = parseBody(rawBody);
            if (dto == null) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'Empty or invalid request body');
                return;
            }
            Map<String, Object> result = RI_CapIngestService.ingest(dto, rawBody);
            Object idempotentFlag = result.get('idempotent');
            Boolean idempotent = idempotentFlag == true;
            RI_ResponseCode code = idempotent ? RI_ResponseCode.OK : RI_ResponseCode.PARTIAL_SUCCESS;
            // Schema v2: enrich the POST response with the same detail shape
            // GET emits, so consumers see the full echoed envelope (submission
            // metadata, account, business, contacts, policies, underwriting,
            // callbacks) without a follow-up GET round-trip.
            Map<String, Object> body = enrichPostResponse(result);
            sendSuccess(
                code,
                idempotent
                    ? 'CAP envelope already exists; returning existing Submission Id'
                    : 'CAP envelope accepted; policies queued',
                body
            );
        } catch (RI_CapValidationException ve) {
            Logger.error('CAP POST validation: ' + ve.getMessage());
            sendValidationErrors(ve.getValidationErrors());
        } catch (Exception e) {
            Logger.error('CAP POST failure: ' + e.getMessage());
            sendError(e);
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Search for matching CAP envelopes (accounts). Body accepts
     *              any of: phone, accountId, firstName, lastName, name (full
     *              text), email, dateOfBirth, businessName (DBA / legal name),
     *              fein, branch, agency, dotNumber, mcNumber.
     *              Designed for MCP receptionist-style multi-criteria lookups.
     */
    private static void handleSearch(String rawBody) {
        Map<String, Object> criteria;
        try {
            criteria = String.isBlank(rawBody)
                ? new Map<String, Object>()
                : (Map<String, Object>) JSON.deserializeUntyped(rawBody);
        } catch (Exception e) {
            sendError(RI_ResponseCode.BAD_REQUEST, 'Invalid JSON body for search');
            return;
        }
        Map<String, Object> result = RI_CapSearchService.search(criteria);
        sendSuccess(RI_ResponseCode.OK, 'ok', result);
    }

    private static void sendValidationErrors(List<RI_CapValidationException.ValidationError> errors) {
        List<RI_ApiError> apiErrors = new List<RI_ApiError>();
        for (RI_CapValidationException.ValidationError e : errors) {
            apiErrors.add(new RI_ApiError(e.code, e.message, e.fields));
        }
        RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(RI_ResponseCode.BAD_REQUEST, apiErrors));
    }

    @HttpGet
    global static void handleGet() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            // Sub-route: GET /api/v2/cap/submissions/{id}
            // {id} may be a Salesforce Submission__c.Id OR an xSubmissionId
            // (External_Submission_Id__c). Detected and dispatched before the
            // accountId branch so the {accountId} path stays unambiguous.
            String submissionsTail = extractSubmissionSfId(req.requestURI);
            if (String.isNotBlank(submissionsTail)) {
                getSubmissionByIdOrExternal(submissionsTail);
                return;
            }

            String accountId = extractAccountId(req.requestURI);
            if (String.isBlank(accountId)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'accountId path parameter is required');
                return;
            }
            if ('list'.equalsIgnoreCase(accountId)) {
                Map<String, String> params = req.params == null ? new Map<String, String>() : req.params;
                // GET /cap/list forwards a small set of filter params into the
                // shared search() pipeline so paged listing supports the same
                // criteria the POST /cap/search body does (envelope-narrowing).
                Map<String, Object> criteria = new Map<String, Object>();
                criteria.put('limit', parseIntParam(params, 'limit'));
                criteria.put('offset', parseIntParam(params, 'offset'));
                if (params.containsKey('isActive')) {
                    criteria.put('isActive', params.get('isActive'));
                }
                Map<String, Object> result = RI_CapSearchService.search(criteria);
                sendSuccess(RI_ResponseCode.OK, 'ok', result);
                return;
            }
            // Resolve to the SF Account Id either by external id or internal id.
            // Delegates to RI_AccountService.read() (`without sharing`) so
            // integration users on tight sharing configs can still resolve
            // accounts they own policies for. This class is `with sharing`,
            // so an inline SOQL — even with AccessLevel.SYSTEM_MODE — would
            // still enforce sharing and 404 on accounts outside the running
            // user's role hierarchy / sharing set.
            Id accountSfId;
            try {
                accountSfId = RI_AccountService.read(accountId.trim()).Id;
            } catch (RI_ConflictException notFound) {
                sendError(RI_ResponseCode.NOT_FOUND, 'No account with id ' + accountId);
                return;
            }

            // Latest Submission__c snapshot for this account (the ingest audit
            // record). If none, the envelope is built from live state only.
            List<Submission__c> snapshots = [
                SELECT
                    Id,
                    Natural_Key_Hash__c,
                    Status__c,
                    Policy_Outcomes_JSON__c,
                    Raw_Payload_JSON__c,
                    Account__c,
                    Underwriting__c,
                    Source__c,
                    Channel__c,
                    Agent_Code__c,
                    Submitted_At__c,
                    Remarks__c,
                    External_Submission_Id__c,
                    CreatedDate,
                    LastModifiedDate
                FROM Submission__c
                WHERE Account__c = :accountSfId
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];
            Map<String, Object> body = snapshots.isEmpty()
                ? buildLiveOnlyDetail(accountSfId)
                : buildSubmissionDetail(snapshots[0]);
            sendSuccess(RI_ResponseCode.OK, 'ok', body);
        } catch (Exception e) {
            Logger.error('CAP GET failure: ' + e.getMessage());
            sendError(e);
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Builds a CAP envelope when no Submission__c snapshot exists
     *              yet (account-only or live policies/contacts attached
     *              outside the CAP ingest path). Goes through the same merge
     *              code as a normal GET so the shape is identical, just with
     *              empty ingest metadata.
     */
    private static Map<String, Object> buildLiveOnlyDetail(Id accountSfId) {
        Submission__c stub = new Submission__c(Account__c = accountSfId);
        return buildSubmissionDetail(stub);
    }

    // Last sanitization summary from parseBody — surfaced as a response warning
    // when the typed deserialize succeeds. Reset at the top of every parseBody call.
    @TestVisible
    private static List<String> lastDroppedFields;

    @TestVisible
    private static RI_CapDTO parseBody(String rawBody) {
        lastDroppedFields = null;
        if (String.isBlank(rawBody)) {
            return null;
        }

        // Phase 1: permissive sanitization. Apex `JSON.deserialize` is strict on
        // unknown fields with no toggle; we pre-parse to an untyped Map, drop
        // unknown keys per the DTO shape registry, then re-serialize for typed
        // deserialize. Dropped keys are surfaced as a non-fatal warning.
        Map<String, Object> untyped;
        try {
            Object parsed = JSON.deserializeUntyped(rawBody);
            if (!(parsed instanceof Map<String, Object>)) {
                throw new RI_MissingParamException('Invalid JSON: request body must be a JSON object');
            }
            untyped = (Map<String, Object>) parsed;
        } catch (RI_MissingParamException reraise) {
            throw reraise;
        } catch (Exception parseEx) {
            throw new RI_MissingParamException('Invalid JSON: could not parse request body — ' + parseEx.getMessage());
        }
        RI_CapJsonSanitizer.SanitizationResult clean = RI_CapJsonSanitizer.sanitize(untyped);
        lastDroppedFields = clean.droppedFields;
        if (!clean.droppedFields.isEmpty()) {
            Logger.warn(
                'CAP request body contained ' +
                    clean.droppedFields.size() +
                    ' unknown field(s); dropped silently: ' +
                    String.join(clean.droppedFields, ', ')
            );
        }

        // Phase 2: lift `underwriting` out of the cleaned envelope BEFORE typed
        // deserialize. Apex JSON.deserialize cannot reliably bind a typed
        // `Map<String, Object>` field when the JSON values are heterogeneous
        // (booleans + numbers + strings) — it throws "Apex Type unsupported in
        // JSON: Object". Stash it here and re-attach after the typed pass.
        Map<String, Object> underwritingDetour = null;
        if (
            clean.cleaned != null &&
            clean.cleaned.containsKey('underwriting') &&
            clean.cleaned.get('underwriting') instanceof Map<String, Object>
        ) {
            underwritingDetour = (Map<String, Object>) clean.cleaned.get('underwriting');
            clean.cleaned.remove('underwriting');
        }

        // Phase 3: reserved-key + lookup-ref normalization (existing behavior).
        String normalized = normalizeReservedKeys(JSON.serialize(clean.cleaned));
        normalized = RI_CapPolicyDTO.normalizeLookupRefs(normalized);

        // Phase 4: typed deserialize. With the sanitizer in front and underwriting
        // detoured, unknown-field errors and the Map<String,Object> binding bug
        // are both off the table; remaining failures are type-mismatches (e.g.
        // caller sent a string where a Decimal is expected). Surface those as a
        // user-friendly 400 naming the parser-reported reason.
        RI_CapDTO dto;
        try {
            dto = (RI_CapDTO) JSON.deserialize(normalized, RI_CapDTO.class);
        } catch (Exception e) {
            throw new RI_MissingParamException(buildFriendlyDeserializeError(e, clean.droppedFields));
        }

        // Phase 5: re-attach the detoured underwriting map directly (no typed
        // deserialize). The Apex Map<String,Object> field accepts the untyped
        // Map as-is, so downstream consumers see the same shape callers sent.
        if (underwritingDetour != null) {
            dto.underwriting = underwritingDetour;
        }
        return dto;
    }

    /**
     * @description Builds a caller-friendly error message for a typed-deserialize
     *              failure. Apex's native messages are terse and frequently fail
     *              to name the offending field path; this wrapper adds context.
     */
    private static String buildFriendlyDeserializeError(Exception e, List<String> droppedFields) {
        String raw = e.getMessage() == null ? '(no message)' : e.getMessage();
        String guidance;
        if (raw.contains('Apex Type unsupported in JSON: Object')) {
            guidance =
                'A field value has an unexpected nested-object shape. ' +
                'Check that every object-valued field matches its schema (e.g. ' +
                '`vehicles[].garageAddress`, `account.mailingAddress`).';
        } else if (raw.contains('Illegal value for primitive') || raw.contains('Cannot deserialize instance')) {
            guidance =
                'A field value has the wrong primitive type (e.g. a string where a ' +
                'number or boolean is expected). Check numeric and boolean fields.';
        } else if (raw.contains('Unexpected character')) {
            guidance =
                'The request body is not valid JSON. Check for trailing commas, ' +
                'unquoted keys, or unclosed braces.';
        } else {
            guidance = 'See `parserError` for the raw Apex parser message.';
        }
        String suffix = (droppedFields != null && !droppedFields.isEmpty())
            ? ' Note: ' +
              droppedFields.size() +
              ' unknown field(s) were dropped before parsing: ' +
              String.join(droppedFields, ', ') +
              '.'
            : '';
        return 'Request body does not match the CAP schema. ' + guidance + ' parserError=' + raw + suffix;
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

    private static Integer parseIntParam(Map<String, String> params, String key) {
        String v = params.get(key);
        if (String.isBlank(v)) {
            return null;
        }
        try {
            return Integer.valueOf(v);
        } catch (Exception e) {
            return null;
        }
    }

    @TestVisible
    private static String extractAccountId(String uri) {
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
    /**
     * @description Wrapper for the list/search service to reuse the merged
     *              envelope shape without exposing the internal name.
     */
    public static Map<String, Object> buildDetailForExternalCaller(Submission__c env) {
        return buildSubmissionDetail(env);
    }

    /**
     * @description Resolves a Submission by Salesforce Id OR external id
     *              (xSubmissionId / External_Submission_Id__c) and emits the
     *              same envelope shape as GET /api/v2/cap/{accountId}.
     *
     *              Single SOQL with an OR filter — Submission__c.Id and
     *              External_Submission_Id__c are both unique-enough that one
     *              hit is the expected outcome. LIMIT 2 used so we can detect
     *              accidental duplicates on External_Submission_Id__c and
     *              treat them deterministically (most-recently-created wins,
     *              matching the existing accountId GET behavior).
     */
    @TestVisible
    private static void getSubmissionByIdOrExternal(String id) {
        String trimmed = id == null ? null : id.trim();
        if (String.isBlank(trimmed)) {
            sendError(RI_ResponseCode.BAD_REQUEST, 'submissionId path parameter is required');
            return;
        }
        List<Submission__c> envs = [
            SELECT
                Id,
                Natural_Key_Hash__c,
                Status__c,
                Policy_Outcomes_JSON__c,
                Raw_Payload_JSON__c,
                Account__c,
                Underwriting__c,
                Source__c,
                Channel__c,
                Agent_Code__c,
                Submitted_At__c,
                Remarks__c,
                External_Submission_Id__c,
                CreatedDate,
                LastModifiedDate
            FROM Submission__c
            WHERE Id = :trimmed OR External_Submission_Id__c = :trimmed
            ORDER BY CreatedDate DESC
            LIMIT 2
        ];
        if (envs.isEmpty()) {
            sendError(RI_ResponseCode.NOT_FOUND, 'No submission with id ' + trimmed);
            return;
        }
        sendSuccess(RI_ResponseCode.OK, 'ok', buildSubmissionDetail(envs[0]));
    }

    /**
     * @description Schema-v2 POST response augmentation. Takes the lean
     *              ingest result map (submissionId, accountId, underwritingId,
     *              contactIds, policyJobIds, status, idempotent) and re-emits
     *              it as a full SubmissionDetail by loading the freshly-written
     *              Submission__c and running it through buildSubmissionDetail —
     *              the same shape GET /api/v2/cap/{accountId} returns.
     *
     *              The ingest-only keys (contactIds, policyJobIds, idempotent)
     *              are carried over so the response still surfaces the
     *              per-call signal the caller needs (e.g., "this was idempotent",
     *              "here are the contact Salesforce Ids", "here are the
     *              queued policy job Ids").
     *
     *              Falls back to the lean ingest result if the freshly-written
     *              envelope can't be re-queried (defensive — shouldn't happen).
     */
    @TestVisible
    private static Map<String, Object> enrichPostResponse(Map<String, Object> ingestResult) {
        Object submissionIdObj = ingestResult == null ? null : ingestResult.get('submissionId');
        if (submissionIdObj == null) {
            return ingestResult;
        }
        Id submissionId = (Id) submissionIdObj;
        List<Submission__c> envs = [
            SELECT
                Id,
                Account__c,
                Underwriting__c,
                Status__c,
                Source__c,
                Channel__c,
                Agent_Code__c,
                Submitted_At__c,
                Remarks__c,
                Raw_Payload_JSON__c,
                Policy_Outcomes_JSON__c,
                External_Submission_Id__c,
                CreatedDate,
                LastModifiedDate
            FROM Submission__c
            WHERE Id = :submissionId
            LIMIT 1
        ];
        if (envs.isEmpty()) {
            return ingestResult;
        }
        Map<String, Object> detail = buildSubmissionDetail(envs[0]);
        for (
            String key : new List<String>{
                'contactIds',
                'policyJobIds',
                'idempotent',
                'contactOutcomes', // per-contact insert outcomes (surfaces silent failures)
                'retriedPolicyIndices' // populated when idempotent retry re-enqueues failed policies
            }
        ) {
            if (ingestResult.containsKey(key)) {
                detail.put(key, ingestResult.get(key));
            }
        }
        return detail;
    }

    @TestVisible
    private static Map<String, Object> buildSubmissionDetail(Submission__c env) {
        Map<String, Object> result = new Map<String, Object>();
        // Top-level identity + lifecycle. `submissionId` is the Salesforce Id.
        // Per-entity timestamps live on each entity's own block (account.createdAt,
        // policies[i].createdAt, etc.); submission timestamps live under
        // `data.submission` to avoid duplication at the envelope root.
        result.put('submissionId', env.Id);
        result.put('accountId', env.Account__c);
        result.put('underwritingId', env.Underwriting__c);
        result.put('status', env.Status__c);

        // schema v2: Canonical_Envelope_JSON__c is gone — reconstruct from raw
        // payload only. The DTO replay is no longer cached separately.
        Boolean hasRaw = String.isNotBlank(env.Raw_Payload_JSON__c);
        result.put('dataSource', hasRaw ? 'raw_payload' : 'live_state_only');

        if (hasRaw) {
            Object replay = parseJsonSafe(env.Raw_Payload_JSON__c);
            if (replay instanceof Map<String, Object>) {
                Map<String, Object> envelope = (Map<String, Object>) replay;
                // Replay account / business / contacts / policies / submission
                // from the inbound body. `business` is a top-level sibling of
                // `account` to mirror the POST request shape; `overlayLiveState`
                // refreshes it from the current Account record below.
                for (String key : new List<String>{ 'account', 'business', 'contacts', 'policies', 'submission' }) {
                    if (envelope.containsKey(key)) {
                        result.put(key, envelope.get(key));
                    }
                }
            }
        }

        // Merge canonical submission fields (server values + server-managed
        // timestamps) onto whatever the raw-payload replay produced for the
        // `submission` block. Caller-supplied submissionId / submittedAt are
        // overwritten with the server-authoritative SF Id and DateTime. Per
        // memory feedback_cap_api_no_legacy_ids: server owns identity.
        Map<String, Object> submissionBlock = (result.get('submission') instanceof Map<String, Object>)
            ? (Map<String, Object>) result.get('submission')
            : new Map<String, Object>();
        submissionBlock.put('submissionId', env.Id);
        submissionBlock.put('source', env.Source__c);
        submissionBlock.put('channel', env.Channel__c);
        submissionBlock.put('agentCode', env.Agent_Code__c);
        submissionBlock.put('submittedAt', env.Submitted_At__c);
        submissionBlock.put('remarks', env.Remarks__c);
        // Echo the caller-supplied submission correlation id back so the
        // caller can reconcile against its own ledger. Internal-only — never
        // overwrites the SF-owned identity fields.
        if (String.isNotBlank(env.External_Submission_Id__c)) {
            submissionBlock.put('xSubmissionId', env.External_Submission_Id__c);
        }
        submissionBlock.put('createdAt', env.CreatedDate);
        submissionBlock.put('updatedAt', env.LastModifiedDate);
        result.put('submission', submissionBlock);

        result.put('policyOutcomes', parseJsonSafe(env.Policy_Outcomes_JSON__c));

        // Schema v2: expand the linked Underwriting_Disclosure__c into a
        // key/value map under `underwriting`, mirroring the shape the POST
        // body accepts. Null when no disclosure or no attributes.
        if (env.Underwriting__c != null) {
            Map<String, String> uwAttrs = RI_CapUnderwritingService.load(env.Underwriting__c);
            if (uwAttrs != null) {
                result.put('underwriting', uwAttrs);
            }
        }

        // Schema v2: surface the outbound webhook delivery history under
        // `callbacks` so consumers can see what was attempted/sent. Each
        // entry is a lightweight summary (Request_Payload__c / Response_Body__c
        // are intentionally omitted to keep the response size bounded).
        if (env.Id != null) {
            List<Map<String, Object>> callbacks = RI_CallbackService.loadForParent(env.Id);
            if (callbacks != null) {
                result.put('callbacks', callbacks);
            }
        }

        // Replace the input-envelope replay with live snapshots so callers see
        // ONE `account` and `policies` block — the current persisted state with
        // full rep info, agency metadata, status, premium, etc. The input
        // envelope remains available on the underlying submission record for
        // anyone who needs the audit replay.
        overlayLiveState(result, env);
        return result;
    }

    private static void overlayLiveState(Map<String, Object> result, Submission__c env) {
        if (env.Account__c == null) {
            return;
        }
        // ---- Account + Business: merge live snapshot onto the input replay -----
        try {
            // Resolve via RI_AccountService.findManyByIds (`without sharing`)
            // so integration users with tight sharing configs can still read
            // accounts their policies link to. An inline SOQL inside this
            // `with sharing` class would silently miss those rows.
            List<Account> accts = RI_AccountService.findManyByIds(new Set<Id>{ env.Account__c });
            if (!accts.isEmpty()) {
                Account live = accts[0];
                Map<String, Object> liveMap = toMap(RI_AccountReadDTO.fromRecordWithContacts(live));
                Object existing = result.get('account');
                Map<String, Object> base = (existing instanceof Map<String, Object>)
                    ? (Map<String, Object>) existing
                    : new Map<String, Object>();
                result.put('account', mergeMap(base, liveMap));

                // Refresh top-level `business` from the live account record
                // (it's a sibling of `account` at the envelope root, mirroring
                // the POST request shape).
                RI_AccountReadDTO.BusinessProjection liveBiz = RI_AccountReadDTO.projectBusiness(live);
                if (liveBiz != null) {
                    result.put('business', toMap(liveBiz));
                }
            }
        } catch (Exception ignored) {
            // Best-effort; the input replay stays if the live read fails.
        }
        // ---- Contacts: match by contactId, merge live onto input -------------
        try {
            // Same rationale as the Account read above — route through the
            // `without sharing` ContactService so sharing doesn't drop rows.
            List<Contact> liveContacts = RI_ContactService.findByAccountIds(new Set<Id>{ env.Account__c });
            if (!liveContacts.isEmpty()) {
                // Index live records by both contactId AND email (lowercased).
                // Raw-payload echoes never carry contactId, so matching only on
                // Id appends raw + live as separate entries — duplicates on the
                // wire. Email gives us a natural-key fallback for that case.
                Map<String, Map<String, Object>> liveByContactId = new Map<String, Map<String, Object>>();
                Map<String, Map<String, Object>> liveByEmailLower = new Map<String, Map<String, Object>>();
                for (RI_ContactReadDTO dto : RI_ContactReadDTO.fromRecords(liveContacts)) {
                    Map<String, Object> liveMap = toMap(dto);
                    String cid = (String) liveMap.get('contactId');
                    if (String.isNotBlank(cid)) {
                        liveByContactId.put(cid, liveMap);
                    }
                    String email = (String) liveMap.get('email');
                    if (String.isNotBlank(email)) {
                        liveByEmailLower.put(email.toLowerCase(), liveMap);
                    }
                }
                List<Map<String, Object>> mergedContacts = new List<Map<String, Object>>();
                Set<String> mergedCids = new Set<String>();
                Object inputContacts = result.get('contacts');
                if (inputContacts instanceof List<Object>) {
                    for (Object item : (List<Object>) inputContacts) {
                        if (!(item instanceof Map<String, Object>)) {
                            continue;
                        }
                        Map<String, Object> inputContact = (Map<String, Object>) item;
                        String cid = (String) inputContact.get('contactId');
                        String email = (String) inputContact.get('email');
                        Map<String, Object> liveMap = null;
                        if (String.isNotBlank(cid)) {
                            liveMap = liveByContactId.get(cid);
                        }
                        if (liveMap == null && String.isNotBlank(email)) {
                            liveMap = liveByEmailLower.get(email.toLowerCase());
                        }
                        if (liveMap == null) {
                            mergedContacts.add(inputContact);
                        } else {
                            mergedContacts.add(mergeMap(inputContact, liveMap));
                            String liveCid = (String) liveMap.get('contactId');
                            if (String.isNotBlank(liveCid)) {
                                mergedCids.add(liveCid);
                            }
                        }
                    }
                }
                for (String cid : liveByContactId.keySet()) {
                    if (!mergedCids.contains(cid)) {
                        mergedContacts.add(liveByContactId.get(cid));
                    }
                }
                result.put('contacts', mergedContacts);
            }
        } catch (Exception ignored) {
            // Best-effort.
        }
        // ---- Policies: match by policyId, merge live onto input ---------------
        try {
            List<VRNA__Policy__c> linked = RI_PolicyApiService.findByAccountSfId(env.Account__c);
            if (linked.isEmpty()) {
                return;
            }
            // Bulk-load LOB child records (drivers, vehicles, coverages,
            // property, locations, beneficiaries, quotedCarriers) for all
            // policies on this account in 7 SOQLs so the live read carries
            // the same shape `/cap/list` and `/cap/search` produce.
            Set<Id> policyIds = new Set<Id>();
            for (VRNA__Policy__c p : linked) {
                policyIds.add(p.Id);
            }
            Map<Id, RI_PolicyReadDTO.LobChildren> lobByPolicyId = RI_CapSearchService.loadLobChildrenByPolicy(
                policyIds
            );
            // Agency_Meta__c keyed by branch for the same reason — drop into
            // the policy projection without a per-row SOQL.
            Set<String> branches = new Set<String>();
            for (VRNA__Policy__c p : linked) {
                if (String.isNotBlank(p.VRNA__Branch__c)) {
                    branches.add(p.VRNA__Branch__c);
                }
            }
            Map<String, Agency_Meta__c> agencyMetaByBranch = new Map<String, Agency_Meta__c>();
            if (!branches.isEmpty()) {
                try {
                    for (Agency_Meta__c m : [
                        SELECT
                            Agency_Name__c,
                            Phone__c,
                            Timing__c,
                            Assignment_Type__c,
                            Insured_Communication__c,
                            OB_Queue_Id__c
                        FROM Agency_Meta__c
                        WHERE Agency_Name__c IN :branches
                    ]) {
                        agencyMetaByBranch.put(m.Agency_Name__c, m);
                    }
                } catch (Exception ignored) {
                    // Best-effort; policy block still renders without agencyMeta.
                }
            }
            // Index live snapshots by both policyId AND policyNumber. Raw-payload
            // echoes don't carry policyId, so matching only on Id appends raw +
            // live as separate entries. policyNumber gives a natural-key fallback.
            Map<String, Map<String, Object>> liveByPolicyId = new Map<String, Map<String, Object>>();
            Map<String, Map<String, Object>> liveByPolicyNumber = new Map<String, Map<String, Object>>();
            for (RI_PolicyReadDTO dto : RI_PolicyReadDTO.fromRecords(linked, agencyMetaByBranch, lobByPolicyId)) {
                Map<String, Object> liveMap = toMap(dto);
                String pid = (String) liveMap.get('policyId');
                if (String.isNotBlank(pid)) {
                    liveByPolicyId.put(pid, liveMap);
                }
                String pnum = (String) liveMap.get('policyNumber');
                if (String.isNotBlank(pnum)) {
                    liveByPolicyNumber.put(pnum, liveMap);
                }
            }
            List<Map<String, Object>> mergedPolicies = new List<Map<String, Object>>();
            Set<String> mergedPids = new Set<String>();
            // Start from the input replay, overlay matching live snapshot on each.
            Object inputPolicies = result.get('policies');
            if (inputPolicies instanceof List<Object>) {
                for (Object item : (List<Object>) inputPolicies) {
                    if (!(item instanceof Map<String, Object>)) {
                        continue;
                    }
                    Map<String, Object> inputPolicy = (Map<String, Object>) item;
                    String pid = (String) inputPolicy.get('policyId');
                    String pnum = (String) inputPolicy.get('policyNumber');
                    Map<String, Object> liveMap = null;
                    if (String.isNotBlank(pid)) {
                        liveMap = liveByPolicyId.get(pid);
                    }
                    if (liveMap == null && String.isNotBlank(pnum)) {
                        liveMap = liveByPolicyNumber.get(pnum);
                    }
                    if (liveMap == null) {
                        mergedPolicies.add(inputPolicy);
                    } else {
                        mergedPolicies.add(mergeMap(inputPolicy, liveMap));
                        String livePid = (String) liveMap.get('policyId');
                        if (String.isNotBlank(livePid)) {
                            mergedPids.add(livePid);
                        }
                    }
                }
            }
            // Append any live policies that weren't in the input replay (e.g.,
            // ingested via a separate POST /policies after the submission).
            for (String pid : liveByPolicyId.keySet()) {
                if (!mergedPids.contains(pid)) {
                    mergedPolicies.add(liveByPolicyId.get(pid));
                }
            }
            result.put('policies', mergedPolicies);
        } catch (Exception ignored) {
            // Best-effort; falls back to whatever was in result['policies'].
        }
        enrichPoliciesWithSubStatus(result, env);
    }

    /**
     * After live overlay, decorate each policies[] entry with its current
     * AH-facing subStatus (from RI_Submission_Policy_Status__c.Status__c)
     * and the caller-supplied xPolicyId correlation. Matches links to
     * policies by Salesforce policyId. Best-effort — silent failure leaves
     * mergedPolicies unchanged.
     */
    private static void enrichPoliciesWithSubStatus(Map<String, Object> result, Submission__c env) {
        try {
            if (env == null || env.Id == null) {
                return;
            }
            Object policiesObj = result.get('policies');
            if (!(policiesObj instanceof List<Object>)) {
                return;
            }
            List<RI_Submission_Policy_Status__c> links = RI_SubmissionPolicyStatusSelector.bySubmissionId(env.Id);
            if (links == null || links.isEmpty()) {
                return;
            }
            Map<String, RI_Submission_Policy_Status__c> linkByPolicyId = new Map<String, RI_Submission_Policy_Status__c>();
            for (RI_Submission_Policy_Status__c link : links) {
                if (link.Policy__c != null) {
                    linkByPolicyId.put(String.valueOf(link.Policy__c), link);
                }
            }
            for (Object item : (List<Object>) policiesObj) {
                if (!(item instanceof Map<String, Object>)) {
                    continue;
                }
                Map<String, Object> entry = (Map<String, Object>) item;
                String pid = entry.get('policyId') == null ? null : String.valueOf(entry.get('policyId'));
                if (String.isBlank(pid) || !linkByPolicyId.containsKey(pid)) {
                    continue;
                }
                RI_Submission_Policy_Status__c link = linkByPolicyId.get(pid);
                entry.put('subStatus', link.Status__c);
                if (String.isNotBlank(link.External_Policy_Id__c)) {
                    entry.put('xPolicyId', link.External_Policy_Id__c);
                }
            }
        } catch (Exception ignored) {
            // Best-effort enrichment.
        }
    }

    private static Map<String, Object> toMap(Object dto) {
        return (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(dto));
    }

    /**
     * @description Shallow merge: starts from `base`, overlays every key from
     *              `overlay` on top. Null values in the overlay still override
     *              (so the live state — including freshly-cleared fields —
     *              wins). Nested objects from `base` (e.g., LOB sub-trees like
     *              `drivers`, `vehicles`, `coverages`) survive when the overlay
     *              doesn't have that key.
     */
    private static Map<String, Object> mergeMap(Map<String, Object> base, Map<String, Object> overlay) {
        Map<String, Object> out = new Map<String, Object>(base);
        for (String k : overlay.keySet()) {
            out.put(k, overlay.get(k));
        }
        return out;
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

    // ─────────────────────────────────────────────────────────────────────────
    // PATCH /api/v2/cap/submissions/{salesforceId}
    //
    // schema v2: server-owned identity. Callers update an existing Submission__c
    // by passing its Salesforce Id in the URL. Mutable fields: status, remarks.
    // ─────────────────────────────────────────────────────────────────────────

    private static final String SUBMISSIONS_PATH = '/submissions/';
    private static final Set<String> ALLOWED_PATCH_STATUSES = new Set<String>{
        'processing',
        'partial',
        'completed',
        'failed',
        'cancelled'
    };

    @HttpPatch
    global static void handlePatch() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            String submissionId = extractSubmissionSfId(req.requestURI);
            if (String.isBlank(submissionId)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'submissionId path parameter is required');
                return;
            }
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();
            Map<String, Object> body;
            try {
                body = String.isBlank(rawBody)
                    ? new Map<String, Object>()
                    : (Map<String, Object>) JSON.deserializeUntyped(rawBody);
            } catch (Exception e) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'Invalid JSON body');
                return;
            }
            patchSubmission(submissionId, body);
        } catch (Exception e) {
            Logger.error('CAP PATCH failure: ' + e.getMessage());
            sendError(e);
        } finally {
            Logger.saveLog();
        }
    }

    @TestVisible
    private static void patchSubmission(String submissionId, Map<String, Object> body) {
        List<Submission__c> found = [
            SELECT Id, Status__c, Remarks__c
            FROM Submission__c
            WHERE Id = :submissionId
            LIMIT 1
        ];
        if (found.isEmpty()) {
            sendError(RI_ResponseCode.NOT_FOUND, 'No submission with id ' + submissionId);
            return;
        }
        Submission__c env = found[0];

        // status — validate against the restricted picklist before writing
        if (body.containsKey('status')) {
            Object statusVal = body.get('status');
            if (statusVal == null) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'status cannot be null');
                return;
            }
            String status = String.valueOf(statusVal);
            if (!ALLOWED_PATCH_STATUSES.contains(status)) {
                sendError(
                    RI_ResponseCode.BAD_REQUEST,
                    'status must be one of: ' + String.join(new List<String>(ALLOWED_PATCH_STATUSES), ', ')
                );
                return;
            }
            env.Status__c = status;
        }

        // remarks — string passthrough (truncate to LongText cap of 2000)
        if (body.containsKey('remarks')) {
            Object remarksVal = body.get('remarks');
            String remarks = remarksVal == null ? null : String.valueOf(remarksVal);
            if (remarks != null && remarks.length() > 2000) {
                remarks = remarks.substring(0, 2000);
            }
            env.Remarks__c = remarks;
        }

        Database.update(env, true);

        // policies[].subStatus — inbound AH-driven status updates. Wrapped in
        // skipOutboundCallback so the link-row trigger does NOT echo the
        // change back out to AH (AH already knows; this is the inbound leg).
        List<Map<String, Object>> policyPatchOutcomes = applyInboundPolicyStatuses(env.Id, body);

        Map<String, Object> data = new Map<String, Object>{
            'submissionId' => env.Id,
            'status' => env.Status__c,
            'remarks' => env.Remarks__c
        };
        if (policyPatchOutcomes != null) {
            data.put('policies', policyPatchOutcomes);
        }
        sendSuccess(RI_ResponseCode.OK, 'Submission updated', data);
    }

    /**
     * Apply an inbound `policies[].subStatus` block. Each entry identifies a
     * link row by `xPolicyId` (External_Policy_Id__c) or `policyId`
     * (Salesforce VRNA__Policy__c.Id) and supplies a new `subStatus` value.
     *
     * Suppresses outbound callbacks for the duration via
     * RI_SubmissionStatusSyncService.skipOutboundCallback, so AH-initiated
     * state changes don't loop back as outbound POSTs.
     *
     * Returns per-entry outcomes for the response, or null when no policies
     * block was present.
     */
    private static List<Map<String, Object>> applyInboundPolicyStatuses(Id submissionId, Map<String, Object> body) {
        if (!body.containsKey('policies') || body.get('policies') == null) {
            return null;
        }
        List<Object> raw = (List<Object>) body.get('policies');
        List<Map<String, Object>> outcomes = new List<Map<String, Object>>();
        if (raw.isEmpty()) {
            return outcomes;
        }

        // Snapshot of all link rows under this submission for lookup.
        Map<Id, RI_Submission_Policy_Status__c> linkById = new Map<Id, RI_Submission_Policy_Status__c>();
        Map<String, RI_Submission_Policy_Status__c> linkByExtId = new Map<String, RI_Submission_Policy_Status__c>();
        Map<Id, RI_Submission_Policy_Status__c> linkByPolicyId = new Map<Id, RI_Submission_Policy_Status__c>();
        for (RI_Submission_Policy_Status__c link : RI_SubmissionPolicyStatusSelector.bySubmissionId(submissionId)) {
            linkById.put(link.Id, link);
            if (String.isNotBlank(link.External_Policy_Id__c)) {
                linkByExtId.put(link.External_Policy_Id__c, link);
            }
            if (link.Policy__c != null) {
                linkByPolicyId.put(link.Policy__c, link);
            }
        }

        List<RI_Submission_Policy_Status__c> toUpdate = new List<RI_Submission_Policy_Status__c>();
        for (Object entryObj : raw) {
            Map<String, Object> entry = (Map<String, Object>) entryObj;
            String subStatus = entry.containsKey('subStatus') && entry.get('subStatus') != null
                ? String.valueOf(entry.get('subStatus'))
                : null;
            String xPolicyId = entry.containsKey('xPolicyId') && entry.get('xPolicyId') != null
                ? String.valueOf(entry.get('xPolicyId'))
                : null;
            String policyIdRaw = entry.containsKey('policyId') && entry.get('policyId') != null
                ? String.valueOf(entry.get('policyId'))
                : null;

            RI_Submission_Policy_Status__c match = null;
            if (String.isNotBlank(xPolicyId) && linkByExtId.containsKey(xPolicyId)) {
                match = linkByExtId.get(xPolicyId);
            } else if (String.isNotBlank(policyIdRaw)) {
                try {
                    match = linkByPolicyId.get((Id) policyIdRaw);
                } catch (Exception ignored) {
                    // fall through — no match
                }
            }

            Map<String, Object> outcome = new Map<String, Object>();
            if (xPolicyId != null) {
                outcome.put('xPolicyId', xPolicyId);
            }
            if (policyIdRaw != null) {
                outcome.put('policyId', policyIdRaw);
            }
            if (match == null) {
                outcome.put('status', 'failed');
                outcome.put('error', 'No matching policy link found');
                outcomes.add(outcome);
                continue;
            }
            if (String.isBlank(subStatus)) {
                outcome.put('status', 'failed');
                outcome.put('error', 'subStatus is required');
                outcomes.add(outcome);
                continue;
            }
            if (match.Status__c == subStatus) {
                outcome.put('status', 'unchanged');
                outcome.put('subStatus', subStatus);
                outcomes.add(outcome);
                continue;
            }
            toUpdate.add(new RI_Submission_Policy_Status__c(Id = match.Id, Status__c = subStatus));
            outcome.put('status', 'updated');
            outcome.put('subStatus', subStatus);
            outcomes.add(outcome);
        }

        if (!toUpdate.isEmpty()) {
            Boolean prior = RI_SubmissionStatusSyncService.skipOutboundCallback;
            RI_SubmissionStatusSyncService.skipOutboundCallback = true;
            try {
                update toUpdate;
            } finally {
                RI_SubmissionStatusSyncService.skipOutboundCallback = prior;
            }
        }
        return outcomes;
    }

    @TestVisible
    private static String extractSubmissionSfId(String uri) {
        if (String.isBlank(uri)) {
            return null;
        }
        // /api/v2/cap/submissions/{sfId}[/]
        Integer idx = uri.indexOf(SUBMISSIONS_PATH);
        if (idx < 0) {
            return null;
        }
        String tail = uri.substring(idx + SUBMISSIONS_PATH.length());
        if (tail.endsWith('/')) {
            tail = tail.substring(0, tail.length() - 1);
        }
        return String.isBlank(tail) ? null : tail;
    }
}
