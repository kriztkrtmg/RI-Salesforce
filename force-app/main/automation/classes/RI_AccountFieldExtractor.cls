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

            // Debug: Log ID values before extraction
            Logger.info(
                'Account Record - Producer ID: ' +
                    record.get('VRNA__Primary_Producer__c') +
                    ', Account Manager ID: ' +
                    record.get('VRNA__Account_Manager__c')
            );

            // Producer Name and URL
            RI_RelationshipFieldExtractor.extractProducerFields(record, fields);

            // Account Manager Name and URL
            RI_RelationshipFieldExtractor.extractAccountManagerFields(record, fields);

            // Owner Name and URL
            RI_RelationshipFieldExtractor.extractOwnerFields(record, fields);

            // Debug: Log extracted values
            Logger.info(
                'Account Fields Extracted - Producer: ' +
                    fields.get('Producer') +
                    ', Account Manager: ' +
                    fields.get('AccountManager')
            );
        } catch (Exception e) {
            Logger.error('Error extracting account fields: ' + e.getMessage(), e);
        }

        return fields;
    }
}
