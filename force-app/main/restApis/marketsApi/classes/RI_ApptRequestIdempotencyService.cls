/**
 * @description Idempotency handling for the Appointment Request API (§6).
 *
 * Key model: the persisted `Request__c.External_Request_Id__c` is the COMPOSITE
 * `source + '::' + externalRequestId`, so uniqueness is naturally scoped per
 * source — Agency Height and Renegade cannot collide on the same partner key.
 *
 * Body fingerprint: a SHA-256 hex of the NORMALIZED request body is persisted
 * on `Request__c.Idempotency_Body_Hash__c`. Normalization (key-sorted JSON)
 * makes the fingerprint insensitive to key ordering / whitespace so a true
 * replay is recognized even if the partner's JSON serializer reorders keys.
 *
 * Decision table (only when externalRequestId is present):
 *   - no existing record           → FIRST_CALL  (proceed to create)
 *   - existing + same body hash    → REPLAY       (return existing → 200)
 *   - existing + different hash    → throws 409 CONFLICT
 *
 * When externalRequestId is blank the whole mechanism is skipped (FIRST_CALL)
 * and no key/hash is persisted — every such call creates a new request.
 */
public with sharing class RI_ApptRequestIdempotencyService {
    private static final String KEY_SEPARATOR = '::';

    /**
     * @description Outcome of an idempotency check.
     *              FIRST_CALL → caller should create; REPLAY → caller should return `existing`.
     */
    public enum Outcome {
        FIRST_CALL,
        REPLAY
    }

    /**
     * @description Result wrapper: the outcome plus, for a REPLAY, the existing Request__c.
     */
    public class CheckResult {
        public Outcome outcome;
        public Request__c existing;

        /**
         * @description Construct a check result.
         * @param outcome   FIRST_CALL or REPLAY.
         * @param existing  The matched Request__c for a REPLAY; null for FIRST_CALL.
         */
        public CheckResult(Outcome outcome, Request__c existing) {
            this.outcome = outcome;
            this.existing = existing;
        }
    }

    /**
     * @description Build the per-source composite idempotency key stored on
     *              `Request__c.External_Request_Id__c`.
     * @param source             Validated source string.
     * @param externalRequestId  Partner-supplied key.
     * @return                   `source + '::' + externalRequestId`, or null when the partner key is blank.
     */
    public static String buildCompositeKey(String source, String externalRequestId) {
        if (String.isBlank(externalRequestId)) {
            return null;
        }
        return source + KEY_SEPARATOR + externalRequestId;
    }

    /**
     * @description Compute the SHA-256 hex fingerprint of the normalized request body.
     *              Normalization re-serializes the parsed JSON with sorted keys so logically
     *              identical payloads hash identically regardless of key order / whitespace.
     * @param rawBody  The raw request body text as received.
     * @return         Lowercase hex SHA-256 of the normalized body.
     */
    public static String computeBodyHash(String rawBody) {
        String normalized = normalize(rawBody);
        Blob digest = Crypto.generateDigest('SHA-256', Blob.valueOf(normalized));
        return EncodingUtil.convertToHex(digest);
    }

    /**
     * @description Perform the idempotency check for a create request.
     * @param compositeKey  Output of `buildCompositeKey`; null/blank short-circuits to FIRST_CALL.
     * @param bodyHash      Output of `computeBodyHash` for the current request.
     * @return              CheckResult: FIRST_CALL (proceed) or REPLAY (return existing).
     * @throws RI_ApiRequestValidator.ValidationException  409 CONFLICT when the key was reused
     *                                                      with a different body.
     */
    public static CheckResult check(String compositeKey, String bodyHash) {
        if (String.isBlank(compositeKey)) {
            Logger.debug('Idempotency check skipped (no externalRequestId); treating as FIRST_CALL');
            return new CheckResult(Outcome.FIRST_CALL, null);
        }
        Logger.debug('Idempotency check for compositeKey=' + compositeKey);

        List<Request__c> matches = [
            SELECT Id, Name, Status__c, CreatedDate, Idempotency_Body_Hash__c
            FROM Request__c
            WHERE External_Request_Id__c = :compositeKey
            LIMIT 1
        ];

        if (matches.isEmpty()) {
            Logger.info('Idempotency: FIRST_CALL for compositeKey=' + compositeKey);
            return new CheckResult(Outcome.FIRST_CALL, null);
        }

        Request__c existing = matches[0];
        if (existing.Idempotency_Body_Hash__c == bodyHash) {
            Logger.info('Idempotency: REPLAY for compositeKey=' + compositeKey + '; existing request ' + existing.Id);
            return new CheckResult(Outcome.REPLAY, existing);
        }

        Logger.warn(
            'Idempotency: CONFLICT for compositeKey=' +
                compositeKey +
                '; key reused with a different body (existing ' +
                existing.Id +
                ')'
        );
        throw new RI_ApiRequestValidator.ValidationException(
            RI_ApiErrorCode.CONFLICT,
            'externalRequestId reused with a different request body. Original request: ' +
                existing.Name +
                ' (' +
                existing.Id +
                ')'
        );
    }

    /**
     * @description Re-serialize a JSON body with map keys sorted recursively so the resulting
     *              string is canonical. Falls back to the trimmed raw body when the input is not
     *              valid JSON (the validator would already have rejected such a body upstream).
     * @param rawBody  Raw request body text.
     * @return         Canonical (key-sorted) JSON string.
     */
    private static String normalize(String rawBody) {
        if (String.isBlank(rawBody)) {
            return '';
        }
        try {
            Object parsed = JSON.deserializeUntyped(rawBody);
            return JSON.serialize(sortValue(parsed));
        } catch (Exception e) {
            return rawBody.trim();
        }
    }

    /**
     * @description Recursively rebuild a deserialized JSON value with all maps replaced by
     *              key-sorted maps, so serialization is order-stable.
     * @param value  A value from `JSON.deserializeUntyped` (Map, List, or primitive).
     * @return       The value with every nested map key-sorted.
     */
    private static Object sortValue(Object value) {
        if (value instanceof Map<String, Object>) {
            Map<String, Object> source = (Map<String, Object>) value;
            List<String> keys = new List<String>(source.keySet());
            keys.sort();
            Map<String, Object> sorted = new Map<String, Object>();
            for (String key : keys) {
                sorted.put(key, sortValue(source.get(key)));
            }
            return sorted;
        }
        if (value instanceof List<Object>) {
            List<Object> source = (List<Object>) value;
            List<Object> result = new List<Object>();
            for (Object item : source) {
                result.add(sortValue(item));
            }
            return result;
        }
        return value;
    }
}
