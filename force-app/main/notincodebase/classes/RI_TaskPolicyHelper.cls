/**
 * @description Helper class for Task Policy operations and updates - Main orchestrator
 * @author      : Binod Mishra
 * @group       : Task Management
 * @last modified on : 05-28-2025
 **/
public with sharing class RI_TaskPolicyHelper {
    
    /**
     * @description Collects policy IDs for cancellation status updates
     * @param newTasks List of new tasks
     * @param oldTasks Map of old tasks
     * @return Set of policy IDs that need cancellation status updates
     */
    public static Set<Id> collectPolicyIdsForCancellationUpdates(List<Task> newTasks, Map<Id, Task> oldTasks) {
        return RI_TaskPolicyCancellationHelper.collectPolicyIdsForCancellationUpdates(newTasks, oldTasks);
    }
    
    /**
     * @description Collects policy IDs for follow-up task updates
     * @param newTasks List of new tasks
     * @param oldTasks Map of old tasks (can be null for insert)
     * @return Set of policy IDs that need follow-up task updates
     */
    public static Set<Id> collectPolicyIdsForFollowUpUpdates(List<Task> newTasks, Map<Id, Task> oldTasks) {
        return RI_TaskPolicyFollowUpHelper.collectPolicyIdsForFollowUpUpdates(newTasks, oldTasks);
    }
    
}