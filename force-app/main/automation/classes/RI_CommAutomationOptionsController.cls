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
     * @description Returns a curated list of fields for Policy object for building conditions
     * @return List<Map<String, Object>> List of field options for Policy object
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getPolicyFieldOptions() {
        return RI_CommunicationAutomationFieldHelper.getPolicyFieldOptions();
    }
}
