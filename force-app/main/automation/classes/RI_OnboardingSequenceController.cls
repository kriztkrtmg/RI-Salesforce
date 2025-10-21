/**
 * @description Controller for the Onboarding Sequence LWC component
 * Handles automation queries and management for different object types
 *
 * @author Binod Mishra
 * @date 2025-01-27
 */
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.ExcessiveParameterList')
public with sharing class RI_OnboardingSequenceController {
    /**
     * @description Gets all active communication automations that apply to a specific record
     * @param recordId The ID of the record (Policy, Account, etc.)
     * @return List of automation data for the record
     */
    @AuraEnabled
    public static List<AutomationData> getRecordAutomations(String recordId) {
        try {
            RI_OnboardingSequenceHelper.validateRecordId(recordId);

            String objectType = RI_OnboardingSequenceHelper.getObjectTypeFromId(recordId);
            SObject record = RI_OnboardingSequenceHelper.getRecordById(recordId, objectType);
            RI_OnboardingSequenceHelper.validateRecord(record);

            List<Communication_Automation__c> automations = RI_OnboardingSequenceHelper.getActiveAutomationsForObjectType(
                objectType
            );
            return RI_OnboardingSequenceHelper.buildRecordAutomationsList(automations, record, objectType);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading automations: ' + e.getMessage());
        }
    }

    /**
     * @description Toggles automation for a specific record
     * @param automationId The automation ID
     * @param recordId The record ID
     * @param isEnabled Whether to enable or disable the automation
     * @return Boolean True if successful
     */
    @AuraEnabled
    public static Boolean toggleAutomationForRecord(String automationId, String recordId, Boolean isEnabled) {
        try {
            if (String.isBlank(automationId) || String.isBlank(recordId)) {
                throw new AuraHandledException('Automation ID and Record ID are required');
            }

            // Determine object type from record ID
            String objectType = RI_OnboardingSequenceHelper.getObjectTypeFromId(recordId);

            // Use the RI_OnboardingAutomationController to handle the toggle
            Boolean success = RI_OnboardingAutomationController.handleOnboardingToggle(
                automationId,
                recordId,
                objectType,
                isEnabled
            );

            return success;
        } catch (Exception e) {
            throw new AuraHandledException('Error updating automation: ' + e.getMessage());
        }
    }

    /**
     * @description Gets email template preview for a record
     * @param templateId The email template ID
     * @param recordId The record ID
     * @param recipientType The recipient type
     * @param senderType The sender type
     * @return EmailPreviewData The email preview data
     */
    @AuraEnabled
    public static EmailPreviewData getEmailTemplatePreview(
        String templateId,
        String recordId,
        String recipientType,
        String senderType
    ) {
        try {
            if (String.isBlank(templateId)) {
                throw new AuraHandledException('Template ID is required');
            }

            // Determine the appropriate recipient based on recipient type and record type
            Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(recordId, recipientType);

            // Use renderStoredEmailTemplate to get the rendered email with merge fields replaced
            Messaging.SingleEmailMessage result = Messaging.renderStoredEmailTemplate(
                templateId,
                recipientId,
                recordId
            );

            EmailPreviewData preview = new EmailPreviewData();
            preview.subject = result.getSubject();
            preview.body = result.getHtmlBody() != null ? result.getHtmlBody() : result.getPlainTextBody();

            // Get recipient details in a single query
            Map<String, String> recipientDetails = RI_EmailPreviewHelper.getRecipientDetails(
                recipientId,
                recipientType
            );
            preview.recipientName = recipientDetails.get('name');
            preview.recipientEmail = recipientDetails.get('email');
            preview.recipientType = recipientType;

            // Get sender details in a single query
            Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(recordId, senderType);
            Map<String, String> senderDetails = RI_EmailPreviewHelper.getSenderDetails(senderId, senderType);
            preview.senderName = senderDetails.get('name');
            preview.senderEmail = senderDetails.get('email');
            preview.senderType = senderType;

            return preview;
        } catch (Exception e) {
            throw new AuraHandledException('Error loading email preview: ' + e.getMessage());
        }
    }

    /**
     * @description Data transfer object for automation information
     * @author Binod Mishra
     */
    @SuppressWarnings('PMD.TooManyFields')
    public class AutomationData {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String description;
        @AuraEnabled
        public String lifecycleStage;
        @AuraEnabled
        public String scheduleFrequency;
        @AuraEnabled
        public DateTime executionTime;
        @AuraEnabled
        public Boolean isActive;
        @AuraEnabled
        public Boolean isCompleted;
        @AuraEnabled
        public String appliesTo;
        @AuraEnabled
        public String formattedExecutionDate;
        @AuraEnabled
        public String emailTemplateId;
        @AuraEnabled
        public String emailTemplateName;
        @AuraEnabled
        public String senderType;
        @AuraEnabled
        public String recipientType;
        @AuraEnabled
        public String statusClass;
        @AuraEnabled
        public Boolean isOnboardingEnabled;
        @AuraEnabled
        public Boolean isReschedule;
        @AuraEnabled
        public String rescheduleReason;

        // SMS configuration
        @AuraEnabled
        public String smsTemplateId;
        @AuraEnabled
        public String smsTemplateName;
        @AuraEnabled
        public String smsTemplateBody;
        @AuraEnabled
        public String smsRecipientType;
        @AuraEnabled
        public String smsPhoneField;
        @AuraEnabled
        public String smsCustomMessage;

        // Task configuration
        @AuraEnabled
        public String taskSubject;
        @AuraEnabled
        public String taskDescription;
        @AuraEnabled
        public String taskType;
        @AuraEnabled
        public String taskPriority;
        @AuraEnabled
        public String taskAssigneeType;
        @AuraEnabled
        public String taskAssigneeQueue;
        @AuraEnabled
        public Date taskDueDateValue;
        @AuraEnabled
        public String taskDueDateLiteral;
        @AuraEnabled
        public Integer taskDynamicDays;

        // Automation types flags
        @AuraEnabled
        public Boolean hasEmail;
        @AuraEnabled
        public Boolean hasSMS;
        @AuraEnabled
        public Boolean hasTask;
    }

    /**
     * @description Data transfer object for email preview
     */
    public class EmailPreviewData {
        @AuraEnabled
        public String subject;
        @AuraEnabled
        public String body;
        @AuraEnabled
        public String recipientName;
        @AuraEnabled
        public String recipientEmail;
        @AuraEnabled
        public String recipientType;
        @AuraEnabled
        public String senderName;
        @AuraEnabled
        public String senderEmail;
        @AuraEnabled
        public String senderType;
    }

    /**
     * @description Reschedules an automation by creating a record-specific clone and skipping the original
     * @param automationId The ID of the automation to reschedule
     * @param recordId The ID of the record
     * @param newExecutionDateTime The new execution date and time
     * @param rescheduleReason The reason for rescheduling
     * @return String The ID of the new automation
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    @AuraEnabled
    public static String rescheduleAutomation(
        String automationId,
        String recordId,
        String newExecutionDateTime,
        String rescheduleReason
    ) {
        try {
            Logger.info(
                'Rescheduling automation: ' +
                    automationId +
                    ' for record: ' +
                    recordId +
                    ' to: ' +
                    newExecutionDateTime +
                    ' with reason: ' +
                    rescheduleReason
            );

            // If executionDateTime is null, use immediate batch instead of creating new automation
            if (String.isBlank(newExecutionDateTime)) {
                Logger.info('Using immediate batch for null execution date');
                Boolean success = triggerAutomationImmediately(automationId, recordId, rescheduleReason);
                return success ? 'IMMEDIATE_BATCH_QUEUED' : null;
            }

            // Otherwise, create a record-specific automation for future execution
            return RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
                automationId,
                recordId,
                newExecutionDateTime,
                false,
                rescheduleReason
            );
        } catch (Exception e) {
            Logger.error('Error rescheduling automation: ' + e.getMessage(), e);
            throw new AuraHandledException('Error rescheduling automation: ' + e.getMessage());
        }
    }

    /**
     * @description Triggers an automation immediately for a specific record
     * @param automationId The ID of the automation to trigger
     * @param recordId The ID of the record
     * @param triggerReason The reason for triggering the automation
     * @return Boolean True if successful
     */
    @AuraEnabled
    public static Boolean triggerAutomationImmediately(String automationId, String recordId, String triggerReason) {
        try {
            Logger.info(
                'Triggering automation immediately for automation ID: ' +
                    automationId +
                    ', record ID: ' +
                    recordId +
                    ' with reason: ' +
                    triggerReason
            );

            if (String.isBlank(automationId) || String.isBlank(recordId)) {
                Logger.error('Automation ID or Record ID is blank');
                return false;
            }

            // Create a temporary automation for immediate execution with the trigger reason
            String tempAutomationId = RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
                automationId,
                recordId,
                null,
                true,
                triggerReason
            );

            Logger.info(
                'Immediate automation created successfully: ' +
                    tempAutomationId +
                    ' for automation: ' +
                    automationId +
                    ', record: ' +
                    recordId
            );
            return true;
        } catch (Exception e) {
            Logger.error('Error triggering automation immediately: ' + e.getMessage(), e);
            throw new AuraHandledException('Error triggering automation: ' + e.getMessage());
        }
    }
}
