/**
 * @description Computes the X-CAP-Signature header value for outbound webhook
 *              deliveries. The signature is HMAC-SHA256 over `timestamp.body`
 *              using the endpoint's signing secret, returned hex-encoded.
 *
 *              Header format (matches Stripe / GitHub conventions):
 *                  X-CAP-Signature: t=<unix-ms>,v1=<hex-hmac>
 *
 *              Receivers reconstruct the signed string as `{t}.{body}` and
 *              compare HMAC-SHA256 with the shared secret. Including the
 *              timestamp prevents replay of an old payload.
 */
public with sharing class RI_CapWebhookSignature {
    private static final String VERSION = 'v1';

    /**
     * @description Builds the full X-CAP-Signature header value. Returns null
     *              when the secret is blank (caller decides whether to drop
     *              the header or refuse to send).
     */
    public static String header(String secret, String body, Long timestampMs) {
        if (String.isBlank(secret)) {
            return null;
        }
        String safeBody = body == null ? '' : body;
        Long ts = timestampMs == null ? Datetime.now().getTime() : timestampMs;
        String signed = String.valueOf(ts) + '.' + safeBody;
        String hex = hmacHex(secret, signed);
        return 't=' + ts + ',' + VERSION + '=' + hex;
    }

    /**
     * @description Convenience overload that stamps the timestamp itself.
     *              Use this from production code; tests pass a fixed
     *              timestamp through the explicit overload to get
     *              deterministic output.
     */
    public static String header(String secret, String body) {
        return header(secret, body, Datetime.now().getTime());
    }

    /**
     * @description Public so tests can verify the hex output without
     *              having to parse the header string.
     */
    public static String hmacHex(String secret, String message) {
        Blob mac = Crypto.generateMac('hmacSHA256', Blob.valueOf(message), Blob.valueOf(secret));
        return EncodingUtil.convertToHex(mac);
    }
}
