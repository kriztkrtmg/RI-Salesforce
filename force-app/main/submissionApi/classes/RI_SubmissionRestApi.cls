/**
 * @description REST endpoint for the Renegade policy-submission API.
 *              POST /api/v2/submissions                — full schema ingest (202 + submissionId)
 *              GET  /api/v2/submissions/{submissionId} — returns ingest status + per-policy results
 *
 *              Account + Contacts are created synchronously; each policy is enqueued into
 *              RI_SubmissionPolicyQueueable. If a callback block is present in the body,
 *              per-policy and submission-level webhook events are POSTed back to the caller.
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
        } catch (Exception e) {
            Logger.error('Submission POST failure: ' + e.getMessage());
            sendError(e);
        } finally {
            Logger.saveLog();
        }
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
            List<Quote_Request__c> found = [
                SELECT
                    Id,
                    Submission_Id__c,
                    Ingest_Status__c,
                    Ingest_Result_JSON__c,
                    Account__c,
                    Callback_Url__c,
                    Callback_Status__c,
                    Callback_Deliveries_JSON__c,
                    CreatedDate,
                    LastModifiedDate
                FROM Quote_Request__c
                WHERE Submission_Id__c = :submissionId
                LIMIT 1
            ];
            if (found.isEmpty()) {
                sendError(RI_ResponseCode.NOT_FOUND, 'No submission with id ' + submissionId);
                return;
            }
            Quote_Request__c env = found[0];
            Map<String, Object> result = new Map<String, Object>();
            result.put('submissionId', env.Submission_Id__c);
            result.put('envelopeId', env.Id);
            result.put('accountId', env.Account__c);
            result.put('ingestStatus', env.Ingest_Status__c);
            result.put('callbackStatus', env.Callback_Status__c);
            result.put('createdAt', env.CreatedDate);
            result.put('updatedAt', env.LastModifiedDate);
            result.put('policies', parseJsonSafe(env.Ingest_Result_JSON__c));
            if (String.isNotBlank(env.Callback_Url__c)) {
                result.put('callbackDeliveries', parseJsonSafe(env.Callback_Deliveries_JSON__c));
            }
            sendSuccess(RI_ResponseCode.OK, 'ok', result);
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
