/**
 * @description Helper class for processing task automations in communication automation system.
 * This class handles the creation and assignment of tasks based on automation configurations,
 * including support for various assignee types (Record Owner, Primary Producer, Account Manager, CSR, Queue).
 * @author AI Assistant
 */
public with sharing class RI_CommAutomationTaskHelper {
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
     * @description Create a task from automation configuration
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
     * @description Get task assignee based on automation configuration
     * @param targetRecord The target record
     * @param taskAuto The task automation configuration
     * @param bulkData Pre-queried data
     * @return User/Queue ID for assignment
     */
    private static Id getTaskAssignee(sObject targetRecord, Task_Automation__c taskAuto, Map<String, Object> bulkData) {
        String assigneeType = taskAuto.Assignee_Type__c;

        // Use map-based approach to reduce cyclomatic complexity
        Map<String, AssigneeResolver> assigneeResolvers = new Map<String, AssigneeResolver>{
            'Record Owner' => new RecordOwnerResolver(),
            'Primary Producer' => new PrimaryProducerResolver(),
            'Account Manager' => new AccountManagerResolver(),
            'CSR' => new CSRResolver(),
            'Specific User' => new RecordOwnerResolver(), // Fallback to record owner
            'Queue' => new QueueResolver(taskAuto.Assignee_Queue__c)
        };

        AssigneeResolver resolver = assigneeResolvers.get(assigneeType);
        if (resolver != null) {
            return resolver.resolve(targetRecord, bulkData);
        }

        // Default fallback
        return getRecordOwner(targetRecord);
    }

    /**
     * @description Interface for assignee resolution
     */
    private interface AssigneeResolver {
        /**
         * @description Resolve the assignee for the given record
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return Id of the resolved assignee
         */
        Id resolve(sObject targetRecord, Map<String, Object> bulkData);
    }

    /**
     * @description Record owner assignee resolver
     */
    private class RecordOwnerResolver implements AssigneeResolver {
        /**
         * @description Resolve record owner as assignee
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return Record owner ID
         */
        public Id resolve(sObject targetRecord, Map<String, Object> bulkData) {
            return getRecordOwner(targetRecord);
        }
    }

    /**
     * @description Primary producer assignee resolver
     */
    private class PrimaryProducerResolver implements AssigneeResolver {
        /**
         * @description Resolve primary producer as assignee
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return Primary producer ID
         */
        public Id resolve(sObject targetRecord, Map<String, Object> bulkData) {
            return getPrimaryProducerAssignee(targetRecord, bulkData);
        }
    }

    /**
     * @description Account manager assignee resolver
     */
    private class AccountManagerResolver implements AssigneeResolver {
        /**
         * @description Resolve account manager as assignee
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return Account manager ID
         */
        public Id resolve(sObject targetRecord, Map<String, Object> bulkData) {
            return getAccountManagerAssignee(targetRecord, bulkData);
        }
    }

    /**
     * @description CSR assignee resolver
     */
    private class CSRResolver implements AssigneeResolver {
        /**
         * @description Resolve CSR as assignee
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return CSR ID
         */
        public Id resolve(sObject targetRecord, Map<String, Object> bulkData) {
            return getCSRAssignee(targetRecord, bulkData);
        }
    }

    /**
     * @description Queue assignee resolver
     */
    private class QueueResolver implements AssigneeResolver {
        private String queueName;

        /**
         * @description Constructor for queue resolver
         * @param queueName The queue name to resolve
         */
        public QueueResolver(String queueName) {
            this.queueName = queueName;
        }

        /**
         * @description Resolve queue as assignee
         * @param targetRecord The target record
         * @param bulkData Pre-queried data
         * @return Queue ID
         */
        public Id resolve(sObject targetRecord, Map<String, Object> bulkData) {
            return getQueueAssignee(this.queueName);
        }
    }

    /**
     * @description Get record owner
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
     * @description Get primary producer assignee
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
                if (bulkData == null || !bulkData.containsKey('producerUserMap')) {
                    return null;
                }
                Map<Id, User> producerUserMap = (Map<Id, User>) bulkData.get('producerUserMap');
                if (producerUserMap.containsKey(policy.VRNA__Primary_Producer__c)) {
                    return producerUserMap.get(policy.VRNA__Primary_Producer__c).Id;
                }
            }
            return null;
        } catch (Exception e) {
            Logger.error('Error getting primary producer assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get account manager assignee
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
                if (bulkData == null || !bulkData.containsKey('accountManagerUserMap')) {
                    return null;
                }
                Map<Id, User> accountManagerUserMap = (Map<Id, User>) bulkData.get('accountManagerUserMap');
                if (accountManagerUserMap.containsKey(policy.VRNA__Account__c)) {
                    return accountManagerUserMap.get(policy.VRNA__Account__c).Id;
                }
            }

            return null;
        } catch (Exception e) {
            Logger.error('Error getting account manager assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get CSR assignee (placeholder for future implementation)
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
     * @description Get queue assignee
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
