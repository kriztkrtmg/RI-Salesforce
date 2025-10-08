/**
 * @description Helper class for Communication Automation related records operations
 * @author Binod Mishra
 */
public with sharing class RI_CommAutomationRelatedRecordsHelper {
    /**
     * @description Creates related automation records based on the automation data
     * @param automationId The ID of the main automation record
     * @param automationData The automation configuration data
     * @return List<SObject> List of created related records
     */
    public static List<SObject> createRelatedRecords(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        List<SObject> relatedRecords = new List<SObject>();

        // Return empty list if automationData is null
        if (automationData == null) {
            return relatedRecords;
        }

        // Email automation
        if (automationData.enableEmail == true && String.isNotBlank(automationData.emailTemplateId)) {
            Email_Automation__c emailAuto = new Email_Automation__c(
                Communication_Automation__c = automationId,
                Email_Template__c = automationData.emailTemplateId,
                Sender_Type__c = automationData.emailSenderType,
                Recipient_Type__c = automationData.emailRecipientType,
                Contact_Field__c = automationData.emailContactField
            );
            relatedRecords.add(emailAuto);
        }

        // SMS automation
        // if (
        //     automationData.enableSMS == true &&
        //     (String.isNotBlank(automationData.smsTemplate) || String.isNotBlank(automationData.smsCustomMessage))
        // ) {
        //     SMS_Automation__c smsAuto = new SMS_Automation__c(
        //         Communication_Automation__c = automationId,
        //         SMS_Template__c = automationData.smsTemplate,
        //         Recipient_Type__c = automationData.smsRecipientType,
        //         Phone_Field__c = automationData.smsPhoneField,
        //         Custom_Message__c = automationData.smsCustomMessage
        //     );
        //     relatedRecords.add(smsAuto);
        // }

        // Task automation
        if (automationData.enableTask == true && String.isNotBlank(automationData.taskSubject)) {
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

        return relatedRecords;
    }

    /**
     * @description Inserts related automation records with proper error handling
     * @param relatedRecords List of related records to insert
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static void insertRelatedRecords(List<SObject> relatedRecords) {
        if (relatedRecords != null && !relatedRecords.isEmpty()) {
            // Check CRUD permissions before insert
            if (
                !Schema.sObjectType.Email_Automation__c.isCreateable() ||
                !Schema.sObjectType.SMS_Automation__c.isCreateable() ||
                !Schema.sObjectType.Task_Automation__c.isCreateable()
            ) {
                throw new AuraHandledException('Insufficient permissions to create automation records.');
            }
            insert relatedRecords;
        }
    }
}
