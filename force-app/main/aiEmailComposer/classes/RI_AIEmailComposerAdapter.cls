/**
 * @description Adapter class for the AI Email Composer service.
 */
public class RI_AIEmailComposerAdapter {
    /**
     * @description The Named Credential for the N8N Webhook.
     */
    private static final String N8N_WEBHOOK_NC = 'N8N_Webhook';

    /**
     * @description The endpoint path for the N8N Webhook.
     */
    private static final String ENDPOINT_PATH = '/webhook/7baddbcb-27b9-4783-abbe-1a67492b6b6c';

    /**
     * @description Sends a webhook request to the AI Email Composer service.
     * @param payload The payload to send.
     * @return RI_AIEmailComposerResponseWrapper The response from the service.
     * @throws AIEmailComposerException If the payload is null or if any HTTP/system error occurs during transmission or processing.
     */
    public static RI_AIEmailComposerResponseWrapper sendWebhook(RI_AIEmailComposerPayload payload) {
        if (payload == null) {
            throw new AIEmailComposerException('Payload cannot be null');
        }

        HttpRequest req = buildRequest(payload);
        Http http = new Http();

        try {
            HttpResponse res = http.send(req);
            return handleResponse(res);
        } catch (AIEmailComposerException e) {
            throw e;
        } catch (Exception e) {
            throw new AIEmailComposerException('Error sending webhook: ' + e.getMessage());
        }
    }

    /**
     * @description Builds the request to the AI Email Composer service.
     * @param payload The payload to send.
     * @return HttpRequest The request object.
     */
    private static HttpRequest buildRequest(RI_AIEmailComposerPayload payload) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:' + N8N_WEBHOOK_NC + ENDPOINT_PATH);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(30000); // 30 seconds timeout
        req.setBody(JSON.serialize(payload));
        return req;
    }

    /**
     * @description Handles the response from the AI Email Composer service.
     * @param res The response from the service.
     * @return RI_AIEmailComposerResponseWrapper The response from the service.
     * @throws AIEmailComposerException If the response is empty or the status code indicates failure.
     */
    private static RI_AIEmailComposerResponseWrapper handleResponse(HttpResponse res) {
        Integer statusCode = res.getStatusCode();
        if (statusCode >= 200 && statusCode < 300) {
            String body = res.getBody();
            if (String.isBlank(body)) {
                throw new AIEmailComposerException('Empty response body received from AI Email Composer service');
            }
            List<RI_AIEmailComposerResponseWrapper> responses = RI_AIEmailComposerResponseWrapper.parse(body);
            if (responses.isEmpty()) {
                throw new AIEmailComposerException('No response data received from AI Email Composer service');
            }
            return responses[0];
        } else {
            String errorDetails = 'HTTP ' + statusCode + ' ' + res.getStatus();
            if (String.isNotBlank(res.getBody())) {
                errorDetails += ': ' + res.getBody();
            }
            throw new AIEmailComposerException(errorDetails);
        }
    }

    /**
     * @description Custom exception for AI Email Composer service errors.
     */
    public class AIEmailComposerException extends Exception {
    }
}
