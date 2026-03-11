/**
 * @description Service class for obtaining Auth0 access tokens used to call the Fenris/Athena API.
 *              Reads Athena_API_Settings__c (Token Endpoint, Client ID, Client Secret, Audience),
 *              POSTs to the token endpoint with client_credentials grant, and returns the access_token.
 *              Optionally caches the token in Cache.Org to avoid calling Auth0 on every recommendation request.
 * @group Athena
 * @author Sumee
 * @last modified on  : 03-09-2026
 * @last modified by  : Sumee
 */
public with sharing class RI_AthenaAuthService {
    private static final String CACHE_KEY = 'AthenaRecommendationToken';
    private static final Integer MAX_RETRIES = Test.isRunningTest() ? 1 : 3;
    private static Integer retryCount = 0;

    /**
     * @description Returns a valid Bearer token for Athena API calls.
     *              Uses cached token when available; otherwise requests a new token from Auth0 and caches it.
     * @return The access_token string (use as "Bearer " + token in Authorization header).
     * @throws AuraHandledException If settings are missing or the token request fails.
     */
    public static String getAccessToken() {
        if (Cache.Org.contains(CACHE_KEY)) {
            return (String) Cache.Org.get(CACHE_KEY);
        }
        if (retryCount >= MAX_RETRIES) {
            retryCount = 0;
            throw new AuraHandledException('Unable to fetch Athena token after retries.');
        }
        retryCount++;
        try {
            Athena_API_Settings__c settings = Athena_API_Settings__c.getOrgDefaults();
            if (settings == null || String.isBlank(settings.Token_Endpoint__c)) {
                retryCount = 0;
                throw new AuraHandledException('Athena API settings (Token Endpoint) are not configured.');
            }

            HttpRequest req = new HttpRequest();
            req.setEndpoint(settings.Token_Endpoint__c);
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(120000);

            Map<String, Object> body = new Map<String, Object>{
                'client_id' => settings.Client_ID__c,
                'client_secret' => settings.Client_Secret__c,
                'audience' => settings.Audience__c,
                'grant_type' => 'client_credentials'
            };
            req.setBody(JSON.serialize(body));

            Http http = new Http();
            HttpResponse res = http.send(req);

            System.debug('ATHENA AUTH STATUS: ' + res.getStatusCode());
            System.debug('ATHENA AUTH RESPONSE: ' + res.getBody());

            if (res.getStatusCode() != 200) {
                throw new AuraHandledException(
                    'Athena token request failed: ' +
                        res.getStatusCode() +
                        ' ' +
                        res.getStatus() +
                        ' BODY: ' +
                        res.getBody()
                );
            }

            Map<String, Object> result = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            String accessToken = (String) result.get('access_token');
            if (String.isBlank(accessToken)) {
                throw new AuraHandledException('Athena token response did not contain access_token.');
            }

            Object expiresInObj = result.get('expires_in');
            Integer expiresIn = (expiresInObj instanceof Integer) ? (Integer) expiresInObj : 3600;
            if (expiresIn > 60) {
                Cache.Org.put(CACHE_KEY, accessToken, expiresIn - 60);
            }

            retryCount = 0;
            return accessToken;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            retryCount = 0;
            throw new AuraHandledException('Unable to fetch Athena token: ' + e.getMessage());
        }
    }
}
