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
    /** @name NAMED_CREDENTIAL
     *  @description Named Credential used for authentication and endpoint management.
     */
    private static final String NAMED_CREDENTIAL = 'N8N_Webhook';

    /** @name ENDPOINT_PATH
     *  @description Relative path appended to the Named Credential URL for the webhook endpoint.
     */
    private static final String ENDPOINT_PATH = '/webhook/ea21ef3c-789f-4c83-905f-a50798a148f4';

    /**
     * @method sendWebhook
     * @description
     * Sends a POST request to the Voice AI webhook endpoint with the specified payload.
     * Handles serialization of the request body and deserialization of the response.
     *
     * @param payload The data payload to be sent, created using `RI_VoiceAIPayloadFactory.VoiceAIPayload`.
     * @return RI_VoiceAIResponseWrapper Parsed result returned by the Voice AI system.
     * @throws VoiceAIException If payload is null, or if an HTTP error or system exception occurs.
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
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:' + NAMED_CREDENTIAL + ENDPOINT_PATH);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(30000); // 30 seconds timeout
        req.setBody(JSON.serialize(payload));

        Http http = new Http();
        HttpResponse res;

        try {
            res = http.send(req);
            // Accept 2xx status codes as success
            if (res.getStatusCode() >= 200 && res.getStatusCode() < 300) {
                String responseBody = res.getBody();
                if (String.isBlank(responseBody)) {
                    throw new VoiceAIException('Empty response body received from Voice AI service');
                }
                return RI_VoiceAIResponseWrapper.parse(responseBody);
            } else {
                String errorDetails = 'HTTP ' + res.getStatusCode() + ' ' + res.getStatus();
                if (String.isNotBlank(res.getBody())) {
                    errorDetails += ': ' + res.getBody();
                }
                throw new VoiceAIException(errorDetails);
            }
        } catch (VoiceAIException e) {
            // Re-throw our custom exceptions
            throw e;
        } catch (Exception e) {
            // Preserve stack trace for other exceptions
            throw new VoiceAIException('Error sending webhook: ' + e.getMessage());
        }
    }

    /**
     * @class VoiceAIException
     * @description
     * Custom exception used to signal errors during webhook communication with the Voice AI service.
     */
    public class VoiceAIException extends Exception {
    }
}
