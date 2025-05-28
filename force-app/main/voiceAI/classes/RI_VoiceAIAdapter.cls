/**
 * @class RI_VoiceAIAdapter
 * @description
 * This class is responsible for sending webhook POST requests to the Voice AI system using a Named Credential.
 * It prepares the request with the appropriate payload, headers, and endpoint configuration and processes the response.
 * The response is parsed into an instance of `RI_VoiceAIResponseWrapper`.
 *
 * @notes
 * - Uses a Named Credential to securely manage authentication (`N8N_Webhook`).
 * - The endpoint is a relative path appended to the Named Credential URL.
 * - Throws a custom exception `VoiceAIException` on failure.
 *
 * @author Ranjan
 */
public class RI_VoiceAIAdapter {
    // Named Credential that handles endpoint and authentication
    private static final String NAMED_CREDENTIAL = 'N8N_Webhook';

    // Relative path to the webhook endpoint
    private static final String ENDPOINT_PATH = '/webhook/ea21ef3c-789f-4c83-905f-a50798a148f4';

    /**
     * @method sendWebhook
     * @description
     * Sends a webhook call to the Voice AI system with the provided payload and processes the response.
     * It serializes the payload into JSON format and handles any HTTP errors via a custom exception.
     *
     * @param payload An instance of `VoiceAIPayload` containing the data to be sent to the Voice AI webhook.
     * @return RI_VoiceAIResponseWrapper The parsed response from the Voice AI system.
     * @throws VoiceAIException If the request fails due to an HTTP error or system exception.
     *
     * @example
     * RI_VoiceAIPayloadFactory.VoiceAIPayload payload = new RI_VoiceAIPayloadFactory.VoiceAIPayload();
     * payload.field1 = 'example';
     * payload.field2 = 'value';
     * RI_VoiceAIResponseWrapper response = RI_VoiceAIAdapter.sendWebhook(payload);
     */
    public static RI_VoiceAIResponseWrapper sendWebhook(RI_VoiceAIPayloadFactory.VoiceAIPayload payload) {
        if (payload == null) {
            throw new VoiceAIException('Payload cannot be null');
        }
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:' + NAMED_CREDENTIAL + ENDPOINT_PATH);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(payload));

        Http http = new Http();
        HttpResponse res;

        try {
            res = http.send(req);
            if (res.getStatusCode() == 200) {
                return RI_VoiceAIResponseWrapper.parse(res.getBody());
            } else {
                throw new VoiceAIException('Error: ' + res.getStatusCode() + ' ' + res.getStatus());
            }
        } catch (Exception e) {
            throw new VoiceAIException('Error sending webhook: ' + e.getMessage());
        }
    }

    /**
     * @class VoiceAIException
     * @description
     * Custom exception class used to represent errors during the webhook call to Voice AI.
     */
    public class VoiceAIException extends Exception {
    }
}
