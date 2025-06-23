/**
 * @description       : Service class for email sending operations. Handles email composition and delivery.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-23-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_EmailService {

    /**
     * @description Request object for sending email with files.
     */
    public class EmailRequest {
        /**
         * @description : The email address of the recipient.
         */
        @AuraEnabled public String toAddress {get; set;}
        /**
         * @description : The email address of the sender.
         */
        @AuraEnabled public String fromAddress {get; set;}
        /**
         * @description : The email address of the BCC recipient.
         */
        @AuraEnabled public String bccAddress {get; set;}
        /**
         * @description : The email address of the CC recipient.
         */
        @AuraEnabled public String ccAddress {get; set;}
        /**
         * @description : The subject of the email.
         */
        @AuraEnabled public String subject {get; set;}
        /**
         * @description : The body of the email.
         */
        @AuraEnabled public String body {get; set;}
        /**
         * @description : The Id of the email template to use.
         */
        @AuraEnabled public String templateId {get; set;}
        /**
         * @description : The Id of the record (e.g., Policy) to send the email from.
         */
        @AuraEnabled public Id whatId {get; set;}
        /**
         * @description : The Id of the contact to send the email to.
         */
        @AuraEnabled public Id contactId {get; set;}
        /**
         * @description : The email address of the reply-to recipient.
         */
        @AuraEnabled public String replyTo {get; set;}
        /**
         * @description : The list of base64-encoded files to attach to the email.
         */
        @AuraEnabled public List<Map<String, Object>> base64Files {get; set;}
        /**
         * @description : The list of fileIds to attach to the email.
         */
        public List<String> fileIds {get; set;}
    }

    /**
     * @description : Sends an email.
     * @param params The EmailRequest object containing all email parameters.
     */
    @AuraEnabled
    public static void sendEmail(EmailRequest params) {
        Messaging.SingleEmailMessage mail = createEmailMessage(params);
        sendEmailMessage(mail);
    }

    /**
     * @description : Sends an email with attachments.
     * @param request The EmailRequest object containing all email parameters and files.
     */
    @AuraEnabled
    public static void sendEmailWithFiles(EmailRequest request) {
        Messaging.SingleEmailMessage mail = createEmailMessageWithFiles(request);
        sendEmailMessage(mail);
    }

    /**
     * @description : Creates an email message with standard parameters.
     * @param params The EmailRequest object containing all email parameters.
     * @return Messaging.SingleEmailMessage The configured email message.
     */
    private static Messaging.SingleEmailMessage createEmailMessage(EmailRequest params) {
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();

        RI_EmailControllerHelper.setFromAddress(mail, params.fromAddress);
        RI_EmailControllerHelper.setBccAddresses(mail, params.bccAddress);
        RI_EmailControllerHelper.setCcAddresses(mail, params.ccAddress);
        RI_EmailControllerHelper.setSubjectAndBody(mail, params.subject, params.body, params.templateId);

        mail.setWhatId(params.whatId);
        mail.setTargetObjectId(params.contactId);

        if (params.fileIds != null && !params.fileIds.isEmpty()) {
            mail.setEntityAttachments(params.fileIds);
        }

        return mail;
    }

    /**
     * @description : Creates an email message with file attachments from request.
     * @param request The email request containing all parameters and files.
     * @return Messaging.SingleEmailMessage The configured email message.
     */
    private static Messaging.SingleEmailMessage createEmailMessageWithFiles(EmailRequest request) {
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();

        RI_EmailControllerHelper.setFromAddress(mail, request.fromAddress);
        RI_EmailControllerHelper.setBccAddresses(mail, request.bccAddress);
        RI_EmailControllerHelper.setCcAddresses(mail, request.ccAddress);
        RI_EmailControllerHelper.setSubjectAndBody(mail, request.subject, request.body, request.templateId);

        mail.setWhatId(request.whatId);
        mail.setTargetObjectId(request.contactId);

        if (String.isNotBlank(request.replyTo)) {
            mail.setReplyTo(request.replyTo);
        }

        RI_EmailControllerHelper.setFileAttachmentFromVdocs(mail, request.base64Files);

        return mail;
    }

    /**
     * @description : Sends the email message.
     * @param mail The email message to send.
     */
    private static void sendEmailMessage(Messaging.SingleEmailMessage mail) {
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
    }
}