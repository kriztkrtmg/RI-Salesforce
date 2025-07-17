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
    public String username;
    
    /**
     * @description Password for the credential
     */
    @AuraEnabled
    public String password;
    
    /**
     * @description List of states
     */
    @AuraEnabled
    public List<String> states;
    
    /**
     * @description List of policy types
     */
    @AuraEnabled
    public List<String> policyTypes;
    
    /**
     * @description Subcode for the credential
     */
    @AuraEnabled
    public String subcode;
    
    /**
     * @description ID of the credential
     */
    @AuraEnabled
    public String id;
    
    /**
     * @description Agent ID
     */
    @AuraEnabled
    public String agentId;
    
    /**
     * @description Carrier code
     */
    @AuraEnabled
    public String carrierCode;
    
    /**
     * @description Carrier name
     */
    @AuraEnabled
    public String carrierName;
    
    /**
     * @description Default constructor
     */
    public RI_EnigmaCredentialPayload() {
        this.states = new List<String>();
        this.policyTypes = new List<String>();
    }
} 