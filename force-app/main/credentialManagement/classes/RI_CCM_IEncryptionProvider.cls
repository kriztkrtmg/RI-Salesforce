/**
 * @description Pluggable encryption provider for CCM credential field values.
 *              Per ADR-002, the default implementation backs onto a per-tenant
 *              External Credential holding the AES-256 key. A Shield-backed
 *              implementation may replace it later without service-layer changes.
 *
 *              Ciphertext format: "v<version>:<base64(iv || ciphertext)>".
 *              Key version is prefixed so re-encrypt batches can find stale records.
 * @group CredentialManagement
 */
public interface RI_CCM_IEncryptionProvider {
    /**
     * @param tenantCode Credential_Consumer__mdt.Consumer_Code__c owning the key.
     * @param plaintext Value to encrypt. Must not be null.
     * @return Versioned ciphertext in "v<version>:<base64>" format.
     */
    String encrypt(String tenantCode, String plaintext);

    /**
     * @param tenantCode Credential_Consumer__mdt.Consumer_Code__c that owns the key.
     * @param ciphertext Versioned ciphertext produced by encrypt().
     * @return Plaintext value.
     */
    String decrypt(String tenantCode, String ciphertext);

    /**
     * @param tenantCode Credential_Consumer__mdt.Consumer_Code__c.
     * @return Active key version string (matches the "v<version>" prefix that encrypt() emits).
     */
    String getActiveKeyVersion(String tenantCode);
}
