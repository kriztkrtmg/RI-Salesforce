/**
 * @description       : Service class for email template operations. Handles template retrieval, validation, and content rendering.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-23-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_EmailTemplateService {

    /**
     * @description : Fetches email templates for a given folder, filtered for templates that are available for the given record type.
     * @param recordId The Id of the record (e.g., Policy) to fetch templates for.
     * @param folderId The Id of the folder to fetch templates from.
     * @return List<EmailTemplate> - List of email templates that are available for the record type.
     */
    @AuraEnabled(cacheable=true)
    public static List<EmailTemplate> getAvailableEmailTemplates(Id recordId, Id folderId) {
        if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailTemplate records');
        }

        String recordSObjectType = recordId.getSObjectType().getDescribe().getName();
        List<EmailTemplate> allTemplates = getTemplatesByFolder(folderId);

        return filterTemplatesByRecordType(allTemplates, recordSObjectType);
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

        EmailTemplate template = getTemplateById(templateId);
        return validateTemplateForRecord(template, recordSObjectType);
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
            Messaging.SingleEmailMessage result = Messaging.renderStoredEmailTemplate(
                templateId,
                contactId,
                recordId
            );
            return result.getHtmlBody();
        } catch (Exception ex) {
            throw new AuraHandledException('Error rendering template: ' + ex.getMessage());
        }
    }

    /**
     * @description : Gets templates by folder ID.
     * @param folderId The folder ID to get templates for.
     * @return List<EmailTemplate> List of templates in the folder.
     */
    private static List<EmailTemplate> getTemplatesByFolder(Id folderId) {
        return [
            SELECT Id, Name, Subject, Body, TemplateType, Markup, HtmlValue, RelatedEntityType
            FROM EmailTemplate
            WHERE IsActive = TRUE AND FolderId = :folderId
        ];
    }

    /**
     * @description : Gets a template by ID.
     * @param templateId The template ID to retrieve.
     * @return EmailTemplate The template record.
     */
    private static EmailTemplate getTemplateById(Id templateId) {
        return [
            SELECT Body, TemplateType, Markup, HtmlValue, RelatedEntityType
            FROM EmailTemplate
            WHERE Id = :templateId
        ];
    }

    /**
     * @description : Filters templates by record type compatibility.
     * @param templates List of templates to filter.
     * @param recordSObjectType The record type to check compatibility for.
     * @return List<EmailTemplate> Filtered list of compatible templates.
     */
    private static List<EmailTemplate> filterTemplatesByRecordType(List<EmailTemplate> templates, String recordSObjectType) {
        List<EmailTemplate> availableTemplates = new List<EmailTemplate>();

        for (EmailTemplate template : templates) {
            if (isTemplateSupportedForRecord(template, recordSObjectType)) {
                availableTemplates.add(template);
            }
        }

        return availableTemplates;
    }

    /**
     * @description : Validates if a template is supported for a given record type.
     * @param template The email template to validate.
     * @param recordSObjectType The record type to validate against.
     * @return String Error message if not supported, null if supported.
     */
    private static String validateTemplateForRecord(EmailTemplate template, String recordSObjectType) {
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
     * @description : Helper method to check if a template is supported for a given record type.
     * @param template The email template to check.
     * @param recordSObjectType The record type to check support for.
     * @return Boolean True if the template is supported for the record type.
     */
    private static Boolean isTemplateSupportedForRecord(EmailTemplate template, String recordSObjectType) {
        if (template.TemplateType == 'visualforce') {
            return RI_EmailControllerHelper.isVisualforceTemplateSupported(template, recordSObjectType);
        } else if (template.TemplateType == 'custom' || template.TemplateType == 'text') {
            return RI_EmailControllerHelper.isCustomOrTextTemplateSupported(template, recordSObjectType);
        }
        return false;
    }
}