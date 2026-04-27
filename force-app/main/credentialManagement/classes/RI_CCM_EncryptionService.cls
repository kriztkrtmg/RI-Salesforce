/**
 * @description Entry point for all CCM encryption / decryption. Holds the current
 *              RI_CCM_IEncryptionProvider. Tests override via setProvider().
 *              Direct use of Crypto.encrypt / Crypto.decrypt outside this class
 *              is a code-review block — route everything through here.
 * @group CredentialManagement
 */
public with sharing class RI_CCM_EncryptionService {
    @TestVisible
    private static RI_CCM_IEncryptionProvider providerOverride;

    private static RI_CCM_IEncryptionProvider provider() {
        if (providerOverride != null) {
            return providerOverride;
        }
        return new NotImplementedProvider();
    }

    public static String encrypt(String tenantCode, String plaintext) {
        return provider().encrypt(tenantCode, plaintext);
    }

    public static String decrypt(String tenantCode, String ciphertext) {
        return provider().decrypt(tenantCode, ciphertext);
    }

    public static String getActiveKeyVersion(String tenantCode) {
        return provider().getActiveKeyVersion(tenantCode);
    }

    @TestVisible
    private static void setProvider(RI_CCM_IEncryptionProvider injected) {
        providerOverride = injected;
    }

    /**
     * @description Default seam until the ADR-002 External-Credential-backed provider ships.
     *              Fails loudly so no accidental production usage lands with a no-op.
     */
    private class NotImplementedProvider implements RI_CCM_IEncryptionProvider {
        public String encrypt(String tenantCode, String plaintext) {
            throw new EncryptionNotConfiguredException(
                'No RI_CCM_IEncryptionProvider registered. ' +
                'Configure the ADR-002 provider or inject one via setProvider() in tests.'
            );
        }

        public String decrypt(String tenantCode, String ciphertext) {
            throw new EncryptionNotConfiguredException(
                'No RI_CCM_IEncryptionProvider registered.'
            );
        }

        public String getActiveKeyVersion(String tenantCode) {
            throw new EncryptionNotConfiguredException(
                'No RI_CCM_IEncryptionProvider registered.'
            );
        }
    }

    public class EncryptionNotConfiguredException extends Exception {
    }
}
