/**
 * @description Helper class for Task Policy validation and identification
 * @author      : Binod Mishra
 * @group       : Task Management
 * @last modified on : 05-28-2025
 **/
public with sharing class RI_TaskPolicyValidator {
    
    private static final String POLICY_PREFIX = Schema.SObjectType.VRNA__Policy__c.getKeyPrefix();
    private static final String FOLLOW_UP_TASK_RECORD_TYPE_ID = RI_Utils.getRecordTypeIdByDevName('Task', 'Follow_Up');
    
    /**
     * @description Determines if a task is a cancellation task with status change
     * @param task Current task
     * @param oldTask Previous task state
     * @return True if it's a cancellation task with status change
     */
    public static Boolean isCancellationTaskWithStatusChange(Task task, Task oldTask) {
        return task.Type == 'Save Cancellation' && 
               oldTask.Status == 'Not Started' && 
               task.Status != 'Not Started';
    }
    
    /**
     * @description Determines if a task is a follow-up task
     * @param task Task to check
     * @return True if it's a follow-up task
     */
    public static Boolean isFollowUpTask(Task task) {
        return task.RecordTypeId == FOLLOW_UP_TASK_RECORD_TYPE_ID && 
               task.WhatId != null && 
               String.valueOf(task.WhatId).startsWith(POLICY_PREFIX);
    }
    
    /**
     * @description Determines if a follow-up task should be processed
     * @param newTask Current task
     * @param oldTasks Map of old tasks (can be null for insert)
     * @return True if the task should be processed
     */
    public static Boolean shouldProcessFollowUpTask(Task newTask, Map<Id, Task> oldTasks) {
        if (oldTasks == null) {
            return true; // Insert case
        }
        
        Task oldTask = oldTasks.get(newTask.Id);
        if (oldTask == null) {
            return true; // New task not in old map
        }
        
        return newTask.ActivityDate != oldTask.ActivityDate;
    }
    
    /**
     * @description Gets the follow-up task record type ID
     * @return Follow-up task record type ID
     */
    public static String getFollowUpTaskRecordTypeId() {
        return FOLLOW_UP_TASK_RECORD_TYPE_ID;
    }
    
    /**
     * @description Gets the policy prefix
     * @return Policy prefix
     */
    public static String getPolicyPrefix() {
        return POLICY_PREFIX;
    }
}