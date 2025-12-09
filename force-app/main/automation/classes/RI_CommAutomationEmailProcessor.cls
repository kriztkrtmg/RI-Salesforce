/**
 * @description Email processor for communication automation
 *              Handles email preparation, sending, and bulk operations with dual merge capabilities
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_CommAutomationEmailProcessor {
    /**
     * @description Processes email automation for a target record with dual merge process
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     * @param accountContactsMap Map of account IDs to their contacts
     * @param bulkData Map containing all related SObject data for custom merge
     * @return Boolean True if email was sent successfully, false otherwise
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static Boolean processEmailAutomationWithDualMerge(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Map<Id, List<Contact>> accountContactsMap,
        Map<String, Object> bulkData
    ) {
        try {
            // Prepare the email message
            Messaging.SingleEmailMessage emailMessage = RI_CommAutomationEmailMessageBuilder.prepareEmailMessageWithDualMerge(
                targetRecord,
                automation,
                orgWideEmailMap,
                producerUserMap,
                accountManagerUserMap,
                accountContactsMap,
                bulkData
            );

            if (emailMessage == null) {
                return false;
            }

            // Send the email
            try {
                Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ emailMessage }, false);
                return true;
            } catch (Exception e) {
                Logger.Error('Error sending email: ' + e.getMessage());
                return false;
            }
        } catch (Exception e) {
            Logger.Error('Error in processEmailAutomationWithDualMerge: ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Sends a list of email messages in bulk
     * @param emailMessages List of email messages to send
     * @return Boolean True if all emails were sent successfully, false otherwise
     */
    public static Boolean sendBulkEmails(List<Messaging.SingleEmailMessage> emailMessages) {
        try {
            if (emailMessages == null || emailMessages.isEmpty()) {
                return true; // No emails to send
            }

            // Send all emails in bulk
            Messaging.SendEmailResult[] results = Messaging.sendEmail(emailMessages, false);
            for (Messaging.SendEmailResult result : results) {
                if (!result.isSuccess()) {
                    Logger.Error('Bulk email send failed: ' + result.getErrors());
                    return false;
                }
            }

            return true;
        } catch (Exception e) {
            Logger.Error('Error in sendBulkEmails: ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Sends a list of email messages in bulk and returns detailed results
     * @param emailMessages List of email messages to send
     * @return Messaging.SendEmailResult[] Array of send results for logging
     */
    public static Messaging.SendEmailResult[] sendBulkEmailsWithResults(
        List<Messaging.SingleEmailMessage> emailMessages
    ) {
        try {
            if (emailMessages == null || emailMessages.isEmpty()) {
                return new List<Messaging.SendEmailResult>(); // No emails to send
            }

            // Send all emails in bulk
            Messaging.SendEmailResult[] results = Messaging.sendEmail(emailMessages);

            return results;
        } catch (Exception e) {
            Logger.Error('Error in sendBulkEmailsWithResults: ' + e.getMessage());
            return new List<Messaging.SendEmailResult>();
        }
    }

    /**
     * @description Prepares SObject data for custom field merger
     * @param targetRecord The target record
     * @param bulkData Map containing all related SObject data
     * @return Map<String, Object> Map of object records for field merging
     */
    public static Map<String, Object> prepareObjectRecordsForMerger(
        sObject targetRecord,
        Map<String, Object> bulkData
    ) {
        Map<String, Object> objectRecords = new Map<String, Object>();

        // Add target record
        addTargetRecord(objectRecords, targetRecord);

        // Add recipient record
        addRecipientRecord(objectRecords, bulkData);

        // Add related records from bulk data
        addRelatedRecordsFromBulkData(objectRecords, targetRecord, bulkData);

        // Log the object records for debugging
        for (String key : objectRecords.keySet()) {
            Logger.info(
                'Object record key: "' + key + '" (null: ' + (key == null) + '), value: ' + objectRecords.get(key)
            );
        }

        return objectRecords;
    }

    /**
     * @description Adds target record to the object records map
     * @param objectRecords Map to add the target record to
     * @param targetRecord The target record
     */
    private static void addTargetRecord(Map<String, Object> objectRecords, sObject targetRecord) {
        if (targetRecord.getSObjectType() == VRNA__Policy__c.sObjectType) {
            objectRecords.put('VRNA__Policy__c', targetRecord);
        } else if (targetRecord.getSObjectType() == Account.sObjectType) {
            objectRecords.put('Account', targetRecord);
        }
    }

    /**
     * @description Adds recipient record to the object records map
     * @param objectRecords Map to add the recipient record to
     * @param bulkData Map containing all related SObject data
     */
    private static void addRecipientRecord(Map<String, Object> objectRecords, Map<String, Object> bulkData) {
        Id recipientId = (Id) bulkData.get('recipientId');
        if (recipientId == null) {
            return;
        }

        if (recipientId.getSObjectType() == Contact.sObjectType) {
            Contact recipientContact = (Contact) bulkData.get('recipientContact');
            if (recipientContact != null) {
                objectRecords.put('Contact', recipientContact);
            } else {
                Logger.warn('recipientContact not found in bulk data');
            }
        } else if (recipientId.getSObjectType() == User.sObjectType) {
            User recipientUser = (User) bulkData.get('recipientUser');
            if (recipientUser != null) {
                objectRecords.put('User', recipientUser);
            } else {
                Logger.warn('recipientUser not found in bulk data');
            }
        } else {
            Logger.warn('Unknown recipient type: ' + recipientId.getSObjectType());
        }
    }

    /**
     * @description Adds related records from bulk data to the object records map
     * @param objectRecords Map to add the related records to
     * @param targetRecord The target record
     * @param bulkData Map containing all related SObject data
     */
    private static void addRelatedRecordsFromBulkData(
        Map<String, Object> objectRecords,
        sObject targetRecord,
        Map<String, Object> bulkData
    ) {
        if (bulkData.containsKey('policyMap')) {
            Map<Id, VRNA__Policy__c> policyMap = (Map<Id, VRNA__Policy__c>) bulkData.get('policyMap');
            if (policyMap.containsKey(targetRecord.Id)) {
                objectRecords.put('VRNA__Policy__c', policyMap.get(targetRecord.Id));
            }
        }

        if (bulkData.containsKey('accountMap')) {
            Map<Id, Account> accountMap = (Map<Id, Account>) bulkData.get('accountMap');
            if (accountMap.containsKey(targetRecord.Id)) {
                objectRecords.put('Account', accountMap.get(targetRecord.Id));
            }
        }
    }
}
