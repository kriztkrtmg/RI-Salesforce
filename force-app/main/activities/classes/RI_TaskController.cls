/**
 * @description Controller for fetching recent Task records related to a record (Account, Policy, Contact, etc.)
 * @author      Arijeet
 * @date        2025-07-01
 * @group       Tasks
 */
public with sharing class RI_TaskController {
    /**
     * @description Get the 5 most recent Task records related to a record
     * @param recordId The Id of the parent record (Account, Policy, Contact, etc.)
     * @return List of up to 5 Task records
     */
    @AuraEnabled(cacheable=true)
    public static List<Task> getRecentTasks(Id recordId) {
        if (!Schema.sObjectType.Task.isAccessible()) {
            return new List<Task>();
        }
        return [
            SELECT
                Id,
                Subject,
                ActivityDate,
                Status,
                Priority,
                Type,
                WhatId,
                WhoId,
                Owner.Name,
                OwnerId,
                Description,
                CreatedDate,
                LastModifiedDate
            FROM Task
            WHERE WhatId = :recordId
            ORDER BY LastModifiedDate DESC
            LIMIT 5
        ];
    }

    /**
     * @description Get picklist values for Task Status field
     * @return List of picklist values with label and value
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getTaskStatusPicklistValues() {
        List<Map<String, String>> options = new List<Map<String, String>>();
        Schema.DescribeFieldResult fieldResult = Task.Status.getDescribe();
        List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
        for (Schema.PicklistEntry f : ple) {
            options.add(new Map<String, String>{ 'label' => f.getLabel(), 'value' => f.getValue() });
        }
        return options;
    }

    /**
     * @description Get picklist values for Task Type field
     * @return List of picklist values with label and value
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getTaskTypePicklistValues() {
        List<Map<String, String>> options = new List<Map<String, String>>();
        Schema.DescribeFieldResult fieldResult = Task.Type.getDescribe();
        List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
        for (Schema.PicklistEntry f : ple) {
            options.add(new Map<String, String>{ 'label' => f.getLabel(), 'value' => f.getValue() });
        }
        return options;
    }

    /**
     * @description Create a new Task record
     * @param taskData Map containing the task data
     */
    @AuraEnabled
    public static void createTask(Map<String, Object> taskData) {
        try {
            Task newTask = new Task();

            // Map the task data to the Task object
            if (taskData.containsKey('Subject')) {
                newTask.Subject = (String) taskData.get('Subject');
            }

            if (taskData.containsKey('Status')) {
                newTask.Status = (String) taskData.get('Status');
            }

            if (taskData.containsKey('Priority')) {
                newTask.Priority = (String) taskData.get('Priority');
            }

            if (taskData.containsKey('Type')) {
                newTask.Type = (String) taskData.get('Type');
            }

            if (taskData.containsKey('ActivityDate')) {
                String activityDateStr = (String) taskData.get('ActivityDate');
                if (String.isNotBlank(activityDateStr)) {
                    newTask.ActivityDate = Date.valueOf(activityDateStr);
                }
            }

            if (taskData.containsKey('Description')) {
                newTask.Description = (String) taskData.get('Description');
            }

            if (taskData.containsKey('WhatId')) {
                newTask.WhatId = (String) taskData.get('WhatId');
            }

            if (taskData.containsKey('AssignedTo')) {
                String assignedTo = (String) taskData.get('AssignedTo');
                if (String.isNotBlank(assignedTo)) {
                    // Try to find user by name or ID
                    List<User> users = [SELECT Id FROM User WHERE Name = :assignedTo OR Id = :assignedTo LIMIT 1];
                    if (!users.isEmpty()) {
                        newTask.OwnerId = users[0].Id;
                    }
                }
            }

            // Set default values if not provided
            if (newTask.ActivityDate == null) {
                newTask.ActivityDate = Date.today();
            }

            if (newTask.Status == null) {
                newTask.Status = 'Not Started';
            }

            if (newTask.Priority == null) {
                newTask.Priority = 'Normal';
            }

            insert newTask;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating task: ' + e.getMessage());
        }
    }
}
