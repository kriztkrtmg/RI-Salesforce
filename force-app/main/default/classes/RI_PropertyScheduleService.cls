/**
 * @description       : Service class to handle Property Schedule creation for New Business flows
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 04-21-2025
 * @last modified by  : Sumee
**/
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
public with sharing class RI_PropertyScheduleService {

    /**
     * Creates a Property record based on the shipping address from the related Account of the given Policy.
     *
     * @param policyId The ID of the VRNA__Policy__c record.
     * @return void
     */

    @AuraEnabled
    public static void createPropertyFromAccount( Id policyId) {
        // start of method execution
        System.debug(LoggingLevel.DEBUG, '[RI_PropertyScheduleService.createPropertyFromAccount] - START');

        if ( policyId == null) {
            return;
        }

        VRNA__Policy__c policy;

        // Step 1: Fetch the policy with related account's address fields
        try {
            policy = [
                SELECT Id, VRNA__Account__r.ShippingStreet, VRNA__Account__r.ShippingCity, 
                       VRNA__Account__r.ShippingStateCode, VRNA__Account__r.ShippingPostalCode, 
                       VRNA__Account__r.ShippingCountry, VRNA__Account__r.Mailing_County__c
                FROM VRNA__Policy__c 
                WHERE Id = :policyId 
                LIMIT 1
            ];
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, '[RI_PropertyScheduleService] - Query failed: ' + e.getMessage());
            return;
        }

        // Step 2: Null check on fetched data
        if (policy == null || policy.VRNA__Account__r == null) {
            System.debug(LoggingLevel.WARN, '[RI_PropertyScheduleService] - Null policy or related Account for policyId: ' + policyId);
            return;
        }

        // Step 3: Prepare Property (location) object using account's shipping address
        Property__c location = new Property__c();
        location.Account__c= policy.VRNA__Account__r.Id;
        location.Property_Street__c = policy.VRNA__Account__r.ShippingStreet;
        location.Property_City__c = policy.VRNA__Account__r.ShippingCity;
        location.Property_State__c = policy.VRNA__Account__r.ShippingStateCode;
        location.Property_Postal_Code__c = policy.VRNA__Account__r.ShippingPostalCode;
        location.Property_Country__c = policy.VRNA__Account__r.ShippingCountry;
        location.Property_County__c = policy.VRNA__Account__r.Mailing_County__c;

        // Step 4: Insert the location record
        try {
            insert location;
            System.debug(LoggingLevel.DEBUG, '[RI_PropertyScheduleService] - Successfully inserted location schedule for policyId: ' + policyId);
        } catch (DmlException dmlEx) {
            System.debug(LoggingLevel.ERROR, '[RI_PropertyScheduleService] - Insert failed: ' + dmlEx.getMessage());
        }

        // Debug log: end of method execution
        System.debug(LoggingLevel.DEBUG, '[RI_PropertyScheduleService.createPropertyFromAccount] - END');
    }
}