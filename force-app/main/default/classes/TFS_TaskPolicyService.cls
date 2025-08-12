/**
 * @description       : Service class for Task policy-related operations.
 * @author            : Kishan
 * @group             : Task Trigger Services
 * @last modified on  : 08-05-2025
 * @last modified by  : Kishan
 **/

public without sharing class TFS_TaskPolicyService {
    private static final String POLICY_PREFIX = Schema.SObjectType.VRNA__Policy__c.getKeyPrefix();
    private static final String FOLLOW_UP_TASK_RECORD_TYPE_ID = RI_Utils.getRecordTypeIdByDevName('Task', 'Follow_Up');

    /**
     * @description Update cancellation task status on policy records
     * @param newTasks List of new Task records
     * @param oldTasksMap Map of old Task records by Id (null for insert scenarios)
     */
    public static void updateCancellationTaskStatus(List<SObject> newTasks, Map<Id, SObject> oldTasksMap) {
        Map<Id, String> policyStatusUpdates = new Map<Id, String>();

        for (SObject task : newTasks) {
            Task newTask = (Task) task;
            Task oldTask = oldTasksMap != null ? (Task) oldTasksMap.get(newTask.Id) : null;

            if (isCancellationTaskEligible(newTask, oldTask)) {
                String newCancellationStatus = determineCancellationStatus(newTask.Status);
                policyStatusUpdates.put(newTask.WhatId, newCancellationStatus);
            }
        }

        if (!policyStatusUpdates.isEmpty()) {
            updatePoliciesWithCancellationStatus(policyStatusUpdates);
        }
    }

    /**
     * @description Update follow-up task due date on policy records
     * @param newTasks List of new Task records
     * @param oldTasksMap Map of old Task records by Id
     */
    public static void updateFollowUpTaskDueDate(List<SObject> newTasks, Map<Id, SObject> oldTasksMap) {
        Map<Id, Task> policyTaskMap = new Map<Id, Task>();

        for (SObject task : newTasks) {
            Task newTask = (Task) task;
            if (isFollowUpTaskChanged(newTask, oldTasksMap)) {
                policyTaskMap.put(newTask.WhatId, newTask);
            }
        }

        if (!policyTaskMap.isEmpty()) {
            updatePoliciesWithFollowUpInfo(policyTaskMap, oldTasksMap);
        }
    }

    /**
     * @description Check if cancellation task is eligible for policy status update
     * @param newTask New Task record
     * @param oldTask Old Task record (null for insert scenarios)
     * @return Boolean True if cancellation task is eligible
     */
    private static Boolean isCancellationTaskEligible(Task newTask, Task oldTask) {
        Boolean isCancellationType = newTask.Type == 'Save Cancellation';
        Boolean hasPolicy = newTask.WhatId != null && String.valueOf(newTask.WhatId).startsWith(POLICY_PREFIX);
        Boolean hasStatus = String.isNotEmpty(newTask.Status);

        // For insert scenarios (oldTask is null), check if it's a cancellation task with status
        if (oldTask == null) {
            return isCancellationType && hasPolicy && hasStatus;
        }

        // For update scenarios, check if status has changed
        Boolean statusChanged = oldTask.Status != newTask.Status;
        return isCancellationType && hasPolicy && hasStatus && statusChanged;
    }

    /**
     * @description Determine cancellation status based on task status
     * @param taskStatus Task status
     * @return String Cancellation status
     */
    private static String determineCancellationStatus(String taskStatus) {
        if (taskStatus == 'Not Started') {
            return 'Not Started';
        } else if (
            taskStatus == 'In Progress' ||
            taskStatus == 'Waiting on someone else' ||
            taskStatus == 'Completed'
        ) {
            return 'In Progress';
        } else {
            return null; // Empty for any other status
        }
    }

    /**
     * @description Update policy records with cancellation status
     * @param policyStatusUpdates Map of policy ID to cancellation status
     */
    private static void updatePoliciesWithCancellationStatus(Map<Id, String> policyStatusUpdates) {
        // Check CRUD permissions for VRNA__Policy__c
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible() || !Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        }

        List<VRNA__Policy__c> policies = [
            SELECT Id, Cancellation_Task_Status__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyStatusUpdates.keySet()
        ];

        for (VRNA__Policy__c policy : policies) {
            policy.Cancellation_Task_Status__c = policyStatusUpdates.get(policy.Id);
        }

        try {
            update policies;
        } catch (Exception e) {
            Logger.info('Error updating policies Cancellation_Task_Status__c: ' + e.getMessage());
            Logger.saveLog();
        }
    }

    /**
     * @description Check if follow-up task has changed
     * @param newTask New Task record
     * @param oldTasksMap Map of old Task records by Id
     * @return Boolean True if follow-up task changed
     */
    private static Boolean isFollowUpTaskChanged(Task newTask, Map<Id, SObject> oldTasksMap) {
        Boolean isFollowUp = newTask.RecordTypeId == FOLLOW_UP_TASK_RECORD_TYPE_ID;
        Boolean hasPolicy = newTask.WhatId != null && String.valueOf(newTask.WhatId).startsWith(POLICY_PREFIX);
        Boolean dateChanged =
            oldTasksMap == null ||
            newTask.ActivityDate != ((Task) oldTasksMap.get(newTask.Id)).ActivityDate;

        return isFollowUp && hasPolicy && dateChanged;
    }

    /**
     * @description Update policy records with follow-up task information
     * @param policyTaskMap Map of policy ID to task
     * @param oldTasksMap Map of old Task records by Id
     */
    private static void updatePoliciesWithFollowUpInfo(Map<Id, Task> policyTaskMap, Map<Id, SObject> oldTasksMap) {
        // Check CRUD permissions for VRNA__Policy__c
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible() || !Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        }

        List<VRNA__Policy__c> policies = [
            SELECT Id, Follow_Up_Task_Due_Date__c, Follow_Up_Task_Id__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyTaskMap.keySet()
        ];

        List<VRNA__Policy__c> toUpdate = new List<VRNA__Policy__c>();
        for (VRNA__Policy__c policy : policies) {
            Task task = policyTaskMap.get(policy.Id);
            policy.Follow_Up_Task_Due_Date__c = task.ActivityDate;

            if (oldTasksMap == null || policy.Follow_Up_Task_Id__c != task.Id) {
                policy.Follow_Up_Task_Id__c = task.Id;
            }
            toUpdate.add(policy);
        }

        try {
            if (!toUpdate.isEmpty()) {
                update toUpdate;
            }
        } catch (Exception e) {
            Logger.info('Error updating policies Follow_Up_Task_Due_Date__c: ' + e.getMessage());
            Logger.saveLog();
        }
    }
}
