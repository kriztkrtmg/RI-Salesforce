/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for SMS and Task automation processing
 * @author Binod Mishra
 */
public with sharing class RI_CommAutomationProcessingHelper {
    /**
     * @description Prepares email message for a single target record (without sending)
     * @param targetRecord The target record to process
     * @param automation The automation configuration
     * @param bulkData Map containing pre-queried data
     * @return Messaging.SingleEmailMessage The prepared email message, or null if no email automation or preparation failed
     */
    public static Messaging.SingleEmailMessage prepareEmailMessageForRecord(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        try {
            Logger.info('prepareEmailMessageForRecord called for record: ' + targetRecord.Id);
            Logger.info(
                'Automation Email_Automations__r: ' +
                (automation.Email_Automations__r != null
                    ? 'Found ' + automation.Email_Automations__r.size() + ' items'
                    : 'null')
            );

            // Process email automation if configured
            if (automation.Email_Automations__r != null && !automation.Email_Automations__r.isEmpty()) {
                // Get pre-queried email data from bulkData
                Map<String, Id> orgWideEmailMap = (Map<String, Id>) bulkData.get('orgWideEmailMap');
                Map<Id, User> producerUserMap = (Map<Id, User>) bulkData.get('producerUserMap');
                Map<Id, User> accountManagerUserMap = (Map<Id, User>) bulkData.get('accountManagerUserMap');
                Map<Id, List<Contact>> accountContactsMap = (Map<Id, List<Contact>>) bulkData.get('accountContactsMap');

                // Prepare email message using dual merge process
                return RI_CommAutomationEmailHelper.prepareEmailMessageWithDualMerge(
                    targetRecord,
                    automation,
                    orgWideEmailMap,
                    producerUserMap,
                    accountManagerUserMap,
                    accountContactsMap,
                    bulkData
                );
            }

            Logger.info('No email automation configured, returning null');
            return null; // No email automation configured
        } catch (Exception e) {
            Logger.Error('Error in prepareEmailMessageForRecord: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Prepares tasks for a single target record (without inserting)
     * @param targetRecord The target record to process
     * @param automation The automation configuration
     * @param bulkData Map containing pre-queried data
     * @return List of Task objects to be inserted later
     */
    public static List<Task> prepareTasksForRecord(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        try {
            // Process task automation if configured
            if (automation.Task_Automations__r != null && !automation.Task_Automations__r.isEmpty()) {
                return RI_CommAutomationTaskHelper.prepareTasksForRecord(targetRecord, automation, bulkData);
            }

            return new List<Task>(); // No task automation configured
        } catch (Exception e) {
            Logger.Error('Error in prepareTasksForRecord: ' + e.getMessage());
            return new List<Task>();
        }
    }

    /**
     * @description Gets the next execution time from the scheduled job (instance method)
     * @param automation The automation configuration
     * @return DateTime The next execution time from the job, or null if not found
     */
    public static DateTime getNextExecutionTimeFromJob(Communication_Automation__c automation) {
        try {
            if (automation == null) {
                return null;
            }

            // For "Once" and "On Demand" automations, there's no next execution
            if (automation.Schedule_Frequency__c == 'Once' || automation.Schedule_Frequency__c == 'On Demand') {
                return null;
            }

            return RI_CommAutomationSchedulerHelper.getNextExecutionTimeFromJob(automation.Id);
        } catch (Exception e) {
            return null;
        }
    }
}
