/**
 * @description REST controller for support-only CAP operations. Class-level
 *              access is the entire authorization model — Salesforce returns
 *              `INSUFFICIENT_ACCESS` before the first line of Apex when the
 *              caller's permission sets don't grant access to this class.
 *              The `RI_CAP_Support_User` permset is the only carrier today;
 *              grant the same class access on another permset to extend
 *              support privileges (no code change).
 *
 *              Routes:
 *                POST /api/v2/cap/support/policies/{id}/callback/retry
 *                    Manually trigger an immediate redispatch of the callback
 *                    associated with a policy. {id} accepts SF Policy Id or
 *                    xPolicyId (External_Policy_Id__c). Resets retry state
 *                    and runs the dispatcher synchronously. Optional body:
 *                    {"force": true} to re-fire an already-delivered callback.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier')
@RestResource(urlMapping='/api/v2/cap/support/*')
global with sharing class RI_CapSupportRestApi {
    private static final String BASE_PATH = '/api/v2/cap/support';

    @HttpPost
    global static void handlePost() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');

        try {
            String tail = extractTail(req.requestURI);
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();

            // Route: /policies/{id}/callback/retry
            String policyKey = extractRetryPolicyId(tail);
            if (policyKey != null) {
                handleCallbackRetry(policyKey, rawBody);
                return;
            }

            sendError(RI_ResponseCode.NOT_FOUND, 'Unknown support route: ' + tail);
        } catch (Exception e) {
            Logger.error('CAP SUPPORT POST failure: ' + e.getMessage());
            sendError(e);
        } finally {
            Logger.saveLog();
        }
    }

    @TestVisible
    private static String extractTail(String uri) {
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

    /**
     * @description Extract the policy id from `policies/{id}/callback/retry`.
     *              Returns null when the tail doesn't match — the caller
     *              responds with 404.
     */
    @TestVisible
    private static String extractRetryPolicyId(String tail) {
        if (String.isBlank(tail)) {
            return null;
        }
        if (!tail.startsWithIgnoreCase('policies/') || !tail.endsWithIgnoreCase('/callback/retry')) {
            return null;
        }
        String mid = tail.substring('policies/'.length(), tail.length() - '/callback/retry'.length());
        if (String.isBlank(mid) || mid.contains('/')) {
            return null;
        }
        return mid;
    }

    @TestVisible
    private static void handleCallbackRetry(String policyKey, String rawBody) {
        if (String.isBlank(policyKey)) {
            sendError(RI_ResponseCode.BAD_REQUEST, 'policy id is required');
            return;
        }

        // Optional body — currently only `force` is honored.
        Boolean force = false;
        if (String.isNotBlank(rawBody)) {
            try {
                Object parsed = JSON.deserializeUntyped(rawBody);
                if (parsed instanceof Map<String, Object>) {
                    Object f = ((Map<String, Object>) parsed).get('force');
                    force = (f == true);
                }
            } catch (Exception e) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'Invalid JSON body');
                return;
            }
        }

        String trimmed = policyKey.trim();
        // Resolve the link row by SF Policy Id OR xPolicyId in a single SOQL.
        // Most-recent link wins if the same xPolicyId was used on multiple
        // submissions (mirrors GET-by-submission ordering).
        List<RI_Submission_Policy_Status__c> links = [
            SELECT Id, Policy__c, External_Policy_Id__c, Submission__c, Submission__r.Callback_Name__c
            FROM RI_Submission_Policy_Status__c
            WHERE Policy__c = :trimmed OR External_Policy_Id__c = :trimmed
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        if (links.isEmpty()) {
            sendError(RI_ResponseCode.NOT_FOUND, 'No CAP policy link found for id ' + trimmed);
            return;
        }
        RI_Submission_Policy_Status__c link = links[0];

        if (link.Submission__r == null || String.isBlank(link.Submission__r.Callback_Name__c)) {
            sendError(
                RI_ResponseCode.BAD_REQUEST,
                'Policy ' + link.Policy__c + ' has no callback registered for its submission'
            );
            return;
        }

        List<RI_Callback__c> callbacks = [
            SELECT Id, Name, Status__c, Attempt_Number__c, HTTP_Status_Code__c, Delivered_At__c
            FROM RI_Callback__c
            WHERE Name = :link.Submission__r.Callback_Name__c
            LIMIT 1
        ];
        if (callbacks.isEmpty()) {
            sendError(
                RI_ResponseCode.NOT_FOUND,
                'No RI_Callback__c row matching name ' + link.Submission__r.Callback_Name__c
            );
            return;
        }
        RI_Callback__c cb = callbacks[0];

        if (cb.Status__c == 'delivered' && !force) {
            sendError(
                RI_ResponseCode.CONFLICT,
                'Callback ' + cb.Name + ' is already delivered. Pass {"force": true} to re-dispatch.'
            );
            return;
        }

        // Apex forbids DML before callouts in the same transaction. The
        // dispatcher's `resetAttempts=true` constructor handles the reset
        // semantics in-memory and writes the final state via the dispatcher's
        // post-callout DML — no pre-flight DML needed here. The row is
        // treated as a fresh attempt (Attempt_Number=1) regardless of its
        // stored value, giving abandoned rows a real retry budget.
        new RI_CallbackDispatcher(cb.Id, true).execute(null);

        RI_Callback__c after = [
            SELECT
                Id,
                Name,
                Status__c,
                HTTP_Status_Code__c,
                Attempt_Number__c,
                Delivered_At__c,
                Error_Message__c,
                Response_Body__c
            FROM RI_Callback__c
            WHERE Id = :cb.Id
        ];

        // Truncate response body in the API response — Response_Body__c can
        // be up to 32k; 4k is plenty for diagnosis without bloating the wire.
        String responseBody = after.Response_Body__c;
        if (responseBody != null && responseBody.length() > 4096) {
            responseBody = responseBody.substring(0, 4096) + '…[truncated]';
        }

        Map<String, Object> data = new Map<String, Object>{
            'callbackId' => after.Id,
            'callbackName' => after.Name,
            'policyId' => link.Policy__c,
            'xPolicyId' => link.External_Policy_Id__c,
            'submissionId' => link.Submission__c,
            'status' => after.Status__c,
            'httpStatusCode' => after.HTTP_Status_Code__c,
            'attemptNumber' => after.Attempt_Number__c,
            'deliveredAt' => after.Delivered_At__c,
            'errorMessage' => after.Error_Message__c,
            'responseBody' => responseBody
        };
        sendSuccess(RI_ResponseCode.OK, 'Dispatch attempted', data);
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
