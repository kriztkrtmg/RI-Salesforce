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
     * from the custom setting `RI_Kaleidoscope_Creds__c`. Pass `forceRefresh = true` to bypass
     * the org cache and re-authenticate; the freshly issued token still replaces the cached
     * value so subsequent calls benefit from the cache.
     *
     * @param settings      Credentials custom setting record.
     * @param forceRefresh  When true, skip the cache lookup and re-authenticate.
     * @return A valid access token as a String.
     * @throws AuraHandledException if token retrieval or parsing fails.
     */
    public static String getToken(RI_Kaleidoscope_Creds__c settings, Boolean forceRefresh) {
        String cacheKey = 'local.kaleidoscopeToken.key';

        // Check value is there in Cache (unless caller asked for a fresh token).
        if (!forceRefresh && Cache.Org.contains(cacheKey)) {
            Logger.debug('Token found in org cache.');
            return (String) Cache.Org.get(cacheKey);
        }

        Logger.debug(
            forceRefresh
                ? 'Force refresh requested. Re-authenticating with Kaleidoscope...'
                : 'No token in cache. Attempting to retrieve credentials...'
        );

        JSONGenerator gen = JSON.createGenerator(true);
        gen.writeStartObject();
        gen.writeStringField('username', settings.username__c);
        gen.writeStringField('password', settings.password__c);
        gen.writeEndObject();
        String body = gen.getAsString();

        HttpResponse response = sendHttpRequest(settings.url__c + TOKEN_URL, body, null, null);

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
     * Sends an authenticated JSON POST to a Kaleidoscope endpoint, transparently handling
     * token expiry: if the response is a 401, the token cache is invalidated, a fresh token
     * is acquired, and the request is retried exactly once. Non-401 responses (including
     * other failures) are returned as-is for the caller to inspect — this method does not
     * throw on non-2xx responses.
     *
     * @param kaleidoscopeCreds  Credentials custom setting record.
     * @param endpointUrl        Fully-qualified endpoint URL.
     * @param requestBody        JSON request body.
     * @param timeoutMs          Optional callout timeout in milliseconds (null leaves the default).
     * @return The final HTTP response (either the first call's, or the retry's).
     * @throws AuraHandledException if a token cannot be obtained at all (initial or refresh).
     */
    public static HttpResponse sendWithTokenRefresh(
        RI_Kaleidoscope_Creds__c kaleidoscopeCreds,
        String endpointUrl,
        String requestBody,
        Integer timeoutMs
    ) {
        String bearerToken = getToken(kaleidoscopeCreds, false);
        HttpResponse response = sendHttpRequest(endpointUrl, requestBody, bearerToken, timeoutMs);

        Boolean tokenLikelyExpired = response.getStatusCode() == 401;
        if (tokenLikelyExpired) {
            Logger.warn('Kaleidoscope returned 401 for ' + endpointUrl + ' — refreshing token and retrying once.');
            bearerToken = getToken(kaleidoscopeCreds, true);
            response = sendHttpRequest(endpointUrl, requestBody, bearerToken, timeoutMs);
        }

        return response;
    }

    /**
     * Generic JSON POST helper. Adds an `Authorization: Bearer ...` header when `token` is
     * supplied and a request timeout when `timeoutMs` is supplied. Used both for the
     * unauthenticated auth-token endpoint and for authenticated Kaleidoscope calls.
     *
     * @param url        The target endpoint URL.
     * @param body       JSON string body for the POST. Null skips the body entirely.
     * @param token      Bearer token for authorization. Null skips the auth header.
     * @param timeoutMs  Callout timeout in milliseconds. Null leaves the platform default.
     * @return           The HTTP response returned by the external server.
     */
    @SuppressWarnings('PMD.ApexSuggestUsingNamedCred')
    private static HttpResponse sendHttpRequest(String url, String body, String token, Integer timeoutMs) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(url);
        req.setMethod('POST');
        req.setHeader('Content-Type', APPLICATION_JSON_TYPE);
        if (String.isNotBlank(token)) {
            req.setHeader('Authorization', 'Bearer ' + token);
        }
        if (timeoutMs != null) {
            req.setTimeout(timeoutMs);
        }
        if (body != null) {
            req.setBody(body);
        }
        Logger.debug('Sending HTTP request to ' + url);
        HttpResponse res = new Http().send(req);
        Logger.debug('HTTP response status: ' + res.getStatusCode());
        return res;
    }
}
