/**
 * @description       : DTO class for CredentialPayload data structure.
 *                      Used to transfer credential information between systems.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-07-2025
 **/
public with sharing class RI_EnigmaCredentialPayload {
    /**
     * @description Username for the credential
     */
    @AuraEnabled
    public String username { get; set; }
    
    /**
     * @description Password for the credential
     */
    @AuraEnabled
    public String password { get; set; }
    
    /**
     * @description List of states
     */
    @AuraEnabled
    public List<String> states { get; set; }
    
    /**
     * @description List of policy types
     */
    @AuraEnabled
    public List<String> policyTypes { get; set; }
    
    /**
     * @description Subcode for the credential
     */
    @AuraEnabled
    public String subcode { get; set; }
    
    /**
     * @description List of Agent_Carrier_Credential__c record IDs
     */
    @AuraEnabled
    public List<String> recordIds { get; set; }
    
    /**
     * @description Agent ID
     */
    @AuraEnabled
    public String agentId { get; set; }
    
    /**
     * @description Carrier code
     */
    @AuraEnabled
    public String carrierCode { get; set; }
    
    /**
     * @description Carrier name
     */
    @AuraEnabled
    public String carrierName { get; set; }

    /**
     * @description Is default
     */
    @AuraEnabled
    public Boolean isDefault { get; set; }
    
    /**
     * @description Default constructor
     */
    public RI_EnigmaCredentialPayload() {
        this.states = new List<String>();
        this.policyTypes = new List<String>();
        this.recordIds = new List<String>();
        this.isDefault = false;
    }
    /**
     * @description Converts a credential payload to an Agent_Carrier_Credential__c record
     * @param payload The credential payload containing agent and carrier information
     * @param state The state for this credential
     * @param policyType The policy type for this credential
     * @return Agent_Carrier_Credential__c The converted credential record
     */
    public static Agent_Carrier_Credential__c toAgentCarrierCredential(RI_EnigmaCredentialPayload payload, String state, String policyType) {
        return toAgentCarrierCredential(
            payload,
            state,
            policyType,
            RI_QuotingCredsHelper.encryptAndEncodePassword(payload.password)
        );
    }

    /**
     * @description Converts a credential payload to an Agent_Carrier_Credential__c record using a
     *              pre-encrypted password. Avoids double-encrypting when callers (e.g. service layer
     *              gating on the helix validator) already encrypted once before the callout.
     */
    public static Agent_Carrier_Credential__c toAgentCarrierCredential(
        RI_EnigmaCredentialPayload payload,
        String state,
        String policyType,
        String encryptedPassword
    ) {
        Agent_Carrier_Credential__c newCred = new Agent_Carrier_Credential__c();
        newCred.Agent__c = payload.agentId;
        newCred.Carrier_Code__c = payload.carrierCode;
        newCred.Name_Of_Carrier__c = payload.carrierName;
        newCred.Username__c = payload.username;
        newCred.Password__c = encryptedPassword;
        newCred.Sub_Code__c = payload.subcode;
        newCred.State__c = state;
        newCred.Policy_Type__c = policyType;
        newCred.Is_Deleted__c = false;
        newCred.Is_Default__c = payload.isDefault;
        return newCred;
    }

    /**
     * @description Converts a credential payload to an Agent_Carrier_Credential__c record
     * @param payload The credential payload containing agent and carrier information
     * @return Agent_Carrier_Credential__c The converted credential record
     */
    public static Agent_Carrier_Credential__c toAgentCarrierCredential(RI_EnigmaCredentialPayload payload) {
        if(payload.isDefault){
            return toAgentCarrierCredential(payload, null, null);
        }else{
            return toAgentCarrierCredential(payload, payload.states[0], payload.policyTypes[0]);
        }
    }

    /**
     * @description Pre-encrypted variant of the inferring overload. Uses payload.isDefault to pick
     *              (state, policyType) and skips re-encryption.
     */
    public static Agent_Carrier_Credential__c toAgentCarrierCredential(
        RI_EnigmaCredentialPayload payload,
        String encryptedPassword
    ) {
        if (payload.isDefault) {
            return toAgentCarrierCredential(payload, null, null, encryptedPassword);
        }
        return toAgentCarrierCredential(payload, payload.states[0], payload.policyTypes[0], encryptedPassword);
    }
} 