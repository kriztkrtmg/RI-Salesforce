/**
 * @description Controller for the Onboarding Sequence LWC component
 * Handles automation queries and management for different object types
 *
 * @author Binod Mishra
 * @date 2025-01-27
 */
@SuppressWarnings(
    'PMD.ExcessivePublicCount, PMD.ExcessiveParameterList, PMD.CyclomaticComplexity, PMD.StdCyclomaticComplexity'
)
public with sharing class RI_OnboardingSequenceController {
    /**
     * @description Gets the CreatedDate of a record by its ID
     * @param recordId The ID of the record
     * @return The CreatedDate of the record
     */
    @AuraEnabled(cacheable=true)
    public static DateTime getRecordCreatedDate(String recordId) {
        try {
            RI_OnboardingSequenceHelper.validateRecordId(recordId);
            String objectType = RI_OnboardingSequenceHelper.getObjectTypeFromId(recordId);
            String query =
                'SELECT CreatedDate FROM ' +
                String.escapeSingleQuotes(objectType) +
                ' WHERE Id = :recordId LIMIT 1';
            List<SObject> records = Database.query(query);
            return records.isEmpty() ? null : (DateTime) records[0].get('CreatedDate');
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching record created date: ' + e.getMessage());
        }
    }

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

            // Only show automations whose primary producer (derived from the record)
            // has explicitly subscribed to the automation via user activation.
            List<Communication_Automation__c> subscribedAutomations = RI_OnboardingSequenceHelper.filterAutomationsByUserSubscription(
                automations,
                record,
                objectType
            );

            return RI_OnboardingSequenceHelper.buildRecordAutomationsList(subscribedAutomations, record, objectType);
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
    @SuppressWarnings('PMD.ExcessiveParameterList')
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

            // Query the email template to check if it's custom HTML
            if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
                throw new AuraHandledException('You do not have access to EmailTemplate records');
            }

            EmailTemplate template = [
                SELECT Id, TemplateType, Subject, HtmlValue, Body
                FROM EmailTemplate
                WHERE Id = :templateId
                LIMIT 1
            ];

            EmailPreviewData preview = new EmailPreviewData();

            // For custom HTML templates, use RI_FieldMerger to resolve custom merge fields
            if (template.TemplateType == 'custom' || template.TemplateType == 'html') {
                preview = getCustomTemplatePreview(template, recordId, recipientType, senderType);
            } else {
                // For standard templates, use Salesforce's renderStoredEmailTemplate
                preview = getStandardTemplatePreview(templateId, recordId, recipientType, senderType);
            }

            return preview;
        } catch (Exception e) {
            throw new AuraHandledException('Error loading email preview: ' + e.getMessage());
        }
    }

    /**
     * @description Gets preview for standard email templates
     * @param templateId The email template ID
     * @param recordId The record ID
     * @param recipientType The recipient type
     * @param senderType The sender type
     * @return EmailPreviewData The email preview data
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static EmailPreviewData getStandardTemplatePreview(
        String templateId,
        String recordId,
        String recipientType,
        String senderType
    ) {
        // Determine the appropriate recipient based on recipient type and record type
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(recordId, recipientType);

        // Use renderStoredEmailTemplate to get the rendered email with merge fields replaced
        Messaging.SingleEmailMessage result = Messaging.renderStoredEmailTemplate(templateId, recipientId, recordId);

        EmailPreviewData preview = new EmailPreviewData();
        preview.subject = result.getSubject();
        preview.body = result.getHtmlBody() != null ? result.getHtmlBody() : result.getPlainTextBody();

        // Populate recipient and sender details
        populatePreviewMetadata(preview, recordId, recipientType, senderType);

        return preview;
    }

    /**
     * @description Gets preview for custom HTML templates using RI_FieldMerger
     * @param template The email template
     * @param recordId The record ID
     * @param recipientType The recipient type
     * @param senderType The sender type
     * @return EmailPreviewData The email preview data
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static EmailPreviewData getCustomTemplatePreview(
        EmailTemplate template,
        String recordId,
        String recipientType,
        String senderType
    ) {
        String bodyContent = template.HtmlValue != null ? template.HtmlValue : template.Body;
        String subjectContent = template.Subject;

        // If record ID is provided, resolve custom merge fields
        if (String.isNotBlank(recordId)) {
            Id recordIdObj = (Id) recordId;
            String objectType = recordIdObj.getSObjectType().getDescribe().getName();

            // Query records and resolve merge fields
            if (objectType == 'VRNA__Policy__c') {
                VRNA__Policy__c policy = RI_CommAutomationSMSTemplateHelper.queryPolicyWithRelationships(recordIdObj);
                Contact contact = RI_CommAutomationSMSTemplateHelper.queryPrimaryContact(policy.VRNA__Account__c);
                // Don't extract standalone Account from Policy - all Account fields come through Policy relationship
                bodyContent = RI_FieldMerger.mergeTemplate(bodyContent, contact, null, policy, null);
                subjectContent = RI_FieldMerger.mergeTemplate(subjectContent, contact, null, policy, null);
            } else if (objectType == 'Account') {
                Account account = RI_CommAutomationSMSTemplateHelper.queryAccountWithFields(recordIdObj);
                Contact contact = RI_CommAutomationSMSTemplateHelper.queryPrimaryContact(recordIdObj);
                bodyContent = RI_FieldMerger.mergeTemplate(bodyContent, contact, null, null, account);
                subjectContent = RI_FieldMerger.mergeTemplate(subjectContent, contact, null, null, account);
            }
        }

        EmailPreviewData preview = new EmailPreviewData();
        preview.subject = subjectContent;
        preview.body = bodyContent;

        // Populate recipient and sender details
        populatePreviewMetadata(preview, recordId, recipientType, senderType);

        return preview;
    }

    /**
     * @description Custom exception type for onboarding automation operations.
     */
    public class AutomationException extends Exception {
    }

    /**
     * @description Sends a one-off test email using already-prepared content from the preview.
     *              Subject and body are passed in from the LWC (after merge), and the email
     *              is sent to the currently logged-in user's email address using the
     *              Do Not Reply org-wide email address when available.
     * @param subject The email subject to use (may be null/blank)
     * @param htmlBody The HTML body to send (already merged), optional
     * @param textBody The plain-text body to send if htmlBody is blank, optional
     * @return String The email address the test message was sent to.
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ApexCRUDViolation, PMD.NcssMethodCount, PMD.StdCyclomaticComplexity')
    public static String sendTestAutomationEmail(String subject, String htmlBody, String textBody) {
        try {
            String currentUserEmail = UserInfo.getUserEmail();
            if (String.isBlank(currentUserEmail)) {
                throw new AutomationException('Current user does not have an email address configured.');
            }

            // Fallbacks for missing content
            String finalSubject = String.isNotBlank(subject) ? subject : 'Test Email';
            String finalHtmlBody = htmlBody;
            String finalTextBody = textBody;

            if (String.isBlank(finalHtmlBody) && String.isBlank(finalTextBody)) {
                finalTextBody = 'This is a test email.';
            }

            Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
            msg.setToAddresses(new List<String>{ currentUserEmail });
            msg.setSubject(finalSubject);
            if (String.isNotBlank(finalHtmlBody)) {
                msg.setHtmlBody(finalHtmlBody);
            } else if (String.isNotBlank(finalTextBody)) {
                msg.setPlainTextBody(finalTextBody);
            }
            msg.setSaveAsActivity(false);

            // Optionally set DoNotReply org-wide email address if available
            try {
                if (Schema.sObjectType.OrgWideEmailAddress.isAccessible()) {
                    List<OrgWideEmailAddress> owes = [
                        SELECT Id
                        FROM OrgWideEmailAddress
                        WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = TRUE
                        LIMIT 1
                    ];
                    if (!owes.isEmpty()) {
                        msg.setOrgWideEmailAddressId(owes[0].Id);
                    }
                }
            } catch (Exception e) {
                Logger.warn('Unable to set DoNotReply org-wide email for test send: ' + e.getMessage());
            }

            if (!Test.isRunningTest()) {
                Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ msg });
            }

            // Return the email address the test was sent to
            return currentUserEmail;
        } catch (Exception e) {
            Logger.error('Error sending test email: ' + e.getMessage(), e);
            throw new AutomationException('Error sending test email: ' + e.getMessage());
        }
    }

    /**
     * @description Populates recipient and sender metadata for preview
     * @param preview The preview data object to populate
     * @param recordId The record ID
     * @param recipientType The recipient type
     * @param senderType The sender type
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void populatePreviewMetadata(
        EmailPreviewData preview,
        String recordId,
        String recipientType,
        String senderType
    ) {
        // Get recipient details
        Id recipientId = RI_EmailPreviewHelper.getRecipientForEmailTemplate(recordId, recipientType);
        Map<String, String> recipientDetails = RI_EmailPreviewHelper.getRecipientDetails(recipientId, recipientType);
        preview.recipientName = recipientDetails.get('name');
        preview.recipientEmail = recipientDetails.get('email');
        preview.recipientType = recipientType;

        // Get sender details
        Id senderId = RI_EmailPreviewHelper.getSenderForEmailTemplate(recordId, senderType);
        Map<String, String> senderDetails = RI_EmailPreviewHelper.getSenderDetails(senderId, senderType);
        preview.senderName = senderDetails.get('name');
        preview.senderEmail = senderDetails.get('email');
        preview.senderType = senderType;
    }

    /**
     * @description Data transfer object for automation information
     * @author Binod Mishra
     */
    @SuppressWarnings('PMD.TooManyFields')
    public class AutomationData {
        /** @description Automation record ID */
        @AuraEnabled
        public String id;
        /** @description Automation name */
        @AuraEnabled
        public String name;
        /** @description Automation description */
        @AuraEnabled
        public String description;
        /** @description Lifecycle stage the automation belongs to */
        @AuraEnabled
        public String lifecycleStage;
        /** @description Schedule frequency of the automation */
        @AuraEnabled
        public String scheduleFrequency;
        /** @description Execution time of the automation */
        @AuraEnabled
        public DateTime executionTime;
        /** @description Whether the automation is currently active */
        @AuraEnabled
        public Boolean isActive;
        /** @description Whether the automation has completed */
        @AuraEnabled
        public Boolean isCompleted;
        /** @description Object type the automation applies to */
        @AuraEnabled
        public String appliesTo;
        /** @description Formatted execution date for display */
        @AuraEnabled
        public String formattedExecutionDate;
        /** @description Email template ID associated with the automation */
        @AuraEnabled
        public String emailTemplateId;
        /** @description Email template name */
        @AuraEnabled
        public String emailTemplateName;
        /** @description Sender type for the automation */
        @AuraEnabled
        public String senderType;
        /** @description Recipient type for the automation */
        @AuraEnabled
        public String recipientType;
        /** @description CSS class for status display */
        @AuraEnabled
        public String statusClass;
        /** @description Whether onboarding is enabled for this record */
        @AuraEnabled
        public Boolean isOnboardingEnabled;
        /** @description Whether this is a rescheduled automation */
        @AuraEnabled
        public Boolean isReschedule;
        /** @description Reason for rescheduling */
        @AuraEnabled
        public String rescheduleReason;
        /** @description Next scheduled execution time */
        @AuraEnabled
        public DateTime nextExecutionTime;
        /** @description Owner ID of the automation */
        @AuraEnabled
        public Id ownerId;
        /** @description Owner name of the automation */
        @AuraEnabled
        public String ownerName;
        /** @description SMS template ID */
        @AuraEnabled
        public String smsTemplateId;
        /** @description SMS template name */
        @AuraEnabled
        public String smsTemplateName;
        /** @description SMS template body content */
        @AuraEnabled
        public String smsTemplateBody;
        /** @description SMS recipient type */
        @AuraEnabled
        public String smsRecipientType;
        /** @description Custom SMS message content */
        @AuraEnabled
        public String smsCustomMessage;
        /** @description Task subject line */
        @AuraEnabled
        public String taskSubject;
        /** @description Task description */
        @AuraEnabled
        public String taskDescription;
        /** @description Task type */
        @AuraEnabled
        public String taskType;
        /** @description Task priority level */
        @AuraEnabled
        public String taskPriority;
        /** @description Task assignee type */
        @AuraEnabled
        public String taskAssigneeType;
        /** @description Task assignee queue name */
        @AuraEnabled
        public String taskAssigneeQueue;
        /** @description Task due date value */
        @AuraEnabled
        public Date taskDueDateValue;
        /** @description Task due date literal expression */
        @AuraEnabled
        public String taskDueDateLiteral;
        /** @description Number of dynamic days for task due date */
        @AuraEnabled
        public Integer taskDynamicDays;
        /** @description Whether the automation has an email channel */
        @AuraEnabled
        public Boolean hasEmail;
        /** @description Whether the automation has an SMS channel */
        @AuraEnabled
        public Boolean hasSMS;
        /** @description Whether the automation has a task channel */
        @AuraEnabled
        public Boolean hasTask;
        /** @description Automation type (Custom or System Automation) */
        @AuraEnabled
        public String automationType;
        /** @description Whether the current user is an admin */
        @AuraEnabled
        public Boolean isAdmin;
        /** @description Whether the current user is the automation owner */
        @AuraEnabled
        public Boolean isOwner;
        /** @description Calculated execution date based on the record's date field and where clause offset */
        @AuraEnabled
        public Date calculatedExecutionDate;
    }

    /**
     * @description Data transfer object for email preview
     */
    public class EmailPreviewData {
        /** @description Email subject line */
        @AuraEnabled
        public String subject;
        /** @description Email body content (HTML or plain text) */
        @AuraEnabled
        public String body;
        /** @description Recipient display name */
        @AuraEnabled
        public String recipientName;
        /** @description Recipient email address */
        @AuraEnabled
        public String recipientEmail;
        /** @description Recipient type */
        @AuraEnabled
        public String recipientType;
        /** @description Sender display name */
        @AuraEnabled
        public String senderName;
        /** @description Sender email address */
        @AuraEnabled
        public String senderEmail;
        /** @description Sender type */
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
