/**
 * @description       : Service class to handle Property Schedule creation for New Business flows
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 04-18-2025
 * @last modified by  : Sumee
**/
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
public with sharing class RI_PropertyScheduleService {

    /**
     * Creates a VRNA__PL_Schedule__c record based on the shipping address from the related Account of the given Policy.
     *
     * @param policyId The ID of the VRNA__Policy__c record.
     * @return void
     */

    @AuraEnabled
    public static void createPropertyAndScheduleFromAccount( Id policyId) {
        // start of method execution
        System.debug(LoggingLevel.DEBUG, '[RI_PropertyScheduleService.createPropertyAndScheduleFromAccount] - START');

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

        // Step 3: Prepare VRNA__PL_Schedule__c (location) object using account's shipping address
        VRNA__PL_Schedule__c location = new VRNA__PL_Schedule__c();
        location.RecordTypeId = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
		.get('Locations')
		.getRecordTypeId();
        location.VRNA__Policy__c = policyId;
        location.VRNA__Location_PhysicalAddress_LineOne__c = policy.VRNA__Account__r.ShippingStreet;
        location.VRNA__Location_PhysicalAddress_CityName__c = policy.VRNA__Account__r.ShippingCity;
        location.VRNA__Location_PhysicalAddress_StateOrProvince__c = policy.VRNA__Account__r.ShippingStateCode;
        location.VRNA__Location_PhysicalAddress_PostalCode__c = policy.VRNA__Account__r.ShippingPostalCode;
        location.VRNA__Country__c = policy.VRNA__Account__r.ShippingCountry;
        location.VRNA__Location_PhysicalAddress_CountyName__c = policy.VRNA__Account__r.Mailing_County__c;

        // Step 4: Insert the location record
        try {
            insert location;
            System.debug(LoggingLevel.DEBUG, '[RI_PropertyScheduleService] - Successfully inserted location schedule for policyId: ' + policyId);
        } catch (DmlException dmlEx) {
            System.debug(LoggingLevel.ERROR, '[RI_PropertyScheduleService] - Insert failed: ' + dmlEx.getMessage());
        }

        // Debug log: end of method execution
        System.debug(LoggingLevel.DEBUG, '[RI_PropertyScheduleService.createPropertyAndScheduleFromAccount] - END');
    }
}