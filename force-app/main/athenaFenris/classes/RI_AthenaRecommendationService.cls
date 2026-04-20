/**
 * @description Service class for calling the Athena cross-sell recommendations API.
 *              Uses RI_FenrisAuthService for the Bearer token and Fenris_API_Settings__c for the base URL.
 *              POSTs the request body to /api/v1/cross-sell/recommendations and returns the response body as JSON string.
 * @group Athena
 * @author Sumee
 * @last modified on  : 03-09-2026
 * @last modified by  : Sumee
 */
public with sharing class RI_AthenaRecommendationService {
    private static final String RECOMMENDATIONS_PATH = '/api/v1/cross-sell/recommendations';
    private static final Integer REQUEST_TIMEOUT_MS = 120000;
    private static final String WORKFLOW_SOURCE_HEADER = 'X-Workflow-Source';

    /**
     * @description Calls the Athena cross-sell recommendations API with the given request body.
     * @param requestBody JSON string matching Athena API spec (person, address, currentProducts, etc.).
     * @param workflowSource Value for the X-Workflow-Source header (e.g. sfdc-quick-create, sfdc-policy-page).
     * @return The raw response body string (JSON) on success.
     * @throws AuraHandledException If settings are missing, token fails, or the API returns non-200.
     */
    public static String getRecommendations(String requestBody, String workflowSource) {
        Athena_API_Settings__c settings = Athena_API_Settings__c.getOrgDefaults();
        if (settings == null || String.isBlank(settings.Base_URL__c)) {
            throw new AuraHandledException('Athena API settings (Base URL) are not configured.');
        }

        String token = RI_AthenaAuthService.getAccessToken();
        String baseUrl = settings.Base_URL__c.replaceAll('/$', '');
        String endpoint = baseUrl + RECOMMENDATIONS_PATH;

        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authorization', 'Bearer ' + token);
        if (String.isNotBlank(workflowSource)) {
            req.setHeader(WORKFLOW_SOURCE_HEADER, workflowSource);
        }
        req.setBody(requestBody);
        req.setTimeout(REQUEST_TIMEOUT_MS);

        Http http = new Http();
        HttpResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            return res.getBody();
        }

        String rawBody = res.getBody();
        System.debug(
            LoggingLevel.ERROR,
            'Athena API failed: ' +
                res.getStatusCode() +
                ' ' +
                res.getStatus() +
                (String.isNotBlank(rawBody) ? ' — ' + rawBody : '')
        );

        String userMessage = extractUserMessage(rawBody);
        if (String.isNotBlank(userMessage)) {
            userMessage = 'Recommendation failed: ' + userMessage;
        } else {
            userMessage = 'Recommendation service is temporarily unavailable. Please try again later.';
        }

        AuraHandledException ex = new AuraHandledException(userMessage);
        ex.setMessage(userMessage);
        throw ex;
    }

    /**
     * @description Extracts user-friendly error message(s) from an Athena API JSON error response.
     *              Expected format: {"errors":[{"code":"...","message":"..."},...]}
     *              Returns null if the body cannot be parsed or contains no usable messages.
     * @param responseBody The raw HTTP response body.
     * @return A clean, user-readable error string, or null.
     */
    @TestVisible
    private static String extractUserMessage(String responseBody) {
        if (String.isBlank(responseBody)) {
            return null;
        }
        try {
            Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            Object errorsObj = parsed.get('errors');
            if (errorsObj == null || !(errorsObj instanceof List<Object>)) {
                return null;
            }
            List<Object> errors = (List<Object>) errorsObj;
            if (errors.isEmpty()) {
                return null;
            }
            List<String> messages = new List<String>();
            for (Object errItem : errors) {
                if (errItem instanceof Map<String, Object>) {
                    Map<String, Object> errMap = (Map<String, Object>) errItem;
                    String msg = (String) errMap.get('message');
                    if (String.isNotBlank(msg)) {
                        messages.add(msg);
                    }
                }
            }
            if (messages.isEmpty()) {
                return null;
            }
            return String.join(messages, '; ');
        } catch (Exception e) {
            return null;
        }
    }
}
