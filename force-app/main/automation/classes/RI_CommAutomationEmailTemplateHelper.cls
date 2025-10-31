/**
 * @description Helper class for Communication Automation email template operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationEmailTemplateHelper {
    /**
     * @description Returns a list of email templates filtered by lifecycle folder
     * @param lifecycleStage The lifecycle stage to filter templates by (e.g., Prospective, Onboarding, etc.)
     * @return List<Map<String, String>> List of email templates with ID and name
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static List<Map<String, String>> getEmailTemplates(String lifecycleStage) {
        try {
            List<Map<String, String>> templates = new List<Map<String, String>>();

            if (!Schema.sObjectType.EmailTemplate.isAccessible() || String.isBlank(lifecycleStage)) {
                Logger.warn('User does not have access to EmailTemplate');
                return templates;
            }

            Logger.info('Filtering email templates by lifecycle stage: ' + lifecycleStage);
            Id folderId = RI_EmailTemplateFolderUtility.getFolderByLifecycleStage(lifecycleStage);

            if (folderId == null) {
                Logger.warn('No folder found for lifecycle stage: ' + lifecycleStage + ', returning empty list');
                return templates;
            }
            // Query templates with folder filter
            String query = 'SELECT Id, Name, DeveloperName, FolderId, Folder.Name FROM EmailTemplate WHERE IsActive = TRUE AND FolderId = :folderId ORDER BY Name';

            Logger.info('Email template query: ' + query);
            List<EmailTemplate> queriedTemplates = Database.query(query);
            Logger.info('Found ' + queriedTemplates.size() + ' email templates');

            for (EmailTemplate template : queriedTemplates) {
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
