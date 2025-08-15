/**
 * @description Adapter class for the Service Copilot service.
 */
public class RI_ServiceCopilotAdapter {
    /**
     * @description The Named Credential for the N8N Webhook.
     */
    private static final String N8N_WEBHOOK_NC = 'N8N_Webhook';

    /**
     * @description The endpoint path for the Service Copilot assistance.
     */
    private static final String ENDPOINT_PATH = '/webhook/<endpoint>'; //TODO: Replace with the actual endpoint path

    /**
     * @description Sends a webhook request to the Service Copilot assistance service.
     * @param payload The payload to send.
     * @return RI_ServiceCopilotResponseWrapper The response from the service.
     * @throws ServiceCopilotException If the payload is null or if any HTTP/system error occurs during transmission or processing.
     */
    public static RI_ServiceCopilotResponseWrapper sendWebhook(RI_ServiceCopilotPayload payload) {
        if (payload == null) {
            throw new ServiceCopilotException('Payload cannot be null');
        }

        HttpRequest req = buildRequest(payload);
        Http http = new Http();

        try {
            HttpResponse res = http.send(req);
            return handleResponse(res);
        } catch (ServiceCopilotException e) {
            throw e;
        } catch (Exception e) {
            throw new ServiceCopilotException('Error sending webhook: ' + e.getMessage());
        }
    }

    /**
     * @description Builds the request to the Service Copilot assistance service.
     * @param payload The payload to send.
     * @return HttpRequest The request object.
     */
    private static HttpRequest buildRequest(RI_ServiceCopilotPayload payload) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:' + N8N_WEBHOOK_NC + ENDPOINT_PATH);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(30000); // 30 seconds timeout
        req.setBody(JSON.serialize(payload));
        return req;
    }

    /**
     * @description Handles the response from the Service Copilot assistance service.
     * @param res The response from the service.
     * @return RI_ServiceCopilotResponseWrapper The response from the service.
     * @throws ServiceCopilotException If the response is empty or the status code indicates failure.
     */
    private static RI_ServiceCopilotResponseWrapper handleResponse(HttpResponse res) {
        validateStatusCode(res);
        String body = validateResponseBody(res);
        List<RI_ServiceCopilotResponseWrapper> responses = parseResponseBody(body);
        return extractFirstResponse(responses);
    }

    /**
     * @description Validates the HTTP status code of the response.
     * @param res The response to validate.
     * @throws ServiceCopilotException If the status code indicates failure.
     */
    private static void validateStatusCode(HttpResponse res) {
        Integer statusCode = res.getStatusCode();
        if (statusCode < 200 || statusCode >= 300) {
            String errorDetails = buildErrorDetails(res);
            throw new ServiceCopilotException(errorDetails);
        }
    }

    /**
     * @description Validates that the response body is not empty.
     * @param res The response to validate.
     * @return String The response body.
     * @throws ServiceCopilotException If the response body is empty.
     */
    private static String validateResponseBody(HttpResponse res) {
        String body = res.getBody();
        if (String.isBlank(body)) {
            throw new ServiceCopilotException('Empty response body received from Service Copilot service');
        }
        return body;
    }

    /**
     * @description Parses the response body into a list of response wrappers.
     * @param body The response body to parse.
     * @return List<RI_ServiceCopilotResponseWrapper> The parsed responses.
     * @throws ServiceCopilotException If parsing fails.
     */
    private static List<RI_ServiceCopilotResponseWrapper> parseResponseBody(String body) {
        try {
            return RI_ServiceCopilotResponseWrapper.parse(body);
        } catch (Exception e) {
            throw new ServiceCopilotException('Error parsing Service Copilot response: ' + e.getMessage());
        }
    }

    /**
     * @description Extracts the first response from the list.
     * @param responses The list of responses.
     * @return RI_ServiceCopilotResponseWrapper The first response.
     * @throws ServiceCopilotException If the list is empty.
     */
    private static RI_ServiceCopilotResponseWrapper extractFirstResponse(
        List<RI_ServiceCopilotResponseWrapper> responses
    ) {
        if (responses.isEmpty()) {
            throw new ServiceCopilotException('No response data received from Service Copilot service');
        }
        return responses[0];
    }

    /**
     * @description Builds error details for HTTP error responses.
     * @param res The response with error.
     * @return String The formatted error details.
     */
    private static String buildErrorDetails(HttpResponse res) {
        String errorDetails = 'HTTP ' + res.getStatusCode() + ' ' + res.getStatus();
        if (String.isNotBlank(res.getBody())) {
            errorDetails += ': ' + res.getBody();
        }
        return errorDetails;
    }

    /**
     * @description Custom exception for Service Copilot service errors.
     */
    public class ServiceCopilotException extends Exception {
    }
}
