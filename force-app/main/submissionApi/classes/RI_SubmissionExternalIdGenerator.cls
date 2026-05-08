/**
 * @description Generates server-side external ids for submission entities when
 *              the caller omits them. Format: <prefix>-<32-hex>. See ADR-008.
 *
 *              Prefixes per the spec:
 *                acct, ctc, pol, drv, veh, cov, loc, ben, sub
 */
public class RI_SubmissionExternalIdGenerator {
    public static final String PREFIX_ACCOUNT = 'acct';
    public static final String PREFIX_CONTACT = 'ctc';
    public static final String PREFIX_POLICY = 'pol';
    public static final String PREFIX_DRIVER = 'drv';
    public static final String PREFIX_VEHICLE = 'veh';
    public static final String PREFIX_COVERAGE = 'cov';
    public static final String PREFIX_LOCATION = 'loc';
    public static final String PREFIX_BENEFICIARY = 'ben';
    public static final String PREFIX_SUBMISSION = 'sub';

    /**
     * @description Returns a freshly generated id of the form `<prefix>-<32hex>`.
     *              The caller is responsible for verifying this id does not
     *              already exist; collisions at UUID-128 scale are negligible
     *              but not zero.
     */
    public static String generate(String prefix) {
        if (String.isBlank(prefix)) {
            prefix = 'gen';
        }
        Blob random = Crypto.generateAesKey(128);
        String hex = EncodingUtil.convertToHex(random);
        return prefix + '-' + hex;
    }

    /**
     * @description Convenience: returns `existing` when non-blank, otherwise generates a new id.
     */
    public static String resolve(String existing, String prefix) {
        return String.isNotBlank(existing) ? existing : generate(prefix);
    }
}
