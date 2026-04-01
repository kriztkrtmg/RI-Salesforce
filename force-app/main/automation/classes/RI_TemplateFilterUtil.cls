/**
 * @description Utility class for filtering email and SMS templates based on merge field compatibility
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_TemplateFilterUtil {
    /**
     * @description Filters email templates to only show compatible ones based on recipient type and target object
     * @param templates List of email template options (wrapper objects with label, value, recipientType)
     * @param recipientType The selected recipient type
     * @param targetObject The selected target object
     * @return List<Map<String, String>> Filtered list of compatible templates
     */
    @AuraEnabled
    public static List<Map<String, String>> filterCompatibleEmailTemplates(
        List<Map<String, String>> templates,
        String recipientType,
        String targetObject
    ) {
        try {
            if (!hasValidFilterInputs(templates, recipientType, targetObject)) {
                return templates;
            }

            Set<Id> templateIds = extractTemplateIds(templates);
            if (templateIds.isEmpty()) {
                return templates;
            }

            Map<Id, EmailTemplate> templateMap = queryEmailTemplates(templateIds);
            return filterTemplatesByCompatibility(templates, templateMap, recipientType, targetObject);
        } catch (Exception e) {
            Logger.error('Error filtering compatible templates: ' + e.getMessage(), e);
            return templates; // Return all templates on error
        }
    }

    /**
     * @description Checks if a template is compatible with the recipient type and target object
     * @param templateContent The template content
     * @param recipientType The recipient type
     * @param targetObject The target object
     * @return Boolean True if compatible, false otherwise
     */
    public static Boolean isTemplateCompatible(String templateContent, String recipientType, String targetObject) {
        if (String.isBlank(templateContent)) {
            return true; // Allow empty templates
        }

        if (!isRecipientTypeCompatible(templateContent, recipientType)) {
            return false;
        }

        if (!isTargetObjectCompatible(templateContent, targetObject)) {
            return false;
        }

        return true;
    }

    /**
     * @description Gets template content from EmailTemplate
     * @param template The EmailTemplate record
     * @return String The template content
     */
    public static String getEmailTemplateContent(EmailTemplate template) {
        String content = '';

        if (String.isNotBlank(template.HtmlValue)) {
            content += template.HtmlValue;
        }
        if (String.isNotBlank(template.Body)) {
            content += ' ' + template.Body;
        }
        if (String.isNotBlank(template.Markup)) {
            content += ' ' + template.Markup;
        }
        if (String.isNotBlank(template.Subject)) {
            content += ' ' + template.Subject;
        }

        return content;
    }

    // Private helper methods

    private static Boolean hasValidFilterInputs(
        List<Map<String, String>> templates,
        String recipientType,
        String targetObject
    ) {
        return templates != null &&
            !templates.isEmpty() &&
            String.isNotBlank(recipientType) &&
            String.isNotBlank(targetObject);
    }

    private static Set<Id> extractTemplateIds(List<Map<String, String>> templates) {
        Set<Id> templateIds = new Set<Id>();
        for (Map<String, String> template : templates) {
            if (template.containsKey('value') && String.isNotBlank(template.get('value'))) {
                templateIds.add((Id) template.get('value'));
            }
        }
        return templateIds;
    }

    private static Map<Id, EmailTemplate> queryEmailTemplates(Set<Id> templateIds) {
        return new Map<Id, EmailTemplate>(
            [
                SELECT Id, Subject, HtmlValue, Body, Markup
                FROM EmailTemplate
                WHERE Id IN :templateIds
            ]
        );
    }

    private static List<Map<String, String>> filterTemplatesByCompatibility(
        List<Map<String, String>> templates,
        Map<Id, EmailTemplate> templateMap,
        String recipientType,
        String targetObject
    ) {
        List<Map<String, String>> filteredTemplates = new List<Map<String, String>>();

        for (Map<String, String> template : templates) {
            String templateId = template.get('value');
            if (String.isBlank(templateId)) {
                continue;
            }

            EmailTemplate emailTemplate = templateMap.get((Id) templateId);
            if (emailTemplate == null) {
                continue;
            }

            String content = getEmailTemplateContent(emailTemplate);
            if (isTemplateCompatible(content, recipientType, targetObject)) {
                filteredTemplates.add(template);
            }
        }

        return filteredTemplates;
    }

    private static Boolean isRecipientTypeCompatible(String templateContent, String recipientType) {
        Boolean hasContactMergeFields = templateContent.contains('[!Contact.');
        Boolean hasUserMergeFields = templateContent.contains('[!User.');

        List<String> userRecipientTypes = new List<String>{ 'Primary Producer', 'Account Manager', 'CSR', 'Owner' };

        if (userRecipientTypes.contains(recipientType) && hasContactMergeFields) {
            return false;
        }

        if (recipientType == 'Primary Contact' && hasUserMergeFields) {
            return false;
        }

        return true;
    }

    private static Boolean isTargetObjectCompatible(String templateContent, String targetObject) {
        Boolean hasPolicyMergeFields = templateContent.contains('[!VRNA__Policy__c.');
        Boolean hasAccountMergeFields = templateContent.contains('[!Account.');

        if (targetObject == 'Account' && hasPolicyMergeFields) {
            return false;
        }

        if (
            (targetObject == 'VRNA__Policy__c' || targetObject == 'VRNA__Change_Request_Endorsement__c') &&
            hasAccountMergeFields
        ) {
            return false;
        }

        return true;
    }
}
