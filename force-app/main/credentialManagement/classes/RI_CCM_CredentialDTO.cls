/**
 * @description DTOs for Centralized Carrier Credential Management (CCM).
 *              A credential is an aggregate: parent metadata + a map of field key/value pairs.
 *              All service-layer APIs accept/return these DTOs, never raw SObjects.
 * @group CredentialManagement
 */
public with sharing class RI_CCM_CredentialDTO {
    /**
     * @description Aggregate credential representation.
     */
    public class Credential {
        @AuraEnabled
        public Id id;
        @AuraEnabled
        public String tenantCode;
        @AuraEnabled
        public String externalAgentId;
        @AuraEnabled
        public String carrierCode;
        @AuraEnabled
        public String lineCategory;
        @AuraEnabled
        public String policyType;
        @AuraEnabled
        public String state;
        @AuraEnabled
        public Boolean isDefault;
        @AuraEnabled
        public String verificationStatus;
        @AuraEnabled
        public Datetime lastVerifiedAt;
        @AuraEnabled
        public String lastVerificationError;
        @AuraEnabled
        public List<Field> fields;

        public Credential() {
            this.fields = new List<Field>();
            this.isDefault = false;
        }
    }

    /**
     * @description One credential field (key/value). Value is plaintext on the way in
     *              and on the way out of the service layer; only the persistence layer sees ciphertext.
     */
    public class Field {
        @AuraEnabled
        public String key;
        @AuraEnabled
        public String value;
        @AuraEnabled
        public Boolean isSecret;

        public Field() {
        }

        public Field(String key, String value, Boolean isSecret) {
            this.key = key;
            this.value = value;
            this.isSecret = isSecret;
        }
    }

    /**
     * @description Filter for queries against the credential store.
     *              tenantCode is always set by the service layer from auth context
     *              — never accepted from untrusted callers.
     */
    public class Filter {
        public String tenantCode;
        public String externalAgentId;
        public Set<String> carrierCodes;
        public Set<String> policyTypes;
        public Set<String> states;
        public Boolean includeDeleted;

        public Filter() {
            this.carrierCodes = new Set<String>();
            this.policyTypes = new Set<String>();
            this.states = new Set<String>();
            this.includeDeleted = false;
        }
    }
}
