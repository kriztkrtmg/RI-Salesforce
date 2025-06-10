/**
 * @class RI_VoiceAIAdapter
 * @description
 * Responsible for sending POST requests to the Voice AI system via a Named Credential.
 * This adapter prepares and sends the request payload, processes the HTTP response,
 * and returns the deserialized result as a `RI_VoiceAIResponseWrapper` object.
 *
 * @usage
 * - Uses the Named Credential `N8N_Webhook` to manage authentication and endpoint base URL securely.
 * - Appends a relative path to the Named Credential to form the complete endpoint URL.
 * - Throws a `VoiceAIException` if the request fails or encounters an error.
 *
 * @see RI_VoiceAIPayloadFactory.VoiceAIPayload
 * @see RI_VoiceAIResponseWrapper
 * @author Ranjan
 */
public class RI_VoiceAIAdapter {
    /**
     * @name NAMED_CREDENTIAL
     * @description
     * Named Credential used for authentication and managing the base URL of the Voice AI webhook endpoint.
     */
    private static final String NAMED_CREDENTIAL = 'N8N_Webhook';

    /**
     * @name ENDPOINT_PATH
     * @description
     * Relative endpoint path appended to the Named Credential base URL to form the complete webhook URL.
     */
    private static final String ENDPOINT_PATH = '/webhook/ea21ef3c-789f-4c83-905f-a50798a148f4';

    /**
     * @method sendWebhook
     * @description
     * Sends a POST request to the Voice AI system with the provided payload and returns a deserialized response wrapper.
     *
     * @param payload The request body to be sent, must be of type `RI_VoiceAIPayloadFactory.VoiceAIPayload`.
     * @return RI_VoiceAIResponseWrapper The deserialized response returned by the Voice AI service.
     * @throws VoiceAIException If the payload is null or if any HTTP/system error occurs during transmission or processing.
     *
     * @example
     * ```apex
     * RI_VoiceAIPayloadFactory.VoiceAIPayload payload = new RI_VoiceAIPayloadFactory.VoiceAIPayload();
     * payload.field1 = 'example';
     * payload.field2 = 'value';
     * RI_VoiceAIResponseWrapper response = RI_VoiceAIAdapter.sendWebhook(payload);
     * ```
     */
    public static RI_VoiceAIResponseWrapper sendWebhook(RI_VoiceAIPayloadFactory.VoiceAIPayload payload) {
        if (payload == null) {
            throw new VoiceAIException('Payload cannot be null');
        }

        HttpRequest req = buildRequest(payload);
        Http http = new Http();

        try {
            HttpResponse res = http.send(req);
            return handleResponse(res);
        } catch (VoiceAIException e) {
            throw e;
        } catch (Exception e) {
            throw new VoiceAIException('Error sending webhook: ' + e.getMessage());
        }
    }

    /**
     * @method buildRequest
     * @description
     * Builds and returns an HttpRequest object configured with endpoint, headers, timeout, and serialized payload.
     *
     * @param payload The data payload to be serialized and included in the request body.
     * @return HttpRequest Configured request object ready to be sent.
     */
    private static HttpRequest buildRequest(RI_VoiceAIPayloadFactory.VoiceAIPayload payload) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:' + NAMED_CREDENTIAL + ENDPOINT_PATH);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(30000); // 30 seconds timeout
        req.setBody(JSON.serialize(payload));
        return req;
    }

    /**
     * @method handleResponse
     * @description
     * Processes the HTTP response, handling success or throwing a VoiceAIException for error cases.
     *
     * @param res The HttpResponse returned by the Voice AI system.
     * @return RI_VoiceAIResponseWrapper Parsed response body.
     * @throws VoiceAIException If the response is empty or the status code indicates failure.
     */
    private static RI_VoiceAIResponseWrapper handleResponse(HttpResponse res) {
        Integer statusCode = res.getStatusCode();
        if (statusCode >= 200 && statusCode < 300) {
            String body = res.getBody();
            if (String.isBlank(body)) {
                throw new VoiceAIException('Empty response body received from Voice AI service');
            }
            return RI_VoiceAIResponseWrapper.parse(body);
        } else {
            String errorDetails = 'HTTP ' + statusCode + ' ' + res.getStatus();
            if (String.isNotBlank(res.getBody())) {
                errorDetails += ': ' + res.getBody();
            }
            throw new VoiceAIException(errorDetails);
        }
    }

    /**
     * @class VoiceAIException
     * @description
     * Custom exception used to handle errors specifically related to Voice AI adapter communication.
     */
    public class VoiceAIException extends Exception {
    }
}
