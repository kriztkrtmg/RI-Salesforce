/**
 * @description Trigger handler for Communication_Automation__c object
 *              Processes automations immediately when they are created or updated
 * @author AI Assistant
 */
public with sharing class RI_CommunicationAutomationTriggerHandler {
    /**
     * @description Handles after insert events
     * @param newRecords List of newly inserted Communication_Automation__c records
     */
    public static void handleAfterInsert(List<Communication_Automation__c> newRecords) {
        try {
            System.debug('=== TRIGGER HANDLER: handleAfterInsert called ===');
            System.debug('Number of records: ' + newRecords.size());

            // No immediate processing - all automations should be scheduled
            // and only execute at their designated execution time
            System.debug('Skipping immediate processing - automations will be scheduled for execution');
        } catch (Exception e) {
            System.debug('Error in handleAfterInsert: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            Logger.error('Error in handleAfterInsert: ' + e.getMessage(), e);
            Logger.saveLog();
        }

        System.debug('=== TRIGGER HANDLER: handleAfterInsert completed ===');
    }

    /**
     * @description Handles after update events
     * @param newRecords List of updated Communication_Automation__c records
     * @param oldMap Map of old Communication_Automation__c records
     */
    public static void handleAfterUpdate(
        List<Communication_Automation__c> newRecords,
        Map<Id, Communication_Automation__c> oldMap
    ) {
        try {
            System.debug('=== TRIGGER HANDLER: handleAfterUpdate called ===');

            for (Communication_Automation__c automation : newRecords) {
                Communication_Automation__c oldAutomation = oldMap.get(automation.Id);

                // Only process if automation was explicitly started (Is_Active__c changed from false to true)
                if (wasAutomationActivated(automation, oldAutomation)) {
                    System.debug('Automation activated: ' + automation.Name + ' - scheduling for execution');
                    // The automation will be scheduled by the startAutomation method
                    // No immediate processing here
                }
            }
        } catch (Exception e) {
            Logger.error('Error in handleAfterUpdate: ' + e.getMessage(), e);
            Logger.saveLog();
        }
    }

    /**
     * @description Determines if an automation was activated during update
     * @param newAutomation The new automation record
     * @param oldAutomation The old automation record
     * @return Boolean True if automation was activated
     */
    private static Boolean wasAutomationActivated(
        Communication_Automation__c newAutomation,
        Communication_Automation__c oldAutomation
    ) {
        // Check if Is_Active__c changed from false to true
        return (oldAutomation.Is_Active__c == false || oldAutomation.Is_Active__c == null) &&
            newAutomation.Is_Active__c == true;
    }
}
