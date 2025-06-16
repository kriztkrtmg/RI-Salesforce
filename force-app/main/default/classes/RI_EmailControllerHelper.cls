/**
 * @description       : Helper class for RI_EmailController. Contains utility methods for email processing, address handling, attachments, and template merging.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-17-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_EmailControllerHelper {
    /**
     * @description Extracts the object name from a template body string.
     * @param body The template body string.
     * @return The extracted object name, or null if not found.
     */
    public static String extractObjectName(String body) {
        Pattern pattern = Pattern.compile('\\{!(\\w+)(\\.[\\w_]+)?\\}');
        Matcher matcher = pattern.matcher(body);
        if (matcher.find()) {
            return matcher.group(1);
        }
        return null;
    }

    /**
     * @description Sets the from address on a SingleEmailMessage, using OrgWideEmailAddress if appropriate.
     * @param mail The email message.
     * @param fromAddress The from address.
     */
    public static void setFromAddress(Messaging.SingleEmailMessage mail, String fromAddress) {
        if( !OrgWideEmailAddress.SObjectType.getDescribe().isAccessible()){
            throw new AuraHandledException('You do not have access to OrgWideEmailAddress records');
        }
        if (String.isNotBlank(fromAddress)) {
            Set<String> orgWideEmailAddresses = new Set<String>{
                'donotreply@renegadeinsurance.com',
                'renewals@renegadeinsurance.com',
                'plchanges@renegadeinsurance.com'
            };
            if (orgWideEmailAddresses.contains(fromAddress)) {
                List<OrgWideEmailAddress> orgWideEmails = [
                    SELECT Id
                    FROM OrgWideEmailAddress
                    WHERE Address = :fromAddress
                    LIMIT 1
                ];
                if (orgWideEmails != null && !orgWideEmails.isEmpty()) {
                    mail.setOrgWideEmailAddressId(orgWideEmails[0].Id);
                }
            } else {
                mail.setReplyTo(fromAddress);
            }
        }
    }

    /**
     * @description Sets the BCC addresses on a SingleEmailMessage.
     * @param mail The email message.
     * @param bccAddress The BCC address string (comma-separated).
     */
    public static void setBccAddresses(Messaging.SingleEmailMessage mail, String bccAddress) {
        if (String.isNotBlank(bccAddress)) {
            List<String> bccList = new List<String>();
            for (String email : bccAddress.split(',')) {
                bccList.add(email.trim());
            }
            mail.setBccAddresses(bccList);
        }
    }

    /**
     * @description Sets the CC addresses on a SingleEmailMessage.
     * @param mail The email message.
     * @param ccAddress The CC address string (comma-separated).
     */
    public static void setCcAddresses(Messaging.SingleEmailMessage mail, String ccAddress) {
        if (String.isNotBlank(ccAddress)) {
            List<String> ccList = new List<String>();
            for (String email : ccAddress.split(',')) {
                ccList.add(email.trim());
            }
            mail.setCcAddresses(ccList);
        }
    }

    /**
     * @description Sets file attachments from VDocs on a SingleEmailMessage.
     * @param mail The email message.
     * @param base64Files The list of base64-encoded file maps.
     */
    public static void setFileAttachmentFromVdocs(
        Messaging.SingleEmailMessage mail,
        List<Map<String, Object>> base64Files
    ) {
        if (base64Files != null && !base64Files.isEmpty()) {
            List<Messaging.Emailfileattachment> attachments = new List<Messaging.Emailfileattachment>();
            for (Map<String, Object> fileData : base64Files) {
                if (
                    fileData.containsKey('base64String') &&
                    fileData.containsKey('fileName') &&
                    fileData.get('base64String') != null &&
                    fileData.get('fileName') != null
                ) {
                    String base64String = (String) fileData.get('base64String');
                    String fileName = (String) fileData.get('fileName');
                    Blob fileBlob = EncodingUtil.base64Decode(base64String);
                    Messaging.Emailfileattachment attachment = new Messaging.Emailfileattachment();
                    attachment.setBody(fileBlob);
                    attachment.setFileName(fileName);
                    attachments.add(attachment);
                }
            }
            if (!attachments.isEmpty()) {
                mail.setFileAttachments(attachments);
            }
        }
    }

    /**
     * @description Sets the subject and body or template on a SingleEmailMessage.
     * @param mail The email message.
     * @param subject The subject.
     * @param body The body.
     * @param templateId The template Id.
     */
    public static void setSubjectAndBody(
        Messaging.SingleEmailMessage mail,
        String subject,
        String body,
        String templateId
    ) {
        if (templateId != null && !String.isEmpty(templateId)) {
            mail.setTemplateId(templateId);
        } else {
            mail.setSubject(subject);
            mail.setHtmlBody(mergeTemplate(body, subject));
        }
    }

    /**
     * @description Merges the template body and subject into the default template.
     * @param body The body content.
     * @param subject The subject content.
     * @return The merged HTML content.
     */
    public static String mergeTemplate(String body, String subject) {
        try {
            EmailTemplate defaultTemplate = [
                SELECT Id, HtmlValue
                FROM EmailTemplate
                WHERE DeveloperName = 'Renegade_Email_Template'
            ];
            Boolean hasImages = Pattern.matches('.*<img[^>]*>.*', body);
            if (defaultTemplate != null && hasImages) {
                String htmlValueWithoutImages = body.replaceAll('<img[^>]*>', '');
                return defaultTemplate.HtmlValue.replace('body-here', htmlValueWithoutImages)
                    .replace('subject-here', subject);
            }
            return body;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Checks if a visualforce template is supported for the given record type.
     */
    public static Boolean isVisualforceTemplateSupported(EmailTemplate template, String recordSObjectType) {
        String markup = template.Markup;
        Pattern pattern = Pattern.compile('relatedToType=\"([^\"]+)\"');
        Matcher matcher = pattern.matcher(markup);
        if (matcher.find()) {
            String relatedToType = matcher.group(1);
            return relatedToType == recordSObjectType;
        }
        return false;
    }

    /**
     * Checks if a custom or text template is supported for the given record type.
     */
    public static Boolean isCustomOrTextTemplateSupported(EmailTemplate template, String recordSObjectType) {
        String body = template.HtmlValue != null ? template.HtmlValue : template.Body;
        if (body.contains('{!')) {
            String objectName = extractObjectName(body);
            return objectName == recordSObjectType;
        }
        return template.RelatedEntityType == recordSObjectType;
    }
}
