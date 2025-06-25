/**
 * @description Utility class for the RI_EmailController.
 * @author Binod Mishra
 * @date 2025-06-25
 * @version 1.0
 * @group Email Controller
 * @see RI_EmailControllerHelper
 */
public with sharing class RI_EmailControllerUtil {
    /**
     * @description Checks if the user has access to EmailTemplate records.
     * @return True if the user has access, false otherwise.
     */
    public static Boolean hasAccessToEmailTemplate() {
        return Schema.sObjectType.EmailTemplate.isAccessible();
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
}
