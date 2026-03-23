/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for email automation processing
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CommAutomationEmailHelper {
    /**
     * @description Prepares email message and returns reason when null (for per-record RI_Log__c).
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static RI_CommAutomationEmailMessageBuilder.EmailMessageResult prepareEmailMessageWithReason(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Map<Id, List<Contact>> accountContactsMap,
        Map<String, Object> bulkData
    ) {
        return RI_CommAutomationEmailMessageBuilder.prepareEmailMessageWithReason(
            targetRecord,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap,
            bulkData
        );
    }

    /**
     * @description Prepares email message for a target record with dual merge process (without sending)
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     * @param accountContactsMap Map of account IDs to their contacts
     * @param bulkData Map containing all related SObject data for custom merge
     * @return Messaging.SingleEmailMessage The prepared email message, or null if preparation failed
     */
    public static Messaging.SingleEmailMessage prepareEmailMessageWithDualMerge(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Map<Id, List<Contact>> accountContactsMap,
        Map<String, Object> bulkData
    ) {
        return RI_CommAutomationEmailMessageBuilder.prepareEmailMessageWithDualMerge(
            targetRecord,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap,
            bulkData
        );
    }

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
    public static Boolean processEmailAutomationWithDualMerge(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Map<Id, List<Contact>> accountContactsMap,
        Map<String, Object> bulkData
    ) {
        return RI_CommAutomationEmailProcessor.processEmailAutomationWithDualMerge(
            targetRecord,
            automation,
            orgWideEmailMap,
            producerUserMap,
            accountManagerUserMap,
            accountContactsMap,
            bulkData
        );
    }

    /**
     * @description Sends a list of email messages in bulk
     * @param emailMessages List of email messages to send
     * @return Boolean True if all emails were sent successfully, false otherwise
     */
    public static Boolean sendBulkEmails(List<Messaging.SingleEmailMessage> emailMessages) {
        return RI_CommAutomationEmailProcessor.sendBulkEmails(emailMessages);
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
        return RI_CommAutomationEmailProcessor.prepareObjectRecordsForMerger(targetRecord, bulkData);
    }
}
