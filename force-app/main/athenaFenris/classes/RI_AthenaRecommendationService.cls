/**
 * @description Service class for calling the Athena cross-sell recommendations API.
 *              Uses RI_FenrisAuthService for the Bearer token and Fenris_API_Settings__c for the base URL.
 *              POSTs the request body to /api/v2/cross-sell/recommendations and returns the response body as JSON string.
 * @group Athena
 * @author Sumee
 * @last modified on  : 03-09-2026
 * @last modified by  : Sumee
 */
public with sharing class RI_AthenaRecommendationService {
    private static final String RECOMMENDATIONS_PATH = '/api/v2/cross-sell/recommendations';
    private static final Integer REQUEST_TIMEOUT_MS = 120000;

    /**
     * @description Calls the Athena cross-sell recommendations API with the given request body.
     * @param requestBody JSON string matching Athena API spec (person, address, currentProducts, etc.).
     * @return The raw response body string (JSON) on success.
     * @throws AuraHandledException If settings are missing, token fails, or the API returns non-200.
     */
    public static String getRecommendations(String requestBody) {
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
        req.setBody(requestBody);
        req.setTimeout(REQUEST_TIMEOUT_MS);

        Http http = new Http();
        HttpResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            return res.getBody();
        }

        String message = 'Athena API failed: ' + res.getStatusCode() + ' ' + res.getStatus();
        if (String.isNotBlank(res.getBody())) {
            message += ' — ' + res.getBody();
        }
        throw new AuraHandledException(message);
    }
}
