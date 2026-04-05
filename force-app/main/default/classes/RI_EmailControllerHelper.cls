/**
 * @description       : Helper class for RI_EmailController. Contains utility methods for email processing
 *                      address handling, attachments, and template merging.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 07-30-2025
 * @last modified by  : Ranjan Koirala
 **/
@SuppressWarnings('PMD.CognitiveComplexity')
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
     * @throws AuraHandledException if the user does not have access to OrgWideEmailAddress records.
     */
    public static void setFromAddress(Messaging.SingleEmailMessage mail, String fromAddress) {
        if (String.isBlank(fromAddress)) {
            return;
        }
        // Check if the address is an org-wide email
        if (isOrgWideEmailAddress(fromAddress)) {
            setOrgWideEmailAddress(mail, fromAddress);
        } else {
            mail.setReplyTo(fromAddress);
        }
    }

    /**
     * @description Checks if the given email address is an org-wide email address.
     * @param emailAddress The email address to check.
     * @return Boolean True if the email is an org-wide address.
     */
    private static Boolean isOrgWideEmailAddress(String emailAddress) {
        Set<String> orgWideEmailAddresses = new Set<String>{
            'donotreply@renegadeinsurance.com',
            'renewals@renegadeinsurance.com',
            'plchanges@renegadeinsurance.com',
            'cancellations@renegadeinsurance.com'
        };
        return orgWideEmailAddresses.contains(emailAddress);
    }

    /**
     * @description Sets the org-wide email address on the email message.
     * @param mail The email message.
     * @param emailAddress The org-wide email address.
     * Suppresses PMD.ApexCRUDViolation rule as OrgWideEmailAddress doesn't come under Object settings.
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void setOrgWideEmailAddress(Messaging.SingleEmailMessage mail, String emailAddress) {
        List<OrgWideEmailAddress> orgWideEmails = [
            SELECT Id
            FROM OrgWideEmailAddress
            WHERE Address = :emailAddress
            LIMIT 1
        ];

        if (!orgWideEmails.isEmpty()) {
            mail.setOrgWideEmailAddressId(orgWideEmails[0].Id);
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
    @SuppressWarnings('PMD.ExcessiveParameterList')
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
            if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
                throw new AuraHandledException('You do not have access to EmailTemplate records');
            }
            // Fragment senders (e.g. ri_SendEmail) rely on Renegade_Email_Template: images in the
            // fragment are stripped and the middle is merged into body-here. Proposal and other
            // flows that already pass a full HTML document must not be wrapped — wrapping strips
            // all <img> tags and replaces header/footer with the public template (Beaverton address).
            if (body != null && body.toLowerCase().contains('<html')) {
                return body;
            }
            EmailTemplate defaultTemplate = [
                SELECT Id, HtmlValue
                FROM EmailTemplate
                WHERE DeveloperName = 'Renegade_Email_Template'
            ];
            Boolean hasImages = Pattern.compile('<img[^>]*>').matcher(body).find();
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
     * @description Checks if a visualforce template is supported for the given record type.
     * @param template The email template.
     * @param recordSObjectType The record type.
     * @return True if the template is supported, false otherwise.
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
     * @description Checks if a custom or text template is supported for the given record type.
     * @param template The email template.
     * @param recordSObjectType The record type.
     * @return True if the template is supported, false otherwise.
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
