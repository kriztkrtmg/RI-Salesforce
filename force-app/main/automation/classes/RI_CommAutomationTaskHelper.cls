public with sharing class RI_CommAutomationTaskHelper {
    /**
     * Process task automation for a target record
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
            // Check if task automation is configured
            if (automation.Task_Automations__r == null || automation.Task_Automations__r.isEmpty()) {
                return true; // No task automation, consider it successful
            }

            // Process each task automation configuration
            Boolean allTasksSuccessful = true;
            for (Task_Automation__c taskAuto : automation.Task_Automations__r) {
                Boolean taskSuccess = createTaskFromAutomation(targetRecord, taskAuto, bulkData);
                if (!taskSuccess) {
                    allTasksSuccessful = false;
                }
            }

            return allTasksSuccessful;
        } catch (Exception e) {
            Logger.error('Error processing task automation: ' + e.getMessage());
            return false;
        }
    }

    /**
     * Create a task from automation configuration
     * @param targetRecord The target record
     * @param taskAuto The task automation configuration
     * @param bulkData Pre-queried data
     * @return Boolean indicating success
     */
    private static Boolean createTaskFromAutomation(
        sObject targetRecord,
        Task_Automation__c taskAuto,
        Map<String, Object> bulkData
    ) {
        try {
            // Get task assignee
            Id assigneeId = getTaskAssignee(targetRecord, taskAuto, bulkData);
            if (assigneeId == null || !Schema.sObjectType.Task.isCreateable()) {
                Logger.info('No assignee found for task automation');
                return false;
            }

            // Calculate due date (default to tomorrow for now)
            Date dueDate = Date.today().addDays(1);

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

            // Insert task
            insert newTask;

            Logger.info('Task created successfully: ' + newTask.Id);
            return true;
        } catch (Exception e) {
            Logger.error('Error creating task from automation: ' + e.getMessage());
            return false;
        }
    }

    /**
     * Get task assignee based on automation configuration
     * @param targetRecord The target record
     * @param taskAuto The task automation configuration
     * @param bulkData Pre-queried data
     * @return User/Queue ID for assignment
     */
    private static Id getTaskAssignee(sObject targetRecord, Task_Automation__c taskAuto, Map<String, Object> bulkData) {
        String assigneeType = taskAuto.Assignee_Type__c;

        switch on assigneeType {
            when 'Record Owner' {
                return getRecordOwner(targetRecord);
            }
            when 'Primary Producer' {
                return getPrimaryProducerAssignee(targetRecord, bulkData);
            }
            when 'Account Manager' {
                return getAccountManagerAssignee(targetRecord, bulkData);
            }
            when 'CSR' {
                return getCSRAssignee(targetRecord, bulkData);
            }
            when 'Specific User' {
                // Specific User assignment removed - assignee field no longer supported
                return getRecordOwner(targetRecord);
            }
            when 'Queue' {
                return getQueueAssignee(taskAuto.Assignee_Queue__c);
            }
            when else {
                return getRecordOwner(targetRecord);
            }
        }
    }

    /**
     * Get record owner
     * @param targetRecord The target record
     * @return Owner ID
     */
    private static Id getRecordOwner(sObject targetRecord) {
        if (targetRecord.get('OwnerId') != null) {
            return (Id) targetRecord.get('OwnerId');
        }
        return null;
    }

    /**
     * Get primary producer assignee
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Primary producer user ID
     */
    private static Id getPrimaryProducerAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            if (targetRecord.getSObjectType() == VRNA__Policy__c.SObjectType) {
                VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
                if (policy.VRNA__Primary_Producer__c == null || !Schema.sObjectType.User.isAccessible()) {
                    return null;
                }
                // Get producer user from bulk data if available
                if (bulkData != null && bulkData.containsKey('producerUserMap')) {
                    Map<Id, User> producerUserMap = (Map<Id, User>) bulkData.get('producerUserMap');
                    if (producerUserMap.containsKey(policy.VRNA__Primary_Producer__c)) {
                        return producerUserMap.get(policy.VRNA__Primary_Producer__c).Id;
                    }
                }

                // Fallback: query producer user
                User producerUser = [SELECT Id FROM User WHERE Id = :policy.VRNA__Primary_Producer__c LIMIT 1];
                return producerUser.Id;
            }
            return null;
        } catch (Exception e) {
            Logger.error('Error getting primary producer assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * Get account manager assignee
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Account manager user ID
     */
    private static Id getAccountManagerAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            if (targetRecord.getSObjectType() == VRNA__Policy__c.SObjectType) {
                VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
                if (policy.VRNA__Account__c == null || !Schema.sObjectType.Account.isAccessible()) {
                    return null;
                }
                // Get account manager from bulk data if available
                if (bulkData != null && bulkData.containsKey('accountManagerUserMap')) {
                    Map<Id, User> accountManagerUserMap = (Map<Id, User>) bulkData.get('accountManagerUserMap');
                    if (accountManagerUserMap.containsKey(policy.VRNA__Account__c)) {
                        return accountManagerUserMap.get(policy.VRNA__Account__c).Id;
                    }
                }

                // Fallback: query account manager
                Account acc = [
                    SELECT VRNA__Account_Manager__c
                    FROM Account
                    WHERE Id = :policy.VRNA__Account__c
                    LIMIT 1
                ];
                if (acc.VRNA__Account_Manager__c == null) {
                    return null;
                }
                return acc.VRNA__Account_Manager__c;
            }

            return null;
        } catch (Exception e) {
            Logger.error('Error getting account manager assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * Get CSR assignee (placeholder for future implementation)
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return CSR user ID
     */
    private static Id getCSRAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        // TODO: Implement CSR assignment logic
        // This could be based on policy type, account, or other criteria
        return null;
    }

    /**
     * Get queue assignee
     * @param queueName The queue name
     * @return Queue ID
     */
    private static Id getQueueAssignee(String queueName) {
        try {
            if (
                String.isBlank(queueName) ||
                !Schema.sObjectType.Group.isAccessible() ||
                !Schema.sObjectType.QueueSobject.isAccessible()
            ) {
                return null;
            }

            // Query for the queue by DeveloperName and check if it supports Task objects
            List<Group> queues = [
                SELECT Id, DeveloperName
                FROM Group
                WHERE Type = 'Queue' AND DeveloperName = :queueName
                LIMIT 1
            ];

            if (!queues.isEmpty()) {
                Id queueId = queues[0].Id;

                // Check if this queue supports Task objects
                List<QueueSobject> queueSobjects = [
                    SELECT Id
                    FROM QueueSobject
                    WHERE QueueId = :queueId AND SobjectType = 'Task'
                    LIMIT 1
                ];

                if (!queueSobjects.isEmpty()) {
                    return queueId;
                } else {
                    Logger.error(
                        'Queue "' +
                            queueName +
                            '" does not support Task objects. Please configure the queue to support Task objects.'
                    );
                    return null;
                }
            }

            Logger.error('Queue not found: ' + queueName);
            return null;
        } catch (Exception e) {
            Logger.error('Error getting queue assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * Get task type options for UI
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
     * Get task priority options for UI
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
     * Get assignee type options for UI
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
