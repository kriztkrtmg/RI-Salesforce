public class RI_VoiceAIAdapter {
    private static final String NAMED_CREDENTIAL = 'N8N_Webhook';
    private static final String ENDPOINT_PATH = '/webhook/ea21ef3c-789f-4c83-905f-a50798a148f4';

    public static RI_VoiceAIResponseWrapper sendWebhook(RI_VoiceAIPayloadFactory.VoiceAIPayload payload) {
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

    public class VoiceAIException extends Exception {
    }
}
