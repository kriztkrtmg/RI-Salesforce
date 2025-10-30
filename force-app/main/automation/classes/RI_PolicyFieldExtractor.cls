/**
 * @description       : Helper class for extracting policy fields for automation purposes
 * @author Binod Mishra
 * @date 2025
 * @group             : Binod Mishra
 * @last modified on  : 09-02-2025
 * @last modified by  : Binod Mishra
 **/
public with sharing class RI_PolicyFieldExtractor {
    /**
     * @description Extracts additional fields from VRNA__Policy__c records
     * @param record The VRNA__Policy__c record
     * @return Map<String, Object> Map of additional fields
     */
    public static Map<String, Object> extractPolicyFields(sObject record) {
        Map<String, Object> fields = new Map<String, Object>();

        try {
            // Account Name and URL
            fields.put('AccountName', record.getSObject('VRNA__Account__r').get('Name'));
            String accountId = (String) record.get('VRNA__Account__c');
            fields.put('AccountId', accountId);
            fields.put('AccountUrl', '/lightning/r/Account/' + accountId + '/view');

            extractPolicyFields(record, fields);
            // Issuing Carrier (Company) Name and URL
            if (record.getSObject('VRNA__Issuing_Carrier__r') != null) {
                fields.put('IssuingCarrierName', record.getSObject('VRNA__Issuing_Carrier__r').get('Name'));
                String issuingCarrierId = (String) record.get('VRNA__Issuing_Carrier__c');
                fields.put('IssuingCarrierId', issuingCarrierId);
                fields.put('IssuingCarrierUrl', '/lightning/r/Account/' + issuingCarrierId + '/view');
            }

            // Producer Name and URL
            if (record.getSObject('VRNA__Primary_Producer__r') != null) {
                fields.put('Producer', record.getSObject('VRNA__Primary_Producer__r').get('Name'));
                String producerId = (String) record.get('VRNA__Primary_Producer__c');
                fields.put('ProducerId', producerId);
                fields.put('ProducerUrl', '/lightning/r/Contact/' + producerId + '/view');
            }

            // Account Manager Name and URL
            if (record.getSObject('VRNA__Account_Manager__r') != null) {
                fields.put('AccountManager', record.getSObject('VRNA__Account_Manager__r').get('Name'));
                String accountManagerId = (String) record.get('VRNA__Account_Manager__c');
                fields.put('AccountManagerId', accountManagerId);
                fields.put('AccountManagerUrl', '/lightning/r/Contact/' + accountManagerId + '/view');
            }
        } catch (Exception e) {
            Logger.error('Error extracting policy fields: ' + e.getMessage(), e);
        }

        return fields;
    }

    /**
     * @description Extracts policy fields from the record
     * @param record The VRNA__Policy__c record
     * @param fields The map of fields
     * @return Map<String, Object> Map of additional fields
     */
    private static Map<String, Object> extractPolicyFields(sObject record, Map<String, Object> fields) {
        // Policy fields
        fields.put('PolicyName', record.get('Name'));
        fields.put('PolicyNumber', record.get('VRNA__Policy_Number__c'));
        fields.put('EffectiveDate', record.get('VRNA__Effective_Date__c'));
        fields.put('CancellationDate', record.get('VRNA__Cancellation_Date__c'));
        fields.put('Status', record.get('VRNA__Status__c'));
        fields.put('PolicyIssuingState', record.get('VRNA__Policy_Issuing_State_picklist__c'));
        fields.put('InitialPremiumAmount', record.get('VRNA__Initial_Premium_Amount__c'));
        fields.put('Branch', record.get('VRNA__Branch__c'));
        fields.put('House', record.get('VRNA__House__c'));

        return fields;
    }
}
