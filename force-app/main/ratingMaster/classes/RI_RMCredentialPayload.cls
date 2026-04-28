/**
 * Top-level DTO for the rating master credential modal save/update calls.
 *
 * Lives at top level (not as an inner class of RI_RatingMasterDTO) because Apex's
 * @AuraEnabled parameter deserializer silently drops fields on inner-class DTOs
 * passed in from LWC, leaving every property null. Top-level class works correctly.
 */
public with sharing class RI_RMCredentialPayload {
    @AuraEnabled
    public String recordId { get; set; }
    @AuraEnabled
    public String carrierCode { get; set; }
    @AuraEnabled
    public String carrierName { get; set; }
    @AuraEnabled
    public String state { get; set; }
    @AuraEnabled
    public String policyType { get; set; }
    @AuraEnabled
    public String username { get; set; }
    @AuraEnabled
    public String password { get; set; }
    @AuraEnabled
    public String subcode { get; set; }
    @AuraEnabled
    public String subcodeLabel { get; set; }
}
