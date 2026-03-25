/**
 * @description Service class responsible for making HTTP callouts to the Oracle API.
 *              Handles request building, response parsing, and error handling.
 * @author Niroj Poudel
 */
public with sharing class RI_OracleCalloutService {
    /** Named credential key used to resolve the Oracle API base URL */
    private static final String ORACLE_NC = 'Oracle_API';

    /** HTTP request timeout in milliseconds */
    private static final Integer REQUEST_TIMEOUT_MS = 30000;

    /** JSON content type header value */
    private static final String CONTENT_TYPE_JSON = 'application/json';

    /**
     * @description Calls the Oracle API to generate an agent bio and returns the parsed result.
     * @param payload The agent bio request payload containing agent details.
     * @return RI_OracleAgentBioResponseWrapper The generated bio response.
     * @throws RI_OracleException If the callout fails or the response cannot be parsed.
     */
    public static RI_OracleAgentBioResponseWrapper generateAgentBio(RI_OracleAgentBioPayload payload) {
        HttpRequest request = buildRequest('/api/v1/agents/bio', 'POST', payload);
        RI_OracleResponseWrapper response = doRequest(request);
        // response.data is stored as Map<String, Object> by Apex — re-serialize to JSON string before parsing into typed wrapper
        RI_OracleAgentBioResponseWrapper generatedBio = RI_OracleAgentBioResponseWrapper.parse(
            JSON.serialize(response.data)
        );
        return generatedBio;
    }

    /**
     * @description Builds an HttpRequest for the given Oracle API path and HTTP method.
     * @param path    The API path to append to the named credential endpoint (e.g. '/api/v1/agents/bio').
     * @param method  The HTTP method (e.g. 'POST', 'GET').
     * @param payload The request body object, serialized to JSON.
     * @return HttpRequest The fully constructed request object.
     */
    private static HttpRequest buildRequest(String path, String method, Object payload) {
        HttpRequest request = new HttpRequest();

        request.setEndpoint('callout:' + ORACLE_NC + path);
        request.setMethod(method);
        request.setHeader('Content-Type', CONTENT_TYPE_JSON);
        request.setTimeout(REQUEST_TIMEOUT_MS);
        request.setBody(JSON.serialize(payload));

        return request;
    }

    /**
     * @description Sends the HTTP request to the Oracle API and delegates response handling.
     *              Re-throws RI_OracleException as-is; wraps all other unexpected exceptions.
     * @param request The HTTP request to send.
     * @return RI_OracleResponseWrapper The parsed Oracle response envelope.
     * @throws RI_OracleException On callout failure or unexpected errors.
     */
    private static RI_OracleResponseWrapper doRequest(HttpRequest request) {
        try {
            Http http = new Http();
            HttpResponse response = http.send(request);
            return handleResponse(response);
        } catch (CalloutException e) {
            throw new RI_OracleException('Callout failed: ' + e.getMessage());
        } catch (Exception e) {
            // Re-throw RI_OracleException as-is (e.g. thrown by handleResponse); wrap everything else
            if (e instanceof RI_OracleException) {
                throw e;
            } else {
                throw new RI_OracleException('Unexpected error during API call: ' + e.getMessage());
            }
        }
    }

    /**
     * @description Validates and parses the HTTP response from the Oracle API.
     *              Guards against empty bodies before attempting deserialization,
     *              and checks the response envelope's success flag before returning.
     * @param response The raw HTTP response from the Oracle API.
     * @return RI_OracleResponseWrapper The parsed and validated response envelope.
     * @throws RI_OracleException If the body is empty, the response indicates failure, or parsing fails.
     */
    private static RI_OracleResponseWrapper handleResponse(HttpResponse response) {
        Integer statusCode = response.getStatusCode();

        // Guard against empty or null response bodies (e.g. HTTP 204, 502, 503)
        if (String.isBlank(response.getBody())) {
            String errorMessage = 'Empty response body.';
            logger.error('Oracle: Status Code: ' + statusCode + '| ' + errorMessage);
            throw new RI_OracleException(errorMessage);
        }

        RI_OracleResponseWrapper result = RI_OracleResponseWrapper.parse(response.getBody());

        // Check Oracle's envelope-level success flag before returning the result
        if (!result.isSuccess()) {
            throw new RI_OracleException(result.error.message);
        }

        return result;
    }
}
