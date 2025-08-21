/**
 * @description Helper class for Communication Automation email template operations
 * @author Binod Mishra
 */
public with sharing class RI_CommAutomationEmailTemplateHelper {
    /**
     * @description Returns a list of email templates for selection
     * @return List<Map<String, String>> List of email templates with ID and name
     */
    public static List<Map<String, String>> getEmailTemplates() {
        try {
            List<Map<String, String>> templates = new List<Map<String, String>>();

            if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
                return templates;
            }
            for (EmailTemplate template : [
                SELECT Id, Name, DeveloperName
                FROM EmailTemplate
                WHERE IsActive = TRUE
                ORDER BY Name
            ]) {
                templates.add(
                    new Map<String, String>{
                        'label' => template.Name,
                        'value' => template.Id,
                        'developerName' => template.DeveloperName
                    }
                );
            }

            return templates;
        } catch (Exception e) {
            Logger.error('Error getting email templates: ' + e.getMessage(), e);
            throw new AuraHandledException('Error getting email templates: ' + e.getMessage());
        }
    }

    /**
     * @description Gets email template preview data
     * @param templateId The ID of the email template
     * @return Map<String, Object> Template preview data
     */
    public static Map<String, Object> getEmailTemplatePreview(String templateId) {
        try {
            if (String.isBlank(templateId)) {
                throw new AuraHandledException('Template ID is required.');
            }

            List<EmailTemplate> templates = [
                SELECT Id, Name, Subject, Body, HtmlValue, TemplateType
                FROM EmailTemplate
                WHERE Id = :templateId AND IsActive = TRUE
                LIMIT 1
            ];

            if (templates.isEmpty()) {
                throw new AuraHandledException('Template not found or inactive.');
            }

            EmailTemplate template = templates[0];

            Map<String, Object> result = new Map<String, Object>{
                'name' => template.Name,
                'subject' => template.Subject,
                'body' => String.isNotBlank(template.HtmlValue) ? template.HtmlValue : template.Body,
                'templateType' => template.TemplateType
            };

            return result;
        } catch (Exception e) {
            Logger.error('Error getting email template preview: ' + e.getMessage(), e);
            throw new AuraHandledException('Error getting email template preview: ' + e.getMessage());
        }
    }
}
