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
            // Delete existing related records
            delete [SELECT Id FROM Email_Automation__c WHERE Communication_Automation__c = :automationId];
            delete [SELECT Id FROM SMS_Automation__c WHERE Communication_Automation__c = :automationId];
            delete [SELECT Id FROM Task_Automation__c WHERE Communication_Automation__c = :automationId];

            // Create new related records
            List<SObject> relatedRecords = new List<SObject>();

            createEmailAutomation(automationData, automationId, relatedRecords);

            createSMSAutomation(automationData, automationId, relatedRecords);

            createTaskAutomation(automationData, automationId, relatedRecords);

            // Insert related records
            if (!relatedRecords.isEmpty()) {
                insert relatedRecords;
            }
        } catch (Exception e) {
            return;
        }
    }

    /**
     * @description Creates an email automation record
     * @param automationData The automation data
     * @param automationId The automation ID
     * @param relatedRecords The list of related records
     */
    private static void createEmailAutomation(
        RI_CommAutomationWrapperHelper.AutomationData automationData,
        String automationId,
        List<SObject> relatedRecords
    ) {
        try {
            // Email automation
            if (automationData.enableEmail && String.isNotBlank(automationData.emailTemplateId)) {
                Email_Automation__c emailAuto = new Email_Automation__c(
                    Communication_Automation__c = automationId,
                    Email_Template__c = automationData.emailTemplateId,
                    Sender_Type__c = automationData.emailSenderType,
                    Recipient_Type__c = automationData.emailRecipientType,
                    Contact_Field__c = automationData.emailContactField
                );
                relatedRecords.add(emailAuto);
            }
        } catch (Exception e) {
            return;
        }
    }

    /**
     * @description Creates an SMS automation record
     * @param automationData The automation data
     * @param automationId The automation ID
     * @param relatedRecords The list of related records
     */
    private static void createSMSAutomation(
        RI_CommAutomationWrapperHelper.AutomationData automationData,
        String automationId,
        List<SObject> relatedRecords
    ) {
        try {
            // SMS automation
            if (
                automationData.enableSMS &&
                (String.isNotBlank(automationData.smsTemplate) || String.isNotBlank(automationData.smsCustomMessage))
            ) {
                SMS_Automation__c smsAuto = new SMS_Automation__c(
                    Communication_Automation__c = automationId,
                    SMS_Template__c = automationData.smsTemplate,
                    Recipient_Type__c = automationData.smsRecipientType,
                    Phone_Field__c = automationData.smsPhoneField,
                    Custom_Message__c = automationData.smsCustomMessage
                );
                relatedRecords.add(smsAuto);
            }
        } catch (Exception e) {
            return;
        }
    }

    /**
     * @description Creates a task automation record
     * @param automationData The automation data
     * @param automationId The automation ID
     * @param relatedRecords The list of related records
     */
    private static void createTaskAutomation(
        RI_CommAutomationWrapperHelper.AutomationData automationData,
        String automationId,
        List<SObject> relatedRecords
    ) {
        try {
            // Task automation
            if (automationData.enableTask && String.isNotBlank(automationData.taskSubject)) {
                Task_Automation__c taskAuto = new Task_Automation__c(
                    Communication_Automation__c = automationId,
                    Task_Subject__c = automationData.taskSubject,
                    Task_Description__c = automationData.taskDescription,
                    Task_Type__c = automationData.taskType,
                    Task_Priority__c = automationData.taskPriority,
                    Assignee_Type__c = automationData.taskAssigneeType,
                    Assignee_Queue__c = automationData.taskAssigneeQueue,
                    Due_Date_Value__c = String.isNotBlank(automationData.taskDueDateValue)
                        ? Date.valueOf(automationData.taskDueDateValue)
                        : null,
                    Due_Date_Literal__c = automationData.taskDueDateLiteral,
                    Dynamic_Days__c = String.isNotBlank(automationData.taskDynamicDays)
                        ? Integer.valueOf(automationData.taskDynamicDays)
                        : null
                );
                relatedRecords.add(taskAuto);
            }
        } catch (Exception e) {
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
