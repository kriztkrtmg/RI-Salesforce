/**
 * @description Handler class for creating and updating related automation records
 * @author Binod Mishra
 */
public with sharing class RI_CommAutoRelatedRecordHandler {
    /**
     * @description Creates an email automation record
     * @param automationData The automation data
     * @param automationId The automation ID
     * @param relatedRecords The list of related records
     */
    public static void createEmailAutomation(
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
    public static void createSMSAutomation(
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
    public static void createTaskAutomation(
        RI_CommAutomationWrapperHelper.AutomationData automationData,
        String automationId,
        List<SObject> relatedRecords
    ) {
        try {
            // Task automation
            if (automationData.enableTask && String.isNotBlank(automationData.taskSubject)) {
                Task_Automation__c taskAuto = buildTaskAutomationRecord(automationId, automationData);
                relatedRecords.add(taskAuto);
            }
        } catch (Exception e) {
            return;
        }
    }

    /**
     * @description Builds a Task_Automation__c record from automation data
     * @param automationId The automation ID
     * @param automationData The automation data
     * @return Task_Automation__c The built task automation record
     */
    public static Task_Automation__c buildTaskAutomationRecord(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        return new Task_Automation__c(
            Communication_Automation__c = automationId,
            Task_Subject__c = automationData.taskSubject,
            Task_Description__c = automationData.taskDescription,
            Task_Type__c = automationData.taskType,
            Task_Priority__c = automationData.taskPriority,
            Assignee_Type__c = automationData.taskAssigneeType,
            Assignee_Queue__c = automationData.taskAssigneeQueue,
            Task_Record_Type__c = automationData.taskRecordType,
            Due_Date_Value__c = String.isNotBlank(automationData.taskDueDateValue)
                ? Date.valueOf(automationData.taskDueDateValue)
                : null,
            Due_Date_Literal__c = automationData.taskDueDateLiteral,
            Dynamic_Days__c = String.isNotBlank(automationData.taskDynamicDays)
                ? Integer.valueOf(automationData.taskDynamicDays)
                : null
        );
    }

    /**
     * @description Updates existing Email_Automation__c record with new field values
     * @param existingEmail The existing Email_Automation__c record to update
     * @param automationData The automation data containing new values
     */
    public static void updateEmailAutomationFields(
        Email_Automation__c existingEmail,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        existingEmail.Email_Template__c = automationData.emailTemplateId;
        existingEmail.Sender_Type__c = automationData.emailSenderType;
        existingEmail.Recipient_Type__c = automationData.emailRecipientType;
        existingEmail.Contact_Field__c = automationData.emailContactField;
    }

    /**
     * @description Updates existing SMS_Automation__c record with new field values
     * @param existingSMS The existing SMS_Automation__c record to update
     * @param automationData The automation data containing new values
     */
    public static void updateSMSAutomationFields(
        SMS_Automation__c existingSMS,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        existingSMS.SMS_Template__c = automationData.smsTemplate;
        existingSMS.Recipient_Type__c = automationData.smsRecipientType;
        existingSMS.Phone_Field__c = automationData.smsPhoneField;
        existingSMS.Custom_Message__c = automationData.smsCustomMessage;
    }

    /**
     * @description Updates existing Task_Automation__c record with new field values
     * @param existingTask The existing Task_Automation__c record to update
     * @param automationData The automation data containing new values
     */
    public static void updateTaskAutomationFields(
        Task_Automation__c existingTask,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        existingTask.Task_Subject__c = automationData.taskSubject;
        existingTask.Task_Description__c = automationData.taskDescription;
        existingTask.Task_Type__c = automationData.taskType;
        existingTask.Task_Priority__c = automationData.taskPriority;
        existingTask.Assignee_Type__c = automationData.taskAssigneeType;
        existingTask.Assignee_Queue__c = automationData.taskAssigneeQueue;
        existingTask.Task_Record_Type__c = automationData.taskRecordType;
        existingTask.Due_Date_Value__c = String.isNotBlank(automationData.taskDueDateValue)
            ? Date.valueOf(automationData.taskDueDateValue)
            : null;
        existingTask.Due_Date_Literal__c = automationData.taskDueDateLiteral;
        existingTask.Dynamic_Days__c = String.isNotBlank(automationData.taskDynamicDays)
            ? Integer.valueOf(automationData.taskDynamicDays)
            : null;
    }
}
