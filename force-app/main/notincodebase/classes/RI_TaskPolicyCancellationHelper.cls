/**
 * @description Helper class for Task Policy cancellation operations
 * @author      : Binod Mishra
 * @group       : Task Management
 * @last modified on : 05-28-2025
 **/
public with sharing class RI_TaskPolicyCancellationHelper {
    
    /**
     * @description Collects policy IDs for cancellation status updates
     * @param newTasks List of new tasks
     * @param oldTasks Map of old tasks
     * @return Set of policy IDs that need cancellation status updates
     */
    public static Set<Id> collectPolicyIdsForCancellationUpdates(List<Task> newTasks, Map<Id, Task> oldTasks) {
        Set<Id> policyIds = new Set<Id>();
        
        for (Task task : newTasks) {
            Task oldTask = oldTasks.get(task.Id);
            if (RI_TaskPolicyValidator.isCancellationTaskWithStatusChange(task, oldTask) && 
                !RI_TaskRecursionHandler.isPolicyProcessedInContext(task.WhatId, 'CANCELLATION')) {
                policyIds.add(task.WhatId);
            }
        }
        
        return policyIds;
    }
    
    /**
     * @description Bulk update policies cancellation status
     * @param policyIds Set of policy IDs to update
     */
    public static void updatePoliciesCancellationStatus(Set<Id> policyIds) {
        if (policyIds.isEmpty() || !Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return;
        }
        
        try {
            List<VRNA__Policy__c> policiesToUpdate = [
                SELECT Id, Cancellation_Task_Status__c
                FROM VRNA__Policy__c
                WHERE Id IN :policyIds
            ];

            for (VRNA__Policy__c policy : policiesToUpdate) {
                policy.Cancellation_Task_Status__c = 'In Progress';
            }

            if (!policiesToUpdate.isEmpty() && Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                update policiesToUpdate;
                
                // Mark policies as processed in cancellation context to prevent recursion
                for (Id policyId : policyIds) {
                    RI_TaskRecursionHandler.markPolicyProcessedInContext(policyId, 'CANCELLATION');
                }
            }
        } catch (Exception e) {
            Logger.info('Error updating policies Cancellation_Task_Status__c: ' + e.getMessage());
            Logger.saveLog();
        }
    }
}