/**
 * @description       : DTO class for RaterEnabledCarrier data structure.
 *                      Used to return carrier information for agents with rater availability.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-07-2025
 **/
public with sharing class RI_EnigmaRaterEnabledCarrier {
    /**
     * @description Carrier name
     */
    @AuraEnabled
    public String carrierName { get; set; }
    
    /**
     * @description Carrier code
     */
    @AuraEnabled
    public String carrierCode { get; set; }
    
    /**
     * @description Carrier logo URL
     */
    @AuraEnabled
    public String carrierLogoUrl { get; set; }
    
    /**
     * @description Carrier login URL
     */
    @AuraEnabled
    public String carrierLoginUrl { get; set; }
    
    /**
     * @description List of policy types
     */
    @AuraEnabled
    public List<String> policyTypes { get; set; }
    
    /**
     * @description List of states
     */
    @AuraEnabled
    public List<String> states { get; set; }
    
    /**
     * @description Map of state to policy types
     */
    @AuraEnabled
    public Map<String, List<String>> stateToPolicyTypes { get; set; }
    
    /**
     * @description Flag indicating if at least one credential record is saved for this agent
     */
    @AuraEnabled
    public Boolean atLeastOneCredentialRecordSaved { get; set; }
    
    /**
     * @description ID
     */
    @AuraEnabled
    public String id { get; set; }
    
    /**
     * @description Default constructor
     */
    public RI_EnigmaRaterEnabledCarrier() {
        this.policyTypes = new List<String>();
        this.states = new List<String>();
        this.stateToPolicyTypes = new Map<String, List<String>>();
        this.atLeastOneCredentialRecordSaved = false;
    }
} 