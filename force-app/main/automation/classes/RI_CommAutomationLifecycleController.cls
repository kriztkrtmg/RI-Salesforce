/**
 * @description Lifecycle controller for Communication Automation operations
 *              Handles start, stop, and delete operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationLifecycleController {
    /**
     * @description Starts an automation by setting it to active and scheduling it
     * @param automationId The ID of the automation to start
     * @return String Success message
     */
    @AuraEnabled
    public static String startAutomation(String automationId) {
        return RI_CommAutomationLifecycleHelper.startAutomation(automationId);
    }

    /**
     * @description Stops an automation by setting it to inactive and removing its schedule
     * @param automationId The ID of the automation to stop
     * @return String Success message
     */
    @AuraEnabled
    public static String stopAutomation(String automationId) {
        return RI_CommAutomationLifecycleHelper.stopAutomation(automationId);
    }

    /**
     * @description Deletes an automation and all its related records
     * @param automationId The ID of the automation to delete
     * @return String Success message
     */
    @AuraEnabled
    public static String deleteAutomation(String automationId) {
        return RI_CommAutomationLifecycleHelper.deleteAutomation(automationId);
    }
}
