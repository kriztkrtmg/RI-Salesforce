/**
 * @description Helper class for Communication Automation data processing and record counting
 * @author Binod Mishra
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_CommunicationAutomationDataHelper {
    /**
     * @description Updates related automation records
     * @param automationId The automation ID
     * @param automationData The automation data
     */
    public static void updateRelatedAutomations(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        try {
            if (
                !Schema.sObjectType.Email_Automation__c.isAccessible() ||
                !Schema.sObjectType.SMS_Automation__c.isAccessible() ||
                !Schema.sObjectType.Task_Automation__c.isAccessible()
            ) {
                return;
            }

            // Update each automation type separately
            updateEmailAutomations(automationId, automationData);
            updateSMSAutomations(automationId, automationData);
            updateTaskAutomations(automationId, automationData);
        } catch (Exception e) {
            Logger.error('Error updating related automations: ' + e.getMessage(), e);
            return;
        }
    }

    /**
     * @description Updates email automation records
     * @param automationId The automation ID
     * @param automationData The automation data
     */
    private static void updateEmailAutomations(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        try {
            // Get existing email automation records
            List<Email_Automation__c> existingEmails = [
                SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                FROM Email_Automation__c
                WHERE Communication_Automation__c = :automationId
            ];

            if (
                !existingEmails.isEmpty() &&
                automationData.enableEmail &&
                (String.isNotBlank(automationData.emailTemplateId) || String.isNotBlank(automationData.emailSenderType))
            ) {
                // Update existing Email_Automation__c
                Email_Automation__c existingEmail = existingEmails[0];
                RI_CommAutoRelatedRecordHandler.updateEmailAutomationFields(existingEmail, automationData);
                update existingEmail;
            } else if (
                existingEmails.isEmpty() &&
                automationData.enableEmail &&
                (String.isNotBlank(automationData.emailTemplateId) || String.isNotBlank(automationData.emailSenderType))
            ) {
                // Create new Email_Automation__c
                List<SObject> emailRecords = new List<SObject>();
                RI_CommAutoRelatedRecordHandler.createEmailAutomation(automationData, automationId, emailRecords);
                if (!emailRecords.isEmpty()) {
                    insert emailRecords;
                }
            }
            // Note: We don't delete existing records when automation is disabled - they remain for future use
        } catch (Exception e) {
            Logger.error('Error updating email automations: ' + e.getMessage(), e);
            return;
        }
    }

    /**
     * @description Updates SMS automation records
     * @param automationId The automation ID
     * @param automationData The automation data
     */
    private static void updateSMSAutomations(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        try {
            // Get existing SMS automation records
            List<SMS_Automation__c> existingSMS = [
                SELECT Id, SMS_Template__c, Recipient_Type__c, Phone_Field__c, Custom_Message__c
                FROM SMS_Automation__c
                WHERE Communication_Automation__c = :automationId
            ];

            if (
                !existingSMS.isEmpty() &&
                automationData.enableSMS &&
                (String.isNotBlank(automationData.smsTemplate) || String.isNotBlank(automationData.smsCustomMessage))
            ) {
                // Update existing SMS_Automation__c
                SMS_Automation__c existingSMSRecord = existingSMS[0];
                RI_CommAutoRelatedRecordHandler.updateSMSAutomationFields(existingSMSRecord, automationData);
                update existingSMSRecord;
            } else if (
                existingSMS.isEmpty() &&
                automationData.enableSMS &&
                (String.isNotBlank(automationData.smsTemplate) || String.isNotBlank(automationData.smsCustomMessage))
            ) {
                // Create new SMS_Automation__c
                List<SObject> smsRecords = new List<SObject>();
                RI_CommAutoRelatedRecordHandler.createSMSAutomation(automationData, automationId, smsRecords);
                if (!smsRecords.isEmpty()) {
                    insert smsRecords;
                }
            }
            // Note: We don't delete existing records when automation is disabled - they remain for future use
        } catch (Exception e) {
            Logger.error('Error updating SMS automations: ' + e.getMessage(), e);
            return;
        }
    }

    /**
     * @description Updates task automation records
     * @param automationId The automation ID
     * @param automationData The automation data
     */
    private static void updateTaskAutomations(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        try {
            // Get existing task automation records
            List<Task_Automation__c> existingTasks = [
                SELECT
                    Id,
                    Task_Subject__c,
                    Task_Description__c,
                    Task_Type__c,
                    Task_Priority__c,
                    Assignee_Type__c,
                    Assignee_Queue__c,
                    Due_Date_Value__c,
                    Due_Date_Literal__c,
                    Dynamic_Days__c
                FROM Task_Automation__c
                WHERE Communication_Automation__c = :automationId
            ];

            if (
                !existingTasks.isEmpty() &&
                automationData.enableTask &&
                String.isNotBlank(automationData.taskSubject)
            ) {
                // Update existing Task_Automation__c
                Task_Automation__c existingTask = existingTasks[0];
                RI_CommAutoRelatedRecordHandler.updateTaskAutomationFields(existingTask, automationData);
                update existingTask;
            } else if (
                existingTasks.isEmpty() &&
                automationData.enableTask &&
                String.isNotBlank(automationData.taskSubject)
            ) {
                // Create new Task_Automation__c
                List<SObject> taskRecords = new List<SObject>();
                RI_CommAutoRelatedRecordHandler.createTaskAutomation(automationData, automationId, taskRecords);
                if (!taskRecords.isEmpty()) {
                    insert taskRecords;
                }
            }
            // Note: We don't delete existing records when automation is disabled - they remain for future use
        } catch (Exception e) {
            Logger.error('Error updating task automations: ' + e.getMessage(), e);
            return;
        }
    }

    /**
     * @description Gets the record count for an automation
     * @param automation The automation record
     * @return Integer The record count
     */
    public static Integer getRecordCountForAutomation(Communication_Automation__c automation) {
        try {
            String targetObject = automation.Target_Object__c;
            String whereClause = automation.Where_Clause__c;

            // Process dynamic date replacements
            whereClause = RI_CommunicationAutomationUtils.processDynamicDates(whereClause);

            // Build the count query
            String countQuery = 'SELECT COUNT() FROM ' + targetObject;

            List<String> conditions = new List<String>();

            // Add the main where clause if it exists
            if (String.isNotBlank(whereClause)) {
                conditions.add('(' + whereClause + ')');
            }

            // Append communication flags for relevant objects
            String communicationFlags = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(
                whereClause,
                targetObject
            );
            if (String.isNotBlank(communicationFlags) && communicationFlags != whereClause) {
                // If communication flags were added, replace the original where clause
                conditions.clear();
                conditions.add('(' + communicationFlags + ')');
            }

            // Combine all conditions
            if (!conditions.isEmpty()) {
                countQuery += ' WHERE ' + String.join(conditions, ' AND ');
            }

            // Get the actual records to filter out skipped ones
            String recordsQuery = countQuery.replace('SELECT COUNT()', 'SELECT Id');
            recordsQuery += ' LIMIT 10000'; // Reasonable limit for counting

            List<SObject> allRecords = Database.query(recordsQuery);

            // Filter out records that should be skipped based on Skipped_Automation__c records
            Date currentExecutionDate = Date.today();
            List<SObject> filteredRecords = RI_SkippedAutomationHandler.filterAlreadySkippedRecords(
                automation.Id,
                allRecords,
                currentExecutionDate
            );

            Integer recordCount = filteredRecords.size();

            return recordCount;
        } catch (Exception e) {
            throw e;
        }
    }
}
