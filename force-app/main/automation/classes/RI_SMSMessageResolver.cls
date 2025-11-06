/**
 * @description Utility class for resolving SMS message templates with merge fields
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_SMSMessageResolver {
    /**
     * @description Gets the resolved SMS message with merge fields
     * @param targetRecord The target record
     * @param smsAuto The SMS automation configuration
     * @param bulkData Pre-queried data
     * @return String The resolved message body
     */
    public static String getResolvedSMSMessage(
        sObject targetRecord,
        SMS_Automation__c smsAuto,
        Map<String, Object> bulkData
    ) {
        try {
            // Get SMS template from bulk data
            Map<Id, SMS_Template__c> smsTemplateMap = (Map<Id, SMS_Template__c>) bulkData.get('smsTemplateMap');

            if (smsTemplateMap == null || !smsTemplateMap.containsKey(smsAuto.SMS_Template__c)) {
                Logger.warn('SMS template not found in bulk data for ID: ' + smsAuto.SMS_Template__c);
                return null;
            }

            SMS_Template__c template = smsTemplateMap.get(smsAuto.SMS_Template__c);
            String messageBody = template.Body__c;

            if (String.isBlank(messageBody)) {
                Logger.warn('SMS template body is blank for template: ' + template.Name);
                return null;
            }

            // Prepare recipient records for field merger (same as email)
            Map<String, Object> recipientRecordsMap = prepareRecipientRecordsForMerger(targetRecord, bulkData);

            // Apply field merger to resolve merge fields
            String mergedMessage = applyFieldMerger(messageBody, recipientRecordsMap, targetRecord);

            return mergedMessage;
        } catch (Exception e) {
            Logger.error('Error resolving SMS message: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Gets the account ID for a target record
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Id The account ID, or null if not found
     */
    public static Id getAccountIdForRecord(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            String objectType = targetRecord.getSObjectType().getDescribe().getName();

            if (objectType == 'Account') {
                return (Id) targetRecord.get('Id');
            } else if (objectType == 'VRNA__Policy__c') {
                return (Id) targetRecord.get('VRNA__Account__c');
            } else {
                Logger.warn('Unsupported object type for SMS: ' + objectType);
                return null;
            }
        } catch (Exception e) {
            Logger.error('Error getting account ID for record: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Prepares recipient records for field merger
     * @param targetRecord The target record
     * @param bulkData Pre-queried bulk data
     * @return Map<String, Object> Map of recipient records for field merging
     */
    private static Map<String, Object> prepareRecipientRecordsForMerger(
        sObject targetRecord,
        Map<String, Object> bulkData
    ) {
        Map<String, Object> recipientRecords = new Map<String, Object>();

        // Add target record
        String targetObjectType = targetRecord.getSObjectType().getDescribe().getName();
        recipientRecords.put(targetObjectType, targetRecord);

        // Add account if available in bulk data
        Map<Id, Account> accountMap = (Map<Id, Account>) bulkData.get('accountMap');
        if (accountMap != null) {
            Id accountId = getAccountIdForRecord(targetRecord, bulkData);
            if (accountId != null && accountMap.containsKey(accountId)) {
                recipientRecords.put('Account', accountMap.get(accountId));
            }
        }

        // Add contact if available in bulk data
        Map<String, Object> recipientRecordsMapFromBulk = (Map<String, Object>) bulkData.get('recipientRecordsMap');
        if (recipientRecordsMapFromBulk != null) {
            // Copy Contact if present
            if (recipientRecordsMapFromBulk.containsKey('Contact')) {
                recipientRecords.put('Contact', recipientRecordsMapFromBulk.get('Contact'));
            }
            // Copy User if present
            if (recipientRecordsMapFromBulk.containsKey('User')) {
                recipientRecords.put('User', recipientRecordsMapFromBulk.get('User'));
            }
        }

        return recipientRecords;
    }

    /**
     * @description Applies field merger to SMS content
     * @param content The SMS content to merge
     * @param recipientRecordsMap Map of recipient records
     * @param targetRecord The target record
     * @return String The merged content
     */
    private static String applyFieldMerger(
        String content,
        Map<String, Object> recipientRecordsMap,
        sObject targetRecord
    ) {
        if (String.isBlank(content)) {
            return content;
        }

        try {
            // Convert Map<String, Object> to Map<String, SObject> for RI_FieldMerger
            Map<String, SObject> sObjectMap = new Map<String, SObject>();
            for (String key : recipientRecordsMap.keySet()) {
                Object value = recipientRecordsMap.get(key);
                if (value instanceof SObject) {
                    sObjectMap.put(key, (SObject) value);
                }
            }

            // Use RI_FieldMerger to resolve merge fields
            String mergedContent = RI_FieldMerger.mergeTemplate(content, sObjectMap);

            return mergedContent;
        } catch (Exception e) {
            Logger.error('Error applying field merger to SMS: ' + e.getMessage());
            return content; // Return original content if merge fails
        }
    }
}
