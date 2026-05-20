/**
 * HTTP layer for prism-next quote submission, result retrieval, and status polling.
 *
 * Auth: attaches Bearer token from RI_Auth0TokenService. On a 401 response,
 * forces a token refresh and retries the request once before surfacing the
 * failure. Token caching, mint, and cache invalidation are all handled by
 * RI_Auth0TokenService — this helper just consumes it.
 */
public class RI_RMPrismCalloutHelper {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String QUOTE_PATH = '/prism-next/api/v2/quote/';
    static final String QUOTE_RESULT_PATH = '/prism-next/api/v2/quote/result/{0}';
    static final String QUOTE_RESULT_STATUS_PATH = '/prism-next/api/v2/quote/result/status/{0}';

    static final String SERVICE_KEY = 'Prism_Next';
    static final Integer HTTP_UNAUTHORIZED = 401;
    static final Integer HTTP_TIMEOUT_MS = 120000;

    /**
     * Submits a quote to prism-next.
     * POST /prism-next/api/v2/quote/
     */
    public static String sendQuote(String payload) {
        String endpoint = settings.Renegade_Base_URL__c + QUOTE_PATH;
        return executeWithBearer('POST', endpoint, payload);
    }

    /**
     * Gets full quote results from prism-next.
     * GET /prism-next/api/v2/quote/result/{transactionId}
     */
    public static String getQuoteResult(String transactionId) {
        String endpoint =
            settings.Renegade_Base_URL__c + String.format(QUOTE_RESULT_PATH, new List<Object>{ transactionId });
        return executeWithBearer('GET', endpoint, null);
    }

    /**
     * Gets quote status (lightweight polling check).
     * GET /prism-next/api/v2/quote/result/status/{transactionId}
     */
    public static String getQuoteResultStatus(String transactionId) {
        String endpoint =
            settings.Renegade_Base_URL__c + String.format(QUOTE_RESULT_STATUS_PATH, new List<Object>{ transactionId });
        return executeWithBearer('GET', endpoint, null);
    }

    /**
     * Send a request with a Bearer token; on 401 force-refresh the token and retry once.
     * Returns the response body for any 2xx status. Throws on any other status.
     */
    private static String executeWithBearer(String method, String endpoint, String body) {
        String token = RI_Auth0TokenService.getToken(SERVICE_KEY);
        Logger.info('prism-next ' + method + ' ' + endpoint + ' (Bearer attached, token length=' + token.length() + ')');

        HttpResponse res = sendOnce(method, endpoint, body, token);
        Logger.info('prism-next response: HTTP ' + res.getStatusCode());

        if (res.getStatusCode() == HTTP_UNAUTHORIZED) {
            // Cached token may have been revoked / rotated server-side. Force a fresh mint
            // and retry exactly once. If it still fails, surface the error.
            Logger.info('prism-next 401, retrying with force-refreshed token');
            String freshToken = RI_Auth0TokenService.getTokenForceRefresh(SERVICE_KEY);
            res = sendOnce(method, endpoint, body, freshToken);
            Logger.info('prism-next retry response: HTTP ' + res.getStatusCode());
        }

        Logger.saveLog();
        if (isSuccess(res.getStatusCode())) {
            return res.getBody();
        }
        throw new RI_ServiceException(
            'prism-next ' + method + ' ' + endpoint +
            ' failed with HTTP ' + res.getStatusCode() + ': ' + res.getBody()
        );
    }

    private static HttpResponse sendOnce(String method, String endpoint, String body, String token) {
        HttpRequest req = new HttpRequest();
        req.setMethod(method);
        req.setEndpoint(endpoint);
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authorization', 'Bearer ' + token);
        req.setTimeout(HTTP_TIMEOUT_MS);
        if (String.isNotBlank(body)) {
            req.setBody(body);
        }
        try {
            return new Http().send(req);
        } catch (Exception e) {
            Logger.error('prism-next callout exception: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new RI_ServiceException(
                'prism-next ' + method + ' ' + endpoint + ' threw: ' + e.getMessage()
            );
        }
    }

    private static Boolean isSuccess(Integer statusCode) {
        return statusCode != null && statusCode >= 200 && statusCode < 300;
    }
}
