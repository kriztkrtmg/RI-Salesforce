/**
 * @description Options controller for Communication Automation operations
 *              Handles template and options-related operations
 * @author Binod Mishra
 */
public with sharing class RI_CommAutomationOptionsController {
    /**
     * @description Gets available email templates
     * @return List<Map<String, String>> List of email templates with ID and name
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getEmailTemplates() {
        return RI_CommAutomationEmailTemplateHelper.getEmailTemplates();
    }

    /**
     * @description Gets email template preview data
     * @param templateId The ID of the email template
     * @return Map<String, Object> Template preview data
     */
    @AuraEnabled
    public static Map<String, Object> getEmailTemplatePreview(String templateId) {
        return RI_CommAutomationEmailTemplateHelper.getEmailTemplatePreview(templateId);
    }

    /**
     * @description Returns a curated list of fields for Policy object for building conditions
     * @return List<Map<String, Object>> List of field options for Policy object
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getPolicyFieldOptions() {
        return RI_CommunicationAutomationFieldHelper.getPolicyFieldOptions();
    }

    /**
     * @description Returns a list of agents for selection
     * @return List<Map<String, String>> List of agent options
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAgentOptions() {
        return RI_CommAutomationOptionsHelper.getAgentOptions();
    }

    /**
     * @description Returns a list of agencies for selection
     * @return List<Map<String, String>> List of agency options
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getAgencyOptions() {
        return RI_CommAutomationOptionsHelper.getAgencyOptions();
    }
}
