/**
 * @description       : Controller for email-related functionality, including folder management,
 * 						template retrieval, and email sending.
 * @author            : Binod Mishra
 * @group             : Email Management
 * @last modified on  : 09-18-2025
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
        if (!Schema.sObjectType.EmailTemplate.isAccessible() || !Schema.sObjectType.UserRecordAccess.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailTemplate or UserRecordAccess records');
        }

        Id userId = UserInfo.getUserId();

        List<EmailTemplate> allEmailTemplates = [
            SELECT FolderId, FolderName
            FROM EmailTemplate
            WHERE IsActive = TRUE
            ORDER BY FolderName
        ];

        Map<Id, String> folderIdAndNameMap = new Map<Id, String>();
        for (EmailTemplate template : allEmailTemplates) {
            if (!folderIdAndNameMap.containsKey(template.FolderId)) {
                folderIdAndNameMap.put(template.FolderId, template.FolderName);
            }
        }

        Map<Id, UserRecordAccess> folderAccessMap = new Map<Id, UserRecordAccess>(
            [
                SELECT RecordId, HasReadAccess
                FROM UserRecordAccess
                WHERE UserId = :userId AND RecordId IN :folderIdAndNameMap.keySet()
            ]
        );

        List<RI_EmailFolderDto> emailFolderDtos = new List<RI_EmailFolderDto>();

        for (Id folderId : folderAccessMap.keySet()) {
            if (folderAccessMap.get(folderId).HasReadAccess) {
                emailFolderDtos.add(new RI_EmailFolderDto(folderId, folderIdAndNameMap.get(folderId)));
            }
        }

        emailFolderDtos.sort();
        return emailFolderDtos;
    }

    /**
     * @description : Fetches email templates for a given folder.
     * @param recordId The Id of the record (e.g., Policy) to fetch templates for.
     * @param folderId The Id of the folder to fetch templates from.
     * @return List<EmailTemplate> - List of email templates.
     */
    @AuraEnabled(cacheable=true)
    public static List<EmailTemplate> getEmailTemplates(Id recordId, Id folderId) {
        if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailTemplate records');
        }
        List<EmailTemplate> allTemplates = [
            SELECT Id, Name, Subject, Body, TemplateType, Markup, HtmlValue
            FROM EmailTemplate
            WHERE IsActive = TRUE AND FolderId = :folderId
        ];
        return allTemplates;
    }

    /**
     * @description : Checks if an email template is supported for a given record.
     * @param recordId The Id of the record (e.g., Policy) to check template support for.
     * @param templateId The Id of the email template to check.
     * @return String - Error message if the template is not supported, null otherwise.
     */
    @AuraEnabled(cacheable=true)
    public static String getEmailTemplateAlert(Id recordId, Id templateId) {
        String recordSObjectType = recordId.getSObjectType().getDescribe().getName();
        if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailTemplate records');
        }
        EmailTemplate template = [
            SELECT Body, TemplateType, Markup, HtmlValue, RelatedEntityType
            FROM EmailTemplate
            WHERE Id = :templateId
        ];

        if (template.TemplateType == 'visualforce') {
            if (RI_EmailControllerHelper.isVisualforceTemplateSupported(template, recordSObjectType)) {
                return null;
            }
        } else if (template.TemplateType == 'custom' || template.TemplateType == 'text') {
            if (RI_EmailControllerHelper.isCustomOrTextTemplateSupported(template, recordSObjectType)) {
                return null;
            }
        }
        return 'Selected email template is not supported in this record.';
    }

    /**
     * @description : Fetches the email address of the current user.
     * @return String - The email address of the current user.
     */
    @AuraEnabled(cacheable=true)
    public static String getCurrentUserEmail() {
        if (!Schema.sObjectType.User.isAccessible()) {
            throw new AuraHandledException('You do not have access to User records');
        }
        return [SELECT Email FROM User WHERE Id = :UserInfo.getUserId()].Email;
    }

    /**
     * @description : Fetches contacts associated with a given record.
     * @param recordId The Id of the record (e.g., Policy) to fetch contacts for.
     * @return List<Contact> - List of contacts associated with the record.
     */
    @AuraEnabled(cacheable=true)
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
                return [SELECT Id, Name, Email FROM Contact WHERE Partner_ID__c = :recordId AND Email != NULL];
            }
            when 'VRNA__Change_Request_Endorsement__c' {
                return getContactsForPolicyChangeEndorsement(recordId);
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
        try {
            if (
                !Schema.sObjectType.ContentDocument.isAccessible() ||
                !Schema.sObjectType.ContentDocument.isDeletable() ||
                !Schema.sObjectType.ContentVersion.isAccessible()
            ) {
                throw new AuraHandledException('You do not have access to ContentDocument or ContentVersion records');
            }
            List<ContentDocument> contentDocs = [
                SELECT Id
                FROM ContentDocument
                WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id IN :contentVersionIds)
            ];

            if (!contentDocs.isEmpty()) {
                delete contentDocs;
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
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
        if (recordId == null) {
            return new List<EmailMessage>();
        }
        if (!Schema.sObjectType.EmailMessage.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailMessage records');
        }
        return [
            SELECT
                Id,
                Subject,
                FromAddress,
                ToAddress,
                CcAddress,
                BccAddress,
                MessageDate,
                Status,
                TextBody,
                HtmlBody,
                CreatedBy.Name
            FROM EmailMessage
            WHERE RelatedToId = :recordId
            ORDER BY MessageDate DESC
            LIMIT 5
        ];
    }

    /**
     * @description : Helper method to fetch contacts associated with a policy change endorsement.
     * @param recordId The Id of the policy change endorsement record.
     * @return List<Contact> - List of contacts associated with the policy change endorsement's account.
     * @throws AuraHandledException if the user does not have access to required records.
     */
    private static List<Contact> getContactsForPolicyChangeEndorsement(Id recordId) {
        if (
            !Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible() ||
            !Schema.sObjectType.Contact.isAccessible()
        ) {
            throw new AuraHandledException('You do not have access to Change Request Endorsement or Contact records');
        }

        VRNA__Change_Request_Endorsement__c policyChange = [
            SELECT VRNA__Policy__r.VRNA__Account__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE Id = :recordId AND VRNA__Policy__r.VRNA__Account__c != NULL
        ];

        if (policyChange != null) {
            return [
                SELECT Id, Name, Email
                FROM Contact
                WHERE AccountId = :policyChange.VRNA__Policy__r.VRNA__Account__c AND Email != NULL
            ];
        }
        return new List<Contact>();
    }
}
