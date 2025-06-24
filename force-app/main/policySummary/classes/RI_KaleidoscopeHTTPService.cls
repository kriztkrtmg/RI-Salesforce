/**
 * @description       : Service class for handling HTTP requests to the Kaleidoscope API.
 *                      This includes methods for retrieving access tokens and sending generic HTTP requests.
 * @author            : Tridev Rai
 * @last modified on  : 09-09-2024
 */
public with sharing class RI_KaleidoscopeHTTPService {
    /** Content-Type constant for JSON payloads */
    public static final String APPLICATION_JSON_TYPE = 'application/json';
    public static final String TOKEN_URL = 'api/v1/auth/token';

    /** Default error message for token generation failures */
    public static final String ERROR_MESSAGE = 'Token could not be generated';

    /**
     * Retrieves an access token from the Kaleidoscope authentication endpoint using credentials
     * from the custom setting `RI_Kaleidoscope_Creds__c`.
     *
     * @return A valid access token as a String.
     * @throws AuraHandledException if token retrieval or parsing fails.
     */
    public static String getToken(RI_Kaleidoscope_Creds__c settings) {
        String cacheKey = 'local.kaleidoscopeToken.key';

        // Check value is there in Cache
        if (Cache.Org.contains(cacheKey)) {
            Logger.debug('Token found in org cache.');
            return (String) Cache.Org.get(cacheKey);
        }

        Logger.debug('No token in cache. Attempting to retrieve credentials...');

        JSONGenerator gen = JSON.createGenerator(true);
        gen.writeStartObject();
        gen.writeStringField('username', settings.username__c);
        gen.writeStringField('password', settings.password__c);
        gen.writeEndObject();
        String body = gen.getAsString();

        HttpResponse response = sendHttpRequest(settings.url__c + TOKEN_URL, body);

        Logger.debug('Received token response. Status code: ' + response.getStatusCode());

        if (response.getStatusCode() == 200 && response.getBody() != null) {
            try {
                RI_KaleidoscopeAuthResponse tokenResponse = (RI_KaleidoscopeAuthResponse) JSON.deserialize(
                    response.getBody(),
                    RI_KaleidoscopeAuthResponse.class
                );
                String token = tokenResponse.data.access_token;

                if (token != null) {
                    Logger.debug('Token successfully retrieved. Caching for 3000 seconds.');
                    Cache.Org.put(cacheKey, token, 3000);
                    return token;
                } else {
                    Logger.error('RI_KaleidoscopeHTTPService: Access token was null in response');
                }
            } catch (Exception e) {
                Logger.error('RI_KaleidoscopeHTTPService: Failed to deserialize response: ' + e.getMessage());
            }
        } else {
            Logger.error(
                'RI_KaleidoscopeHTTPService: Failed to get token. Status Code: ' +
                    response.getStatusCode() +
                    ' - ' +
                    response.getStatus() +
                    '. Body: ' +
                    response.getBody()
            );
        }

        throw new AuraHandledException(ERROR_MESSAGE);
    }

    /**
     * Sends a generic HTTP request with optional bearer token and body content.
     *
     * @param method      The HTTP method (e.g., "GET", "POST", "PUT").
     * @param url         The target endpoint URL.
     * @param token       (Optional) Bearer token for authorization.
     * @param body        (Optional) JSON string body for POST/PUT requests.
     * @param contentType The content type header (usually 'application/json').
     * @return            The HTTP response returned by the external server.
     */
    @SuppressWarnings('PMD.ApexSuggestUsingNamedCred')
    public static HttpResponse sendHttpRequest(String url, String body) {
        HttpRequest httpRequest = new HttpRequest();
        httpRequest.setEndpoint(url);
        httpRequest.setMethod('POST');

        if (body != null) {
            httpRequest.setBody(body);
            httpRequest.setHeader('Content-Type', APPLICATION_JSON_TYPE);
        }

        Logger.debug('Sending HTTP request to ' + url);

        Http http = new Http();
        HttpResponse res = http.send(httpRequest);

        Logger.debug('HTTP response for token status: ' + res.getStatusCode());
        return res;
    }
}
