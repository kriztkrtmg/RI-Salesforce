/**
 * @description       : Service class for closing Non-Renewal Followup Tasks
 * @author            : Prakash
 * @group             : Task Services
 * @last modified on  : 2025-08-25
 * @last modified by  : Prakash
 **/

public without sharing class TFS_PriorPolicyTaskClosureService {
    private static final String POLICY_PREFIX = Schema.SObjectType.VRNA__Policy__c.getKeyPrefix();
    private static final String QUOTE_ASSIST_TASK_RECORD_TYPE_ID = UTILS_RecordTypeCache.getRecordTypeId('Task', 'Quote_Assist_Task');
    private static final String REMARKET_REQUEST_TASK_RECORD_TYPE_ID = UTILS_RecordTypeCache.getRecordTypeId('Task', 'Remarket_Request_Task');
    private static final String NON_RENEWAL_FOLLOWUP_TASK_RECORD_TYPE_ID = UTILS_RecordTypeCache.getRecordTypeId('Task', 'Non_Renewal_Followup_Task');
    

    /**
     * @description Close Non-Renewal Followup  Tasks on prior policies when Quote Assist Task or Remarket Request Task is created
     * @param newTasks List of new Task records
     */
    public static void closePriorPolicyTasks(List<SObject> newTasks) {
        Set<Id> triggerTaskPolicyIds = collectPolicyIdsFromTriggerTasks(newTasks);
        
        if (!triggerTaskPolicyIds.isEmpty()) {
            closeTasksForPolicies(triggerTaskPolicyIds);
        }
    }

    /**
     * @description Collect policy IDs from Quote Assist Tasks or Remarket Request Tasks
     * @param newTasks List of new Task records
     * @return Set<Id> Set of policy IDs
     */
    private static Set<Id> collectPolicyIdsFromTriggerTasks(List<SObject> newTasks) {
        Set<Id> triggerTaskPolicyIds = new Set<Id>();
        
        for (SObject task : newTasks) {
            Task newTask = (Task) task;
            if (isTriggerTask(newTask)) {
                triggerTaskPolicyIds.add(newTask.WhatId);
            }
        }
        
        return triggerTaskPolicyIds;
    }

    /**
     * @description Check if task is a Quote Assist Task or Remarket Request Task
     * @param task Task record
     * @return Boolean True if it's a Quote Assist Task or Remarket Request Task
     */
    private static Boolean isTriggerTask(Task task) {
        return (task.RecordTypeId == QUOTE_ASSIST_TASK_RECORD_TYPE_ID || 
                task.RecordTypeId == REMARKET_REQUEST_TASK_RECORD_TYPE_ID) && 
               task.WhatId != null && 
               String.valueOf(task.WhatId).startsWith(POLICY_PREFIX);
    }

    /**
     * @description Close Non-Renewal Followup Tasks and Remarket Request Tasks for given policy IDs
     * @param policyIds Set of policy IDs
     */
    private static void closeTasksForPolicies(Set<Id> policyIds) {
        if (!hasRequiredPermissions()) {
            return;
        }
        
        try {
            Set<Id> priorPolicyIds = getPriorPolicyIds(policyIds);
            
            if (!priorPolicyIds.isEmpty()) {
                closeTasksOnPriorPolicies(priorPolicyIds);
            }
        } catch (Exception e) {
            Logger.info('Error closing tasks on prior policies: ' + e.getMessage());
            Logger.saveLog();
        }
    }

    /**
     * @description Check if user has required permissions
     * @return Boolean True if user has required permissions
     */
    private static Boolean hasRequiredPermissions() {
        return Schema.sObjectType.Task.isAccessible() && 
               Schema.sObjectType.Task.isUpdateable() &&
               Schema.sObjectType.VRNA__Policy__c.isAccessible();
    }

    /**
     * @description Get prior policy IDs from Quote Assist Task policies
     * @param policyIds Set of policy IDs
     * @return Set<Id> Set of prior policy IDs
     */
    private static Set<Id> getPriorPolicyIds(Set<Id> policyIds) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return new Set<Id>();
        }
        
        Set<Id> policyIdsToQuery = new Set<Id>();
        for (Id policyId : policyIds) {
            policyIdsToQuery.add(policyId);
        }
        
        List<VRNA__Policy__c> policies = [
            SELECT Id, VRNA__Prior_Expired_Policy__c 
            FROM VRNA__Policy__c 
            WHERE Id IN :policyIdsToQuery 
            AND VRNA__Prior_Expired_Policy__c != null
        ];
        
        Set<Id> priorPolicyIds = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            priorPolicyIds.add(policy.VRNA__Prior_Expired_Policy__c);
        }
        
        return priorPolicyIds;
    }

    /**
     * @description Close Non-Renewal Followup Tasks and Remarket Request Tasks on prior policies
     * @param priorPolicyIds Set of prior policy IDs
     */
    private static void closeTasksOnPriorPolicies(Set<Id> priorPolicyIds) {
        if (!Schema.sObjectType.Task.isAccessible()) {
            return;
        }
        
        List<Task> tasksToClose = [
            SELECT Id, Status
            FROM Task 
            WHERE WhatId IN :priorPolicyIds 
            AND RecordTypeId IN (:NON_RENEWAL_FOLLOWUP_TASK_RECORD_TYPE_ID, :REMARKET_REQUEST_TASK_RECORD_TYPE_ID)
            AND Status != 'Completed'
        ];
        
        if (!tasksToClose.isEmpty()) {
            if (!Schema.sObjectType.Task.isUpdateable()) {
                return;
            }
            
            for (Task task : tasksToClose) {
                task.Status = 'Completed';
            }
            update tasksToClose;
        }
    }
} 