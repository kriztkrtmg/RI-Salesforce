/**
 * @description Service class for making HTTP callouts to the Hobnob Agent Bio external API.
 *              Handles request construction, response parsing, and error handling for bio generation.
 *
 * @author Ranjan Koirala
 */
public with sharing class RI_AgentBioCalloutService {
    /** @description Named Credential developer name for the Hobnob API. */
    @TestVisible
    private static final String HOBNOB_NC = 'HobNob_API';

    /** @description API endpoint path for bio generation. */
    @TestVisible
    private static final String ENDPOINT_PATH = '/v2/agents/bio/external/v1/bio/generate';

    /** @description HTTP request timeout in milliseconds (30 seconds). */
    @TestVisible
    private static final Integer REQUEST_TIMEOUT_MS = 30000;

    /** @description Content-Type header value for JSON requests. */
    private static final String CONTENT_TYPE_JSON = 'application/json';

    /** @description HTTP method for the API request. */
    private static final String HTTP_METHOD_POST = 'POST';

    /** @description Minimum successful HTTP status code. */
    private static final Integer HTTP_STATUS_OK_MIN = 200;

    /** @description Maximum successful HTTP status code (exclusive). */
    private static final Integer HTTP_STATUS_OK_MAX = 300;

    /**
     * @description Generates or improves an agent bio by calling the external Hobnob API.
     *              Validates the payload, makes the HTTP callout, and returns the parsed response.
     *
     * @param payload The RI_AgentBioPayload containing agent information for bio generation.
     * @return RI_AgentBioResponseWrapper The parsed API response containing the generated bio.
     * @throws AgentBioException If the payload is null/invalid, or if any HTTP/system error occurs.
     */
    public static RI_AgentBioResponseWrapper generateBio(RI_AgentBioPayload payload) {
        validatePayload(payload);

        HttpRequest request = buildRequest(payload);
        HttpResponse response = executeRequest(request);

        return handleResponse(response);
    }

    /**
     * @description Validates the payload before making the API call.
     * @param payload The payload to validate.
     * @throws AgentBioException If the payload is null or fails validation.
     */
    private static void validatePayload(RI_AgentBioPayload payload) {
        if (payload == null) {
            throw new AgentBioException('Payload cannot be null');
        }

        List<String> validationErrors = payload.validate();
        if (!validationErrors.isEmpty()) {
            throw new AgentBioException('Invalid payload: ' + String.join(validationErrors, '; '));
        }
    }

    /**
     * @description Constructs the HTTP request for the Agent Bio API.
     * @param payload The payload to serialize as the request body.
     * @return HttpRequest The configured HTTP request object.
     */
    private static HttpRequest buildRequest(RI_AgentBioPayload payload) {
        HttpRequest request = new HttpRequest();
        request.setEndpoint('callout:' + HOBNOB_NC + ENDPOINT_PATH);
        request.setMethod(HTTP_METHOD_POST);
        request.setHeader('Content-Type', CONTENT_TYPE_JSON);
        request.setTimeout(REQUEST_TIMEOUT_MS);
        request.setBody(JSON.serialize(payload));
        return request;
    }

    /**
     * @description Executes the HTTP request and handles system-level exceptions.
     * @param request The HTTP request to execute.
     * @return HttpResponse The HTTP response from the API.
     * @throws AgentBioException If a system error occurs during the callout.
     */
    private static HttpResponse executeRequest(HttpRequest request) {
        try {
            Http http = new Http();
            return http.send(request);
        } catch (CalloutException e) {
            throw new AgentBioException('Callout failed: ' + e.getMessage());
        } catch (Exception e) {
            throw new AgentBioException('Unexpected error during API call: ' + e.getMessage());
        }
    }

    /**
     * @description Processes the HTTP response: validates status, extracts body, and parses JSON.
     * @param response The HTTP response to process.
     * @return RI_AgentBioResponseWrapper The parsed response wrapper.
     * @throws AgentBioException If the response indicates an error or cannot be parsed.
     */
    private static RI_AgentBioResponseWrapper handleResponse(HttpResponse response) {
        Integer statusCode = response.getStatusCode();

        // Handle success (200)
        if (statusCode >= HTTP_STATUS_OK_MIN && statusCode < HTTP_STATUS_OK_MAX) {
            String responseBody = extractResponseBody(response);
            return parseResponse(responseBody);
        }

        // Handle 400 Bad Request - parse error response to extract error details
        if (statusCode == 400) {
            String responseBody = extractResponseBody(response);
            RI_AgentBioResponseWrapper errorResponse = parseResponse(responseBody);
            String errorMessage = errorResponse.getErrorMessage();
            throw new AgentBioException(errorMessage != null ? errorMessage : 'Bad request: Invalid data provided');
        }

        // Handle 500 Server Error - don't parse body, show generic message
        if (statusCode == 500) {
            throw new AgentBioException('Server is not available. Please try again later.');
        }

        // Handle other error status codes
        String errorMessage = formatErrorMessage(response);
        throw new AgentBioException(errorMessage);
    }

    /**
     * @description Extracts and validates the response body.
     * @param response The HTTP response containing the body.
     * @return String The non-empty response body.
     * @throws AgentBioException If the response body is empty or null.
     */
    private static String extractResponseBody(HttpResponse response) {
        String body = response.getBody();

        if (String.isBlank(body)) {
            throw new AgentBioException('Empty response body received from Agent Bio API');
        }

        return body;
    }

    /**
     * @description Parses the JSON response body into a wrapper object.
     * @param responseBody The JSON string to parse.
     * @return RI_AgentBioResponseWrapper The parsed response object.
     * @throws AgentBioException If JSON parsing fails.
     */
    private static RI_AgentBioResponseWrapper parseResponse(String responseBody) {
        try {
            return RI_AgentBioResponseWrapper.parse(responseBody);
        } catch (RI_AgentBioResponseWrapper.AgentBioParseException e) {
            throw new AgentBioException('Failed to parse API response: ' + e.getMessage());
        } catch (Exception e) {
            throw new AgentBioException('Unexpected error parsing response: ' + e.getMessage());
        }
    }

    /**
     * @description Formats an error message from a failed HTTP response.
     * @param response The HTTP response containing error information.
     * @return String A formatted error message including status code and body.
     */
    private static String formatErrorMessage(HttpResponse response) {
        String message = 'HTTP ' + response.getStatusCode() + ' ' + response.getStatus();

        String body = response.getBody();
        if (String.isNotBlank(body)) {
            // Truncate very long error responses for readability
            Integer maxBodyLength = 500;
            if (body.length() > maxBodyLength) {
                body = body.substring(0, maxBodyLength) + '...';
            }
            message += ': ' + body;
        }

        return message;
    }

    /**
     * @description Custom exception class for Agent Bio API errors.
     *              Thrown when payload validation fails, HTTP errors occur, or response parsing fails.
     */
    public class AgentBioException extends Exception {
    }
}
