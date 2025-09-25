/**
 * @description       : Controller for email-related functionality, including folder management,
 * 						template retrieval, and email sending.
 * @author            : Binod Mishra
 * @group             : Email Management
 * @last modified on  : 09-25-2025
 * @last modified by  : Sankalpa KC
 **/
@SuppressWarnings('PMD.CognitiveComplexity, PMD.ExcessiveParameterList, PMD.ExcessivePublicCount')
public with sharing class RI_EmailController {
    /**
     * @description Request object for sending email with files.
     */
    public class EmailWithFilesRequest {
        /**
         * @description : The email address of the recipient.
         */
        @AuraEnabled
        public String toAddress { get; set; }
        /**
         * @description : The email address of the sender.
         */
        @AuraEnabled
        public String fromAddress { get; set; }
        /**
         * @description : The email address of the BCC recipient.
         */
        @AuraEnabled
        public String bccAddress { get; set; }
        /**
         * @description : The email address of the CC recipient.
         */
        @AuraEnabled
        public String ccAddress { get; set; }
        /**
         * @description : The subject of the email.
         */
        @AuraEnabled
        public String subject { get; set; }
        /**
         * @description : The body of the email.
         */
        @AuraEnabled
        public String body { get; set; }
        /**
         * @description : The Id of the email template to use.
         */
        @AuraEnabled
        public String templateId { get; set; }
        /**
         * @description : The Id of the record (e.g., Policy) to send the email from.
         */
        @AuraEnabled
        public Id whatId { get; set; }
        /**
         * @description : The Id of the contact to send the email to.
         */
        @AuraEnabled
        public Id contactId { get; set; }
        /**
         * @description : The email address of the reply-to recipient.
         */
        @AuraEnabled
        public String replyTo { get; set; }
        /**
         * @description : The list of base64-encoded files to attach to the email.
         */
        @AuraEnabled
        public List<Map<String, Object>> base64Files { get; set; }
    }

    /**
     * @description : Fetches email folders accessible to the current user.
     * @return List<RI_EmailFolderDto> - List of email folders with Id and Name.
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_EmailFolderDto> getEmailFolders() {
        return RI_EmailControllerUtils.getEmailFolders();
    }

    /**
     * @description : Fetches email templates for a given folder.
     * @param recordId The Id of the record (e.g., Policy) to fetch templates for.
     * @param folderId The Id of the folder to fetch templates from.
     * @return List<EmailTemplate> - List of email templates.
     */
    @AuraEnabled(cacheable=true)
    public static List<EmailTemplate> getEmailTemplates(Id recordId, Id folderId) {
        return RI_EmailControllerUtils.getEmailTemplates(recordId, folderId);
    }

    /**
     * @description : Checks if an email template is supported for a given record.
     * @param recordId The Id of the record (e.g., Policy) to check template support for.
     * @param templateId The Id of the email template to check.
     * @return String - Error message if the template is not supported, null otherwise.
     */
    @AuraEnabled(cacheable=true)
    public static String getEmailTemplateAlert(Id recordId, Id templateId) {
        return RI_EmailControllerUtils.getEmailTemplateAlert(recordId, templateId);
    }

    /**
     * @description : Fetches the email address of the current user.
     * @return String - The email address of the current user.
     */
    @AuraEnabled(cacheable=true)
    public static String getCurrentUserEmail() {
        return RI_EmailControllerUtils.getCurrentUserEmail();
    }

    /**
     * @description : Fetches contacts associated with a given record.
     * @param recordId The Id of the record (e.g., Policy) to fetch contacts for.
     * @return List<Contact> - List of contacts associated with the record.
     */
    @AuraEnabled
    public static List<Contact> getContactsForRecord(Id recordId) {
        if (recordId == null) {
            return new List<Contact>();
        }
        if (
            !Schema.sObjectType.Contact.isAccessible() ||
            !Schema.sObjectType.Account.isAccessible() ||
            !Schema.sObjectType.VRNA__Policy__c.isAccessible() ||
            !Schema.sObjectType.Task.isAccessible()
        ) {
            throw new AuraHandledException('You do not have access to Contact, Account, Policy, or Task records');
        }

        String recordType = recordId.getSObjectType().getDescribe().getName();

        switch on recordType {
            when 'VRNA__Policy__c' {
                return [
                    SELECT Id, Name, Email
                    FROM Contact
                    WHERE
                        Email != NULL
                        AND AccountId IN (
                            SELECT VRNA__Account__c
                            FROM VRNA__Policy__c
                            WHERE Id = :recordId AND VRNA__Account__c != NULL
                        )
                ];
            }
            when 'Account' {
                return [SELECT Id, Name, Email FROM Contact WHERE AccountId = :recordId AND Email != NULL];
            }
            when 'Contact' {
                return [SELECT Id, Name, Email FROM Contact WHERE Id = :recordId AND Email != NULL];
            }
            when 'Partner__c' {
                return getContactsForPartner(recordId);
            }
            when 'VRNA__Change_Request_Endorsement__c' {
                return RI_EmailControllerUtils.getContactsForPolicyChangeEndorsement(recordId);
            }
            when 'Task' {
                List<Task> tasks = [SELECT WhatId FROM Task WHERE Id = :recordId AND WhatId != NULL LIMIT 1];
                if (!tasks.isEmpty() && tasks[0].WhatId != null) {
                    return getContactsForRecord(tasks[0].WhatId);
                }
            }
        }
        return new List<Contact>();
    }

    /**
     * @description : Fetches contacts for a given partner record.
     * @param recordId The Id of the partner record.
     * @return List<Contact> - List of contacts for the partner record.
     */
    private static List<Contact> getContactsForPartner(Id recordId) {
        if (!Schema.sObjectType.Partner__c.isAccessible() || !Schema.sObjectType.Contact.isAccessible()) {
            throw new AuraHandledException('You do not have access to Partner__c or Contact records');
        }
        List<Partner__c> partners = [
            SELECT Contact__r.Id, Contact__r.Name, Contact__r.Email
            FROM Partner__c
            WHERE Id = :recordId AND Contact__c != NULL AND Contact__r.Email != NULL
        ];
        List<Contact> contacts = new List<Contact>();
        for (Partner__c partner : partners) {
            if (partner.Contact__r != null) {
                contacts.add(partner.Contact__r);
            }
        }
        return contacts;
    }

    /**
     * @description : Fetches mortgage contacts.
     * @return List<Contact> - List of mortgage contacts.
     */
    @AuraEnabled
    public static List<Contact> getMortgageContacts() {
        if (!Schema.sObjectType.Contact.isAccessible() || !Schema.sObjectType.Account.isAccessible()) {
            throw new AuraHandledException('You do not have access to Contact or Account records');
        }
        return [
            SELECT Id, Name, Email
            FROM Contact
            WHERE Email != NULL AND Account.VRNA__Vendor_Type__c = 'Mortgage Company'
            ORDER BY Name
        ];
    }

    /**
     * @description : Fetches the content of an email template.
     * @param templateId The Id of the email template to fetch content for.
     * @param recordId The Id of the record (e.g., Policy) to fetch template content for.
     * @param contactId The Id of the contact to fetch template content for.
     * @return String - The content of the email template.
     */
    @AuraEnabled(cacheable=true)
    public static String getEmailTemplateContent(Id templateId, Id recordId, Id contactId) {
        try {
            Messaging.SingleEmailMessage result = Messaging.renderStoredEmailTemplate(templateId, contactId, recordId);
            return result.getHtmlBody();
        } catch (Exception ex) {
            throw new AuraHandledException('Error rendering template: ' + ex.getMessage());
        }
    }

    /**
     * @description : Sends an email.
     * @param toAddress The email address of the recipient.
     * @param fromAddress The email address of the sender.
     * @param bccAddress The email address of the BCC recipient.
     * @param ccAddress The email address of the CC recipient.
     * @param subject The subject of the email.
     * @param body The body of the email.
     * @param fileIds The list of fileIds to attach to the email.
     * @param templateId The Id of the email template to use.
     * @param whatId The Id of the record (e.g., Policy) to send the email from.
     * @param contactId The Id of the contact to send the email to.
     */
    @AuraEnabled
    public static void sendEmail(
        String toAddress,
        String fromAddress,
        String bccAddress,
        String ccAddress,
        String subject,
        String body,
        List<String> fileIds,
        String templateId,
        Id whatId,
        Id contactId
    ) {
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        RI_EmailControllerHelper.setFromAddress(mail, fromAddress);
        RI_EmailControllerHelper.setBccAddresses(mail, bccAddress);
        RI_EmailControllerHelper.setCcAddresses(mail, ccAddress);
        RI_EmailControllerHelper.setSubjectAndBody(mail, subject, body, templateId);
        mail.setWhatId(whatId);
        mail.setTargetObjectId(contactId);
        if (fileIds != null && !fileIds.isEmpty()) {
            mail.setEntityAttachments(fileIds);
        }
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
    }

    /**
     * @description : Sends an email with attachments.
     * @param request The EmailWithFilesRequest object containing all email parameters and files.
     */
    @AuraEnabled
    public static void sendEmailWithFiles(EmailWithFilesRequest request) {
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        RI_EmailControllerHelper.setFromAddress(mail, request.fromAddress);
        RI_EmailControllerHelper.setBccAddresses(mail, request.bccAddress);
        RI_EmailControllerHelper.setCcAddresses(mail, request.ccAddress);
        RI_EmailControllerHelper.setSubjectAndBody(mail, request.subject, request.body, request.templateId);
        mail.setWhatId(request.whatId);
        mail.setTargetObjectId(request.contactId);
        if (request.replyTo != null && request.replyTo != '') {
            mail.setReplyTo(request.replyTo);
        }
        RI_EmailControllerHelper.setFileAttachmentFromVdocs(mail, request.base64Files);
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
    }

    /**
     * @description : Removes files from the ContentDocument object.
     * @param contentVersionIds The list of ContentVersionIds to remove.
     */
    @AuraEnabled
    public static void removeFile(List<String> contentVersionIds) {
        RI_EmailControllerUtils.removeFile(contentVersionIds);
    }

    /**
     * @description : Fetches recent EmailMessage records linked to the given record (e.g., Policy) via RelatedToId.
     *                Returns the 5 most recent emails, ordered by MessageDate descending.
     *                Used for displaying a timeline of recent emails in the LWC.
     * @param recordId The Id of the record (e.g., Policy) to fetch emails for.
     * @return List<EmailMessage> - List of recent EmailMessage records.
     * @throws AuraHandledException if the user does not have access to EmailMessage records.
     */
    @AuraEnabled(cacheable=true)
    public static List<EmailMessage> getRecentEmailsForRecord(Id recordId) {
        return RI_EmailControllerUtils.getRecentEmailsForRecord(recordId);
    }
}
