/**
 * @description HMAC-SHA256 request-body signing helper for outbound callbacks (§7.5).
 *
 * Produces the hex-encoded HMAC of the callback body using the per-partner
 * shared secret. The delivery job sends this as
 * `X-Renegade-Signature: sha256=<hex>`.
 *
 * SECURITY CAVEAT: the secret is resolved from `RNG_Partner_Secret__mdt`
 * (Text field) today. A production secret belongs in Protected Custom Metadata
 * or a Named Credential — see README follow-ups.
 */
public with sharing class RI_CallbackSignature {
    /**
     * @description Compute the hex-encoded HMAC-SHA256 of `body` keyed by `secret`.
     * @param body    The exact request body string that will be sent.
     * @param secret  The per-partner shared secret.
     * @return        Lowercase hex HMAC, or null when the secret is blank (no signature available).
     */
    public static String hmacHex(String body, String secret) {
        if (String.isBlank(secret)) {
            Logger.warn('No HMAC secret available; callback body will be sent unsigned');
            return null;
        }
        Blob mac = Crypto.generateMac('HmacSHA256', Blob.valueOf(body), Blob.valueOf(secret));
        Logger.debug('Computed HMAC-SHA256 signature for callback body (' + body.length() + ' chars)');
        return EncodingUtil.convertToHex(mac);
    }
}
