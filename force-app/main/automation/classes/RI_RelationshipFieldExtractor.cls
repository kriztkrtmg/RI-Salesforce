/**
 * @description Utility class for extracting common relationship fields
 *              Reduces code duplication across field extractor classes
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_RelationshipFieldExtractor {
    /**
     * @description Extracts Producer (Primary Producer) fields from a record
     * @param record The sObject record containing VRNA__Primary_Producer__r relationship
     * @param fields The map to populate with extracted fields
     */
    public static void extractProducerFields(sObject record, Map<String, Object> fields) {
        try {
            String producerId = (String) record.get('VRNA__Primary_Producer__c');
            if (String.isNotBlank(producerId)) {
                fields.put('ProducerId', producerId);
                fields.put('ProducerUrl', '/lightning/r/User/' + producerId + '/view');

                // Try to get name from relationship, fallback to ID if not available
                try {
                    sObject producerRelation = record.getSObject('VRNA__Primary_Producer__r');
                    if (producerRelation != null) {
                        fields.put('Producer', producerRelation.get('Name'));
                    } else {
                        // If relationship not populated, still include the ID for URL
                        fields.put('Producer', producerId);
                    }
                } catch (System.SObjectException e) {
                    // Field not queried, use ID as fallback
                    fields.put('Producer', producerId);
                }
            }
        } catch (Exception e) {
            Logger.warn('Error extracting Producer fields: ' + e.getMessage());
        }
    }

    /**
     * @description Extracts Account Manager fields from a record
     * @param record The sObject record containing VRNA__Account_Manager__r relationship
     * @param fields The map to populate with extracted fields
     */
    public static void extractAccountManagerFields(sObject record, Map<String, Object> fields) {
        try {
            String accountManagerId = (String) record.get('VRNA__Account_Manager__c');
            if (String.isNotBlank(accountManagerId)) {
                fields.put('AccountManagerId', accountManagerId);
                fields.put('AccountManagerUrl', '/lightning/r/User/' + accountManagerId + '/view');

                // Try to get name from relationship, fallback to ID if not available
                try {
                    sObject accountManagerRelation = record.getSObject('VRNA__Account_Manager__r');
                    if (accountManagerRelation != null) {
                        fields.put('AccountManager', accountManagerRelation.get('Name'));
                    } else {
                        // If relationship not populated, still include the ID for URL
                        fields.put('AccountManager', accountManagerId);
                    }
                } catch (System.SObjectException e) {
                    // Field not queried, use ID as fallback
                    fields.put('AccountManager', accountManagerId);
                }
            }
        } catch (Exception e) {
            Logger.warn('Error extracting Account Manager fields: ' + e.getMessage());
        }
    }

    /**
     * @description Extracts Owner fields from a record
     * @param record The sObject record containing Owner relationship
     * @param fields The map to populate with extracted fields
     */
    public static void extractOwnerFields(sObject record, Map<String, Object> fields) {
        if (record.getSObject('Owner') != null) {
            fields.put('OwnerName', record.getSObject('Owner').get('Name'));
            String ownerId = (String) record.get('OwnerId');
            fields.put('OwnerId', ownerId);
            fields.put('OwnerUrl', '/lightning/r/User/' + ownerId + '/view');
        }
    }
}
