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
}
