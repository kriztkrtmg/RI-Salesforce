/**
 * @description Core controller for Communication Automation operations
 *              Handles save, load, and update operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationCoreController {
    /**
     * @description Saves a communication automation with its related configurations
     * @param automationData The automation configuration data
     * @return String The ID of the created automation
     */
    @AuraEnabled
    public static String saveAutomation(RI_CommAutomationWrapperHelper.AutomationData automationData) {
        return RI_CommAutomationSaveHelper.saveAutomation(automationData);
    }

    /**
     * @description Loads an existing automation with its related configurations
     * @param automationId The ID of the automation to load
     * @return RI_CommAutomationWrapperHelper.AutomationData The automation configuration data
     */
    @AuraEnabled
    public static RI_CommAutomationWrapperHelper.AutomationData loadAutomation(String automationId) {
        return RI_CommAutomationLoadHelper.loadAutomation(automationId);
    }

    /**
     * @description Updates an existing communication automation with its related configurations
     * @param automationId The ID of the automation to update
     * @param automationData The automation configuration data
     * @return String The ID of the updated automation
     */
    @AuraEnabled
    public static String updateAutomation(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        return RI_CommAutomationSaveHelper.updateAutomation(automationId, automationData);
    }

    /**
     * @description Retrieves all communication automations ordered by creation date
     * @return List<Communication_Automation__c> List of all automations
     */
    @AuraEnabled
    public static List<Communication_Automation__c> getAllAutomations() {
        return RI_CommAutomationLoadHelper.getAllAutomations();
    }
}
