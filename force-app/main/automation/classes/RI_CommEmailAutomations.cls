/**
 * @description Handler class for Email Automation operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommEmailAutomations {
    /**
     * @description Updates email automation records
     * @param automationId The automation ID
     * @param automationData The automation data
     * @date 2025
     */
    public static void updateEmailAutomations(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        try {
            if (!Schema.sObjectType.Email_Automation__c.isAccessible()) {
                return;
            }

            // Get existing email automation records
            List<Email_Automation__c> existingEmails = [
                SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                FROM Email_Automation__c
                WHERE Communication_Automation__c = :automationId
            ];

            processEmailAutomationLogic(existingEmails, automationData, automationId);
        } catch (Exception e) {
            Logger.error('Error updating email automations: ' + e.getMessage(), e);
            return;
        }
    }

    /**
     * @description Processes the email automation logic (update existing or create new)
     * @param existingEmails List of existing email automation records
     * @param automationData The automation data
     * @param automationId The automation ID
     * @date 2025
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void processEmailAutomationLogic(
        List<Email_Automation__c> existingEmails,
        RI_CommAutomationWrapperHelper.AutomationData automationData,
        String automationId
    ) {
        if (
            !existingEmails.isEmpty() &&
            automationData.enableEmail &&
            (String.isNotBlank(automationData.emailTemplateId) || String.isNotBlank(automationData.emailSenderType))
        ) {
            updateEmailAutomationFields(existingEmails, automationData);
        } else if (
            existingEmails.isEmpty() &&
            automationData.enableEmail &&
            (String.isNotBlank(automationData.emailTemplateId) || String.isNotBlank(automationData.emailSenderType))
        ) {
            createEmailAutomation(automationData, automationId);
        }
        deleteEmailAutomations(existingEmails, automationData.enableEmail);
    }

    /**
     * @description Deletes the email automation if the enableEmail flag is false
     * @param existingEmails List of existing email automation records
     * @param enableEmail The enableEmail flag
     * @date 2025
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void deleteEmailAutomations(List<Email_Automation__c> existingEmails, Boolean enableEmail) {
        if (!existingEmails.isEmpty() && !enableEmail && Schema.sObjectType.Email_Automation__c.isDeletable()) {
            delete existingEmails;
        }
    }

    /**
     * @description Updates the email automation fields
     * @param existingEmails List of existing email automation records
     * @param automationData The automation data
     * @date 2025
     */
    private static void updateEmailAutomationFields(
        List<Email_Automation__c> existingEmails,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        if (!Schema.sObjectType.Email_Automation__c.isUpdateable()) {
            return;
        }
        // Update existing Email_Automation__c
        Email_Automation__c existingEmail = existingEmails[0];
        RI_CommAutoRelatedRecordHandler.updateEmailAutomationFields(existingEmail, automationData);
        update existingEmail;
    }

    /**
     * @description Creates the email automation
     * @param automationData The automation data
     * @param automationId The automation ID
     * @date 2025
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void createEmailAutomation(
        RI_CommAutomationWrapperHelper.AutomationData automationData,
        String automationId
    ) {
        if (!Schema.sObjectType.Email_Automation__c.isCreateable()) {
            return;
        }
        List<SObject> emailRecords = new List<SObject>();

        // Create new Email_Automation__c
        RI_CommAutoRelatedRecordHandler.createEmailAutomation(automationData, automationId, emailRecords);
        if (!emailRecords.isEmpty()) {
            insert emailRecords;
        }
    }
}
