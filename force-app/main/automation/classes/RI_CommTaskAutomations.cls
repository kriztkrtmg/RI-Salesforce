/**
 * @description Handler class for Task Automation operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommTaskAutomations {
    /**
     * @description Updates task automation records
     * @param automationId The automation ID
     * @param automationData The automation data
     * @date 2025
     */
    public static void updateTaskAutomations(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        try {
            if (!Schema.sObjectType.Task_Automation__c.isAccessible()) {
                return;
            }

            // Get existing task automation records
            List<Task_Automation__c> existingTasks = [
                SELECT
                    Id,
                    Task_Subject__c,
                    Task_Description__c,
                    Task_Type__c,
                    Task_Priority__c,
                    Assignee_Type__c,
                    Assignee_Queue__c,
                    Due_Date_Value__c,
                    Due_Date_Literal__c,
                    Dynamic_Days__c,
                    Task_Record_Type__c
                FROM Task_Automation__c
                WHERE Communication_Automation__c = :automationId
            ];

            processTaskAutomationLogic(existingTasks, automationData, automationId);
        } catch (Exception e) {
            Logger.error('Error updating task automations: ' + e.getMessage(), e);
            return;
        }
    }

    /**
     * @description Processes the task automation logic (update existing or create new)
     * @param existingTasks List of existing task automation records
     * @param automationData The automation data
     * @param automationId The automation ID
     * @date 2025
     */
    @SuppressWarnings('PMD.ApexCRUDViolation, PMD.CyclomaticComplexity')
    private static void processTaskAutomationLogic(
        List<Task_Automation__c> existingTasks,
        RI_CommAutomationWrapperHelper.AutomationData automationData,
        String automationId
    ) {
        List<SObject> taskRecords = new List<SObject>();

        if (!existingTasks.isEmpty() && automationData.enableTask && String.isNotBlank(automationData.taskSubject)) {
            // Update existing Task_Automation__c
            Task_Automation__c existingTask = existingTasks[0];
            RI_CommAutoRelatedRecordHandler.updateTaskAutomationFields(existingTask, automationData);
            update existingTask;
        } else if (
            existingTasks.isEmpty() &&
            automationData.enableTask &&
            String.isNotBlank(automationData.taskSubject)
        ) {
            // Create new Task_Automation__c
            RI_CommAutoRelatedRecordHandler.createTaskAutomation(automationData, automationId, taskRecords);
            if (!taskRecords.isEmpty()) {
                insert taskRecords;
            }
        } else if (!existingTasks.isEmpty() && !automationData.enableTask) {
            // Delete existing task automations when enableTask is false
            deleteTaskAutomations(existingTasks, automationData.enableTask);
        }
    }
    /**
     * @description Deletes the task automation if the enableTask flag is false
     * @param existingTasks List of existing task automation records
     * @param enableTask The enableTask flag
     * @date 2025
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void deleteTaskAutomations(List<Task_Automation__c> existingTasks, Boolean enableTask) {
        if (!existingTasks.isEmpty() && !enableTask && Schema.sObjectType.Task_Automation__c.isDeletable()) {
            delete existingTasks;
        }
    }
}
