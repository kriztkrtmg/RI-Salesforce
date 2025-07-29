/**
 * @description Trigger for Communication_Automation__c object
 *              Processes automations immediately when they are created
 * @author AI Assistant
 */
trigger Communication_Automation_Trigger on Communication_Automation__c(after insert, after update) {
    if (Trigger.isAfter) {
        if (Trigger.isInsert) {
            // Process newly created automations immediately
            RI_CommunicationAutomationTriggerHandler.handleAfterInsert(Trigger.new);
        } else if (Trigger.isUpdate) {
            // Process updated automations if they were activated
            RI_CommunicationAutomationTriggerHandler.handleAfterUpdate(Trigger.new, Trigger.oldMap);
        }
    }
}
