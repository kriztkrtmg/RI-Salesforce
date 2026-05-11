/**
 * @description Generates server-side external ids for submission entities when
 *              the caller omits them. Returns a bare 32-char hex token (no
 *              type prefix). Caller-supplied ids are passed through verbatim
 *              via `resolve()`.
 */
public class RI_SubmissionExternalIdGenerator {
    // Prefix constants are preserved for source compatibility with existing
    // call sites; they are no longer applied to generated ids.
    public static final String PREFIX_ACCOUNT = '';
    public static final String PREFIX_CONTACT = '';
    public static final String PREFIX_POLICY = '';
    public static final String PREFIX_DRIVER = '';
    public static final String PREFIX_VEHICLE = '';
    public static final String PREFIX_COVERAGE = '';
    public static final String PREFIX_LOCATION = '';
    public static final String PREFIX_BENEFICIARY = '';
    public static final String PREFIX_SUBMISSION = '';

    /**
     * @description Returns a freshly generated 32-char hex token. Collisions
     *              at 128-bit scale are negligible but not zero — callers
     *              are responsible for verifying uniqueness when it matters.
     */
    public static String generate() {
        Blob random = Crypto.generateAesKey(128);
        return EncodingUtil.convertToHex(random);
    }

    /**
     * @description Back-compat overload — `prefix` is ignored. New code should
     *              call `generate()`.
     */
    public static String generate(String prefix) {
        return generate();
    }

    /**
     * @description Returns `existing` when non-blank, otherwise generates a
     *              new id. The `prefix` arg is ignored and kept only for
     *              source compatibility.
     */
    public static String resolve(String existing, String prefix) {
        return String.isNotBlank(existing) ? existing : generate();
    }

    /**
     * @description Convenience: returns `existing` when non-blank, otherwise generates a new id.
     */
    public static String resolve(String existing) {
        return String.isNotBlank(existing) ? existing : generate();
    }
}
