/**
 * @description Helper class for processing task automations in communication automation system.
 * This class handles the creation and assignment of tasks based on automation configurations,
 * including support for various assignee types (Record Owner, Primary Producer, Account Manager, CSR, Queue).
 * @author Binod Mishra
 * @date 2025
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
     * @description Inserts a list of tasks in bulk and returns detailed results
     * @param tasksToInsert List of Task objects to insert
     * @return Database.SaveResult[] Array of save results for logging
     */
    public static Database.SaveResult[] insertBulkTasksWithResults(List<Task> tasksToInsert) {
        try {
            if (tasksToInsert == null || tasksToInsert.isEmpty()) {
                return new List<Database.SaveResult>(); // No tasks to insert
            }

            if (!Schema.sObjectType.Task.isCreateable()) {
                Logger.error('Insufficient permissions to create tasks');
                return new List<Database.SaveResult>();
            }

            // Bulk insert all tasks with allOrNone=false to get results for all
            Database.SaveResult[] results = Database.insert(tasksToInsert, false);

            return results;
        } catch (Exception e) {
            Logger.error('Error inserting bulk tasks with results: ' + e.getMessage());
            return new List<Database.SaveResult>();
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
            Logger.info(
                'Task automation config - Assignee Type: ' +
                    taskAuto.Assignee_Type__c +
                    ', Queue: ' +
                    taskAuto.Assignee_Queue__c
            );

            // Get task assignee
            Id assigneeId = getTaskAssignee(targetRecord, taskAuto, bulkData);
            Logger.info('Resolved assignee ID: ' + assigneeId);

            if (assigneeId == null || !Schema.sObjectType.Task.isCreateable()) {
                Logger.info(
                    'No assignee found for task automation - AssigneeId: ' +
                        assigneeId +
                        ', Task Createable: ' +
                        Schema.sObjectType.Task.isCreateable()
                );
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
            Task newTask = new Task(
                Subject = taskSubject,
                Type = taskAuto.Task_Type__c,
                Priority = taskAuto.Task_Priority__c,
                Status = 'Not Started',
                OwnerId = assigneeId,
                WhatId = targetRecord.Id,
                Description = taskAuto.Task_Description__c,
                ActivityDate = dueDate
            );

            // Set record type if specified and valid
            if (String.isNotBlank(taskAuto.Task_Record_Type__c)) {
                newTask.RecordTypeId = taskAuto.Task_Record_Type__c;
            }
            return newTask;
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
        Logger.info(
            'Getting task assignee - Type: ' + taskAuto.Assignee_Type__c + ', Queue: ' + taskAuto.Assignee_Queue__c
        );

        Id assigneeId = RI_CommAutomationTaskAssignee.getTaskAssignee(
            targetRecord,
            taskAuto.Assignee_Type__c,
            taskAuto.Assignee_Queue__c,
            bulkData
        );

        Logger.info('Task assignee resolution result: ' + assigneeId);
        return assigneeId;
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
     * @description Gets Task Record Type options
     * @return List of record type options with label and value (recordTypeId)
     */
    @AuraEnabled(cacheable=true)
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static List<Map<String, String>> getTaskRecordTypeOptions() {
        List<Map<String, String>> options = new List<Map<String, String>>();
        try {
            List<RecordType> recordTypes = [
                SELECT Id, Name, DeveloperName
                FROM RecordType
                WHERE SObjectType = 'Task' AND IsActive = TRUE
                ORDER BY Name
            ];
            for (RecordType rt : recordTypes) {
                // Filter out Master record type
                if (rt.DeveloperName != 'Master') {
                    options.add(new Map<String, String>{ 'label' => rt.Name, 'value' => rt.Id });
                }
            }
        } catch (Exception e) {
            Logger.error('Error fetching Task record types: ' + e.getMessage());
        }
        return options;
    }
}
