/**
 * @description Helper class for extracting account fields for automation purposes
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_AccountFieldExtractor {
    /**
     * @description Extracts additional fields from Account records
     * @param record The Account record
     * @return Map<String, Object> Map of additional fields
     */
    public static Map<String, Object> extractAccountFields(sObject record) {
        Map<String, Object> fields = new Map<String, Object>();

        try {
            // Account Name
            fields.put('AccountName', record.get('Name'));

            // Account Type
            fields.put('Type', record.get('Type'));

            // Industry
            fields.put('Industry', record.get('Industry'));

            // Billing State
            fields.put('BillingState', record.get('BillingState'));

            // Email
            fields.put('Email', record.get('VRNA__Email__c'));

            // Phone
            fields.put('Phone', record.get('Phone'));

            // Billing Address fields
            fields.put('BillingStreet', record.get('BillingStreet'));
            fields.put('BillingCity', record.get('BillingCity'));
            fields.put('BillingPostalCode', record.get('BillingPostalCode'));

            // Created Date
            fields.put('CreatedDate', record.get('CreatedDate'));

            // Producer Name and URL
            if (record.getSObject('VRNA__Primary_Producer__r') != null) {
                fields.put('Producer', record.getSObject('VRNA__Primary_Producer__r').get('Name'));
                String producerId = (String) record.get('VRNA__Primary_Producer__c');
                fields.put('ProducerId', producerId);
                fields.put('ProducerUrl', '/lightning/r/User/' + producerId + '/view');
            }

            // Account Manager Name and URL
            if (record.getSObject('VRNA__Account_Manager__r') != null) {
                fields.put('AccountManager', record.getSObject('VRNA__Account_Manager__r').get('Name'));
                String accountManagerId = (String) record.get('VRNA__Account_Manager__c');
                fields.put('AccountManagerId', accountManagerId);
                fields.put('AccountManagerUrl', '/lightning/r/User/' + accountManagerId + '/view');
            }

            // Owner Name and URL
            if (record.getSObject('Owner') != null) {
                fields.put('OwnerName', record.getSObject('Owner').get('Name'));
                String ownerId = (String) record.get('OwnerId');
                fields.put('OwnerId', ownerId);
                fields.put('OwnerUrl', '/lightning/r/User/' + ownerId + '/view');
            }
        } catch (Exception e) {
            Logger.error('Error extracting account fields: ' + e.getMessage(), e);
        }

        return fields;
    }
}
