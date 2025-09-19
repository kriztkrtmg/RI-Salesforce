/**
 * @description Helper class for processing task automations in communication automation system.
 * This class handles the creation and assignment of tasks based on automation configurations,
 * including support for various assignee types (Record Owner, Primary Producer, Account Manager, CSR, Queue).
 * @author Binod Mishra
 */
public with sharing class RI_CommAutomationTaskHelper {
    /**
     * @description Prepares tasks for a target record without inserting them
     * @param targetRecord The target record (Policy, Account, etc.)
     * @param automation The communication automation record
     * @param bulkData Pre-queried data to avoid queries in loops
     * @return List of Task objects to be inserted later
     */
    public static List<Task> prepareTasksForRecord(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        try {
            // Check if task automation is configured
            if (automation.Task_Automations__r == null || automation.Task_Automations__r.isEmpty()) {
                return new List<Task>(); // No task automation, return empty list
            }

            // Collect all tasks to be created
            List<Task> tasksToInsert = new List<Task>();

            for (Task_Automation__c taskAuto : automation.Task_Automations__r) {
                Task newTask = createTaskFromAutomation(targetRecord, taskAuto, bulkData);
                if (newTask != null) {
                    tasksToInsert.add(newTask);
                }
            }

            return tasksToInsert;
        } catch (Exception e) {
            Logger.error('Error preparing tasks for record: ' + e.getMessage());
            return new List<Task>();
        }
    }

    /**
     * @description Process task automation for a target record
     * @param targetRecord The target record (Policy, Account, etc.)
     * @param automation The communication automation record
     * @param bulkData Pre-queried data to avoid queries in loops
     * @return Boolean indicating success/failure
     */
    public static Boolean processTaskAutomation(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        try {
            // Prepare tasks for this record
            List<Task> tasksToInsert = prepareTasksForRecord(targetRecord, automation, bulkData);

            // Bulk insert all tasks
            if (!tasksToInsert.isEmpty() && Schema.sObjectType.Task.isCreateable()) {
                insert tasksToInsert;
                Logger.info('Successfully created ' + tasksToInsert.size() + ' tasks for record: ' + targetRecord.Id);
            }

            return true;
        } catch (Exception e) {
            Logger.error('Error processing task automation: ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Inserts a list of tasks in bulk
     * @param tasksToInsert List of Task objects to insert
     * @return Boolean indicating success/failure
     */
    public static Boolean insertBulkTasks(List<Task> tasksToInsert) {
        try {
            if (tasksToInsert == null || tasksToInsert.isEmpty()) {
                return true; // No tasks to insert, consider it successful
            }

            if (!Schema.sObjectType.Task.isCreateable()) {
                Logger.error('Insufficient permissions to create tasks');
                return false;
            }

            // Bulk insert all tasks
            insert tasksToInsert;
            Logger.info('Successfully created ' + tasksToInsert.size() + ' tasks in bulk');
            return true;
        } catch (Exception e) {
            Logger.error('Error inserting bulk tasks: ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Create a task from automation configuration
     * @param targetRecord The target record
     * @param taskAuto The task automation configuration
     * @param bulkData Pre-queried data
     * @return Task object or null if creation fails
     */
    private static Task createTaskFromAutomation(
        sObject targetRecord,
        Task_Automation__c taskAuto,
        Map<String, Object> bulkData
    ) {
        try {
            // Get task assignee
            Id assigneeId = getTaskAssignee(targetRecord, taskAuto, bulkData);
            if (assigneeId == null || !Schema.sObjectType.Task.isCreateable()) {
                Logger.info('No assignee found for task automation');
                return null;
            }

            // Calculate due date based on task automation configuration
            Date dueDate = calculateTaskDueDate(taskAuto);

            // Get record name for subject
            String recordName = (String) targetRecord.get('Name');
            String taskSubject = String.isNotBlank(recordName)
                ? taskAuto.Task_Subject__c + ' - ' + recordName
                : taskAuto.Task_Subject__c;

            // Create task
            return new Task(
                Subject = taskSubject,
                Type = taskAuto.Task_Type__c,
                Priority = taskAuto.Task_Priority__c,
                Status = 'Not Started',
                OwnerId = assigneeId,
                WhatId = targetRecord.Id,
                Description = taskAuto.Task_Description__c,
                ActivityDate = dueDate
            );
        } catch (Exception e) {
            Logger.error('Error creating task from automation: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get task assignee based on automation configuration
     * @param targetRecord The target record
     * @param taskAuto The task automation configuration
     * @param bulkData Pre-queried data
     * @return User/Queue ID for assignment
     */
    private static Id getTaskAssignee(sObject targetRecord, Task_Automation__c taskAuto, Map<String, Object> bulkData) {
        return RI_CommAutomationTaskAssignee.getTaskAssignee(
            targetRecord,
            taskAuto.Assignee_Type__c,
            taskAuto.Assignee_Queue__c,
            bulkData
        );
    }

    /**
     * @description Calculate task due date based on task automation configuration
     * @param taskAuto The task automation configuration
     * @return Date The calculated due date
     */
    private static Date calculateTaskDueDate(Task_Automation__c taskAuto) {
        try {
            // If a fixed due date value is set, use it
            if (taskAuto.Due_Date_Value__c != null) {
                return taskAuto.Due_Date_Value__c;
            }

            // If a due date literal is set, calculate based on it
            if (String.isNotBlank(taskAuto.Due_Date_Literal__c)) {
                Date baseDate = getBaseDateFromLiteral(taskAuto.Due_Date_Literal__c);

                // Apply dynamic days if specified
                if (taskAuto.Dynamic_Days__c != null) {
                    return baseDate.addDays(Integer.valueOf(taskAuto.Dynamic_Days__c));
                }

                return baseDate;
            }

            // Default to tomorrow if no due date configuration
            return Date.today().addDays(1);
        } catch (Exception e) {
            Logger.error('Error calculating task due date: ' + e.getMessage());
            // Fallback to tomorrow
            return Date.today().addDays(1);
        }
    }

    /**
     * @description Get base date from date literal
     * @param literal The date literal (TODAY, TOMORROW, etc.)
     * @return Date The base date
     */
    private static Date getBaseDateFromLiteral(String literal) {
        switch on literal {
            when 'TODAY' {
                return Date.today();
            }
            when 'TOMORROW' {
                return Date.today().addDays(1);
            }
            when 'NEXT_WEEK' {
                return Date.today().addDays(7);
            }
            when 'NEXT_MONTH' {
                return Date.today().addMonths(1);
            }
            when else {
                // Default to today for unknown literals
                return Date.today();
            }
        }
    }

    /**
     * @description Get task type options for UI
     * @return List of task type options
     */
    public static List<Map<String, String>> getTaskTypeOptions() {
        return new List<Map<String, String>>{
            new Map<String, String>{ 'label' => 'Call', 'value' => 'Call' },
            new Map<String, String>{ 'label' => 'Email', 'value' => 'Email' },
            new Map<String, String>{ 'label' => 'Meeting', 'value' => 'Meeting' },
            new Map<String, String>{ 'label' => 'Other', 'value' => 'Other' }
        };
    }

    /**
     * @description Get task priority options for UI
     * @return List of task priority options
     */
    public static List<Map<String, String>> getTaskPriorityOptions() {
        return new List<Map<String, String>>{
            new Map<String, String>{ 'label' => 'Low', 'value' => 'Low' },
            new Map<String, String>{ 'label' => 'Normal', 'value' => 'Normal' },
            new Map<String, String>{ 'label' => 'High', 'value' => 'High' }
        };
    }

    /**
     * @description Get assignee type options for UI
     * @return List of assignee type options
     */
    public static List<Map<String, String>> getAssigneeTypeOptions() {
        return new List<Map<String, String>>{
            new Map<String, String>{ 'label' => 'Record Owner', 'value' => 'Record Owner' },
            new Map<String, String>{ 'label' => 'Primary Producer', 'value' => 'Primary Producer' },
            new Map<String, String>{ 'label' => 'Account Manager', 'value' => 'Account Manager' },
            new Map<String, String>{ 'label' => 'CSR', 'value' => 'CSR' },
            new Map<String, String>{ 'label' => 'Specific User', 'value' => 'Specific User' },
            new Map<String, String>{ 'label' => 'Queue', 'value' => 'Queue' }
        };
    }
}
