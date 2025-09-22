/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for SMS and Task automation processing
 * @author Binod Mishra
 */
public with sharing class RI_CommAutomationProcessingHelper {
    // Import task automation helper
    // Note: This class will be used for task automation processing

    /**
     * @description Processes SMS automation for a target record
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @return Boolean True if SMS was sent successfully, false otherwise
     */
    // public static Boolean processSMSAutomation(sObject targetRecord, Communication_Automation__c automation) {
    //     try {
    //         //for (SMS_Automation__c smsAuto : automation.SMS_Automations__r) {
    //         // TODO: Implement SMS sending logic
    //         // This would typically involve:
    //         // 1. Determining the recipient phone number based on smsAuto.Recipient_Type__c and smsAuto.Phone_Field__c
    //         // 2. Getting the SMS template content from smsAuto.SMS_Template__c
    //         // 3. Sending the SMS via a third-party service (Twilio, etc.)
    //         // 4. Logging the SMS activity
    //         //}

    //         return true; // Placeholder return
    //     } catch (Exception e) {
    //         return false;
    //     }
    // }

    /**
     * @description Processes task automation for a target record
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @return Boolean True if task was created successfully, false otherwise
     */
    // public static Boolean processTaskAutomation(sObject targetRecord, Communication_Automation__c automation) {
    //     try {
    //         //for (Task_Automation__c taskAuto : automation.Task_Automations__r) {
    //         // TODO: Implement task creation logic
    //         // This would typically involve:
    //         // 1. Creating a new Task record
    //         // 2. Setting the task subject from taskAuto.Task_Subject__c
    //         // 3. Setting the task description from taskAuto.Task_Description__c
    //         // 4. Setting the task type from taskAuto.Task_Type__c
    //         // 5. Setting the task priority from taskAuto.Task_Priority__c
    //         // 6. Determining the assignee based on taskAuto.Assignee_Type__c
    //         // 7. Setting the WhatId to the target record ID
    //         // 8. Inserting the task
    //         // }

    //         return true; // Placeholder return
    //     } catch (Exception e) {
    //         return false;
    //     }
    // }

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
     * @description Processes a single target record for the automation (excluding email and task processing)
     * @param targetRecord The target record to process
     * @param automation The automation configuration
     * @param bulkData Map containing pre-queried data
     * @return Boolean True if processing was successful, false otherwise
     */
    public static Boolean processTargetRecord(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        try {
            // Note: Email and task processing are now handled separately for bulk operations
            // This method only processes non-bulk automations (SMS, etc.)

            // Process SMS automation if configured
            // if (!automation.SMS_Automations__r.isEmpty()) {
            //     Boolean smsSuccess = processSMSAutomation(targetRecord, automation);
            //     if (!smsSuccess) {
            //         // SMS automation failed
            //         return false;
            //     }
            // }

            // Note: Task automation is now handled separately for bulk insertion
            // Tasks are prepared and collected, then inserted in bulk after processing all records

            return true;
        } catch (Exception e) {
            throw e;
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
