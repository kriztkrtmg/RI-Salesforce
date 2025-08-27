/**
 * @description Service class for handling email operations related to document requests.
 * Extracted from RI_Document_Request to reduce cyclomatic complexity and improve maintainability.
 * @author Sumee
 * @date 2025-08-25
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_DocumentRequestEmailService {
    /**
     * @description Email template configuration for document requests
     */
    public class EmailTemplateConfig {
        public EmailTemplate regularTemplate;
        public EmailTemplate uwTemplate;

        /**
         * @description Constructor for EmailTemplateConfig
         * @param regular Regular document request email template
         * @param uw Underwriting submission email template
         */
        public EmailTemplateConfig(EmailTemplate regular, EmailTemplate uw) {
            this.regularTemplate = regular;
            this.uwTemplate = uw;
        }
    }

    /**
     * @description Email recipient configuration
     */
    public class EmailRecipient {
        public String email;
        public String name;
        public Id contactId;
        public Boolean isUnderwritingSubmission;

        /**
         * @description Constructor for EmailRecipient
         * @param email Recipient email address
         * @param name Recipient name
         * @param contactId Associated contact ID (can be null)
         * @param isUnderwritingSubmission Whether this is from underwriting submission
         */
        public EmailRecipient(String email, String name, Id contactId, Boolean isUnderwritingSubmission) {
            this.email = email;
            this.name = name;
            this.contactId = contactId;
            this.isUnderwritingSubmission = isUnderwritingSubmission;
        }
    }

    /**
     * @description Send emails for document requests
     * @param documentRequests List of document requests to process
     * @param emailRecipients Map of document request ID to email recipient
     * @param templateConfig Email template configuration
     */
    public static void sendDocumentRequestEmails(
        List<Document_Request__c> documentRequests,
        Map<Id, EmailRecipient> emailRecipients,
        EmailTemplateConfig templateConfig
    ) {
        try {
            Logger.info('RI_DocumentRequestEmailService.sendDocumentRequestEmails - Starting email processing');

            if (!validatePermissions()) {
                return;
            }

            List<Messaging.SingleEmailMessage> emailList = buildEmailList(
                documentRequests,
                emailRecipients,
                templateConfig
            );

            if (!emailList.isEmpty()) {
                Messaging.sendEmail(emailList);
                Logger.info('Sent ' + emailList.size() + ' document request emails');
            }

            Logger.saveLog();
        } catch (Exception ex) {
            Logger.error('Error in sendDocumentRequestEmails: ' + ex.getMessage(), ex);
            Logger.saveLog();
        }
    }

    /**
     * @description Validate CRUD permissions for email operations
     * @return Boolean True if permissions are valid, false otherwise
     */
    private static Boolean validatePermissions() {
        if (!Schema.sObjectType.Contact.isCreateable() || !Schema.sObjectType.Contact.isDeletable()) {
            Logger.error('Insufficient permissions to create/delete Contact records');
            return false;
        }
        return true;
    }

    /**
     * @description Build list of email messages for document requests
     * @param documentRequests List of document requests
     * @param emailRecipients Map of email recipients
     * @param templateConfig Email template configuration
     * @return List<Messaging.SingleEmailMessage> List of email messages
     */
    private static List<Messaging.SingleEmailMessage> buildEmailList(
        List<Document_Request__c> documentRequests,
        Map<Id, EmailRecipient> emailRecipients,
        EmailTemplateConfig templateConfig
    ) {
        List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
        List<Contact> tempContactsToDelete = new List<Contact>();

        for (Document_Request__c docRequest : documentRequests) {
            EmailRecipient recipient = emailRecipients.get(docRequest.Id);
            if (isValidRecipient(recipient)) {
                Messaging.SingleEmailMessage email = createEmailMessage(
                    docRequest,
                    recipient,
                    templateConfig,
                    tempContactsToDelete
                );

                if (email != null) {
                    emailList.add(email);
                }
            }
        }

        cleanupTemporaryContacts(tempContactsToDelete);
        return emailList;
    }

    /**
     * @description Check if recipient is valid for email sending
     * @param recipient Email recipient
     * @return Boolean True if valid, false otherwise
     */
    private static Boolean isValidRecipient(EmailRecipient recipient) {
        return recipient != null && String.isNotBlank(recipient.email);
    }

    /**
     * @description Clean up temporary contacts
     * @param tempContactsToDelete List of temporary contacts to delete
     */
    private static void cleanupTemporaryContacts(List<Contact> tempContactsToDelete) {
        // Don't delete temporary contacts for UW submissions to ensure activity tracking works
        // The contacts will be cleaned up by a separate process if needed
        if (!tempContactsToDelete.isEmpty()) {
            Logger.info(
                'Skipping cleanup of ' +
                    tempContactsToDelete.size() +
                    ' temporary contacts to preserve activity tracking'
            );
        }
    }

    /**
     * @description Create email message for document request
     * @param docRequest The document request record
     * @param recipient Email recipient configuration
     * @param templateConfig Email template configuration
     * @param tempContactsToDelete List to track temporary contacts for cleanup
     * @return Messaging.SingleEmailMessage The configured email message, or null if not configured
     */
    private static Messaging.SingleEmailMessage createEmailMessage(
        Document_Request__c docRequest,
        EmailRecipient recipient,
        EmailTemplateConfig templateConfig,
        List<Contact> tempContactsToDelete
    ) {
        if (recipient.isUnderwritingSubmission) {
            return createUnderwritingSubmissionEmail(
                docRequest,
                recipient,
                templateConfig.uwTemplate,
                tempContactsToDelete
            );
        } else {
            return createRegularDocumentEmail(docRequest, recipient, templateConfig.regularTemplate);
        }
    }

    /**
     * @description Create email for underwriting submission document request
     * @param docRequest The document request record
     * @param recipient Email recipient configuration
     * @param uwTemplate The UW email template
     * @param tempContactsToDelete List to track temporary contacts for cleanup (not used for UW emails)
     * @return Messaging.SingleEmailMessage The configured email message, or null if not configured
     */
    private static Messaging.SingleEmailMessage createUnderwritingSubmissionEmail(
        Document_Request__c docRequest,
        EmailRecipient recipient,
        EmailTemplate uwTemplate,
        List<Contact> tempContactsToDelete
    ) {
        if (uwTemplate == null) {
            Logger.error('UW email template not found for document request: ' + docRequest.Id);
            return null;
        }

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new List<String>{ recipient.email });
        email.setTreatTargetObjectAsRecipient(false);
        email.setTemplateId(uwTemplate.id);
        email.setwhatId(docRequest.id);

        // Always create a contact for UW emails to ensure proper activity tracking
        Contact emailContact;
        if (String.isNotBlank(recipient.contactId)) {
            // Use existing contact
            emailContact = [SELECT Id, FirstName, LastName, Email FROM Contact WHERE Id = :recipient.contactId LIMIT 1];
            Logger.info('Using existing user contact for UW email: ' + recipient.contactId);
        } else {
            // Create temporary contact for proper activity tracking
            emailContact = createTemporaryContact(recipient.name, recipient.email);
            insert emailContact;
            tempContactsToDelete.add(emailContact);
            Logger.info('Created temporary contact for UW email: ' + emailContact.Id);
        }

        email.setTargetObjectId(emailContact.Id);
        email.setSaveAsActivity(true);

        Logger.info(
            'Sending UW document request email to submitted user: ' +
                recipient.email +
                ' for document request: ' +
                docRequest.Id
        );
        return email;
    }

    /**
     * @description Create email for regular document request
     * @param docRequest The document request record
     * @param recipient Email recipient configuration
     * @param regularTemplate The regular email template
     * @return Messaging.SingleEmailMessage The configured email message, or null if not configured
     */
    private static Messaging.SingleEmailMessage createRegularDocumentEmail(
        Document_Request__c docRequest,
        EmailRecipient recipient,
        EmailTemplate regularTemplate
    ) {
        if (regularTemplate == null) {
            Logger.error('Regular email template not found for document request: ' + docRequest.Id);
            return null;
        }

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new List<String>{ recipient.email });
        email.setTreatTargetObjectAsRecipient(false);
        email.setTargetObjectId(recipient.contactId);
        email.setTemplateId(regularTemplate.id);
        email.setwhatId(docRequest.id);
        email.setSaveAsActivity(true);

        Logger.info(
            'Sending regular document request email to account contact: ' +
                recipient.email +
                ' for document request: ' +
                docRequest.Id
        );
        return email;
    }

    /**
     * @description Create temporary contact for email template
     * @param recipientName The recipient name
     * @param recipientEmail The recipient email
     * @return Contact The temporary contact record
     */
    private static Contact createTemporaryContact(String recipientName, String recipientEmail) {
        String firstName = recipientName != null ? recipientName.split(' ')[0] : 'Client';
        String lastName = recipientName != null && recipientName.contains(' ')
            ? recipientName.substring(recipientName.indexOf(' ') + 1)
            : 'Representative';

        return new Contact(FirstName = firstName, LastName = lastName, Email = recipientEmail);
    }

    /**
     * @description Get email templates for document requests
     * @return EmailTemplateConfig Configuration containing both email templates
     */
    public static EmailTemplateConfig getEmailTemplates() {
        // Validate CRUD permissions
        if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
            Logger.error('Insufficient permissions to access EmailTemplate records');
            return new EmailTemplateConfig(null, null);
        }

        List<EmailTemplate> templateList = [
            SELECT Id, Subject, Description, HtmlValue, DeveloperName, Body
            FROM EmailTemplate
            WHERE DeveloperName IN ('Document_Outreach_Request', 'Document_Outreach_Request_UW')
        ];

        EmailTemplate regularTemplate = null;
        EmailTemplate uwTemplate = null;

        for (EmailTemplate template : templateList) {
            if (template.DeveloperName == 'Document_Outreach_Request') {
                regularTemplate = template;
            } else if (template.DeveloperName == 'Document_Outreach_Request_UW') {
                uwTemplate = template;
            }
        }

        return new EmailTemplateConfig(regularTemplate, uwTemplate);
    }
}
