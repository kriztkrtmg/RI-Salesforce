/**
 * @description Helper class for Task Policy follow-up operations
 * @author      : Binod Mishra
 * @group       : Task Management
 * @last modified on : 05-28-2025
 **/
public with sharing class RI_TaskPolicyFollowUpHelper {
    
    /**
     * @description Collects policy IDs for follow-up task updates
     * @param newTasks List of new tasks
     * @param oldTasks Map of old tasks (can be null for insert)
     * @return Set of policy IDs that need follow-up task updates
     */
    public static Set<Id> collectPolicyIdsForFollowUpUpdates(List<Task> newTasks, Map<Id, Task> oldTasks) {
        Set<Id> policyIds = new Set<Id>();
        
        for (Task newTask : newTasks) {
            if (RI_TaskPolicyValidator.isFollowUpTask(newTask) && RI_TaskPolicyValidator.shouldProcessFollowUpTask(newTask, oldTasks)) {
                // Check if this specific activity date has already been processed
                Date activityDate = newTask.ActivityDate;
                if (activityDate == null || !RI_TaskRecursionHandler.isPolicyProcessedWithFollowUpDate(newTask.WhatId, activityDate)) {
                    policyIds.add(newTask.WhatId);
                }
            }
        }
        
        return policyIds;
    }
    
    /**
     * @description Bulk update policies with follow-up task information
     * @param policyIds Set of policy IDs to update
     * @param newTasks List of new tasks
     * @param oldTaskMap Map of old tasks (can be null for insert)
     */
    public static void updatePoliciesWithFollowUpTaskInfo(Set<Id> policyIds, List<Task> newTasks, Map<Id, Task> oldTaskMap) {
        if (policyIds.isEmpty()) {
            return;
        }
        
        try {
            // Create a map of policy ID to task for efficient lookup
            Map<Id, Task> policyIdToTaskMap = buildPolicyToTaskMap(policyIds, newTasks);

            if (!policyIdToTaskMap.isEmpty() && Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                List<VRNA__Policy__c> policies = [
                    SELECT Id, Follow_Up_Task_Due_Date__c, Follow_Up_Task_Id__c
                    FROM VRNA__Policy__c
                    WHERE Id IN :policyIdToTaskMap.keySet()
                ];

                List<VRNA__Policy__c> policiesToUpdate = buildPoliciesToUpdateList(policies, policyIdToTaskMap, oldTaskMap);

                if (!policiesToUpdate.isEmpty() && Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                    update policiesToUpdate;
                    
                    // Mark policies as processed with their specific activity dates to prevent recursion
                    for (VRNA__Policy__c policy : policiesToUpdate) {
                        Task task = policyIdToTaskMap.get(policy.Id);
                        if (task != null && task.ActivityDate != null) {
                            RI_TaskRecursionHandler.markPolicyProcessedWithFollowUpDate(policy.Id, task.ActivityDate);
                        }
                    }
                }
            }
        } catch (Exception e) {
            Logger.info('Error updating policies Follow_Up_Task_Due_Date__c: ' + e.getMessage());
            Logger.saveLog();
        }
    }
    
    /**
     * @description Builds a map of policy ID to task
     * @param policyIds Set of policy IDs
     * @param newTasks List of new tasks
     * @return Map of policy ID to task
     */
    private static Map<Id, Task> buildPolicyToTaskMap(Set<Id> policyIds, List<Task> newTasks) {
        Map<Id, Task> policyIdToTaskMap = new Map<Id, Task>();
        
        for (Task task : newTasks) {
            if (policyIds.contains(task.WhatId) && 
                task.RecordTypeId == RI_TaskPolicyValidator.getFollowUpTaskRecordTypeId()) {
                policyIdToTaskMap.put(task.WhatId, task);
            }
        }
        
        return policyIdToTaskMap;
    }
    
    /**
     * @description Builds the list of policies that need to be updated
     * @param policies List of policies from query
     * @param policyIdToTaskMap Map of policy ID to task
     * @param oldTaskMap Map of old tasks (can be null for insert)
     * @return List of policies to update
     */
    private static List<VRNA__Policy__c> buildPoliciesToUpdateList(List<VRNA__Policy__c> policies, Map<Id, Task> policyIdToTaskMap, Map<Id, Task> oldTaskMap) {
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        
        for (VRNA__Policy__c policy : policies) {
            Task task = policyIdToTaskMap.get(policy.Id);
            policy.Follow_Up_Task_Due_Date__c = task.ActivityDate;

            // Update Task ID if it's an insert or the task ID has changed
            if (oldTaskMap == null || policy.Follow_Up_Task_Id__c != task.Id) {
                policy.Follow_Up_Task_Id__c = task.Id;
            }

            policiesToUpdate.add(policy);
        }
        
        return policiesToUpdate;
    }
}