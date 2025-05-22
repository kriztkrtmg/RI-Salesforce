/**
 * @description       : Service class for creating follow-up tasks in the policy pipeline
 * @author            : Sankalpa KC
 * @group             : Policy Pipeline
 * @last modified on  : 05-21-2025
 * @last modified by  : Sankalpa KC
**/

@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ApexSOQLInjection')
public with sharing class RI_PolicyPipelineFollowUpService {
    private static final String OWNER_ID = UserInfo.getUserId();
    private static final String TASK_TYPE = 'Prospect Follow-up';
    private static final String FOLLOW_UP_RECORD_TYPE_ID = RI_Utils.getRecordTypeIdByDevName('Task', 'Follow_Up');
    
    /**
     * @description Creates follow-up tasks for the given policies and updates the policies with task IDs
     * @param requestDto The DTO containing task details and policy IDs
     */
    public static void createFollowUpTasks(RI_FollowUpTaskDto requestDto) {
        try {
            List<Task> tasks = new List<Task>();
            
            // Create tasks for each policy
            for (String policyId : requestDto.policyIds) {
                Task task = new Task();
                task.RecordTypeId = FOLLOW_UP_RECORD_TYPE_ID;
                task.Type = TASK_TYPE;
                task.WhatId = Id.valueOf(policyId);
                task.OwnerId = Id.valueOf(OWNER_ID);
                task.ActivityDate = Date.valueOf(requestDto.followUpDate);
                task.Priority = requestDto.priority;
                task.Description = requestDto.description;
                task.Subject = requestDto.subject;
                tasks.add(task);
            }
            insert tasks;
            System.debug('Tasks inserted: ' + tasks);
            updatePoliciesWithTasks(tasks);
            
        } catch(Exception e) {
            throw new AuraHandledException('Error creating follow-up tasks: ' + e.getMessage());
        }
    }

    /**
     * @description Updates policies with task IDs and due dates from the tasks
     * @param tasks The tasks with WhatId pointing to policies
     */
    private static void updatePoliciesWithTasks(List<Task> tasks) {
        try {
            // Create a map of policy ID to task
            Map<Id, Task> policyIdToTaskMap = new Map<Id, Task>();
            for (Task task : tasks) {
                policyIdToTaskMap.put(task.WhatId, task);
            }
            
            // Query policies
            List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c WHERE Id IN :policyIdToTaskMap.keySet()];
            
            // Update policies in a separate loop
            List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
            for (VRNA__Policy__c policy : policies) {
                Task task = policyIdToTaskMap.get(policy.Id);
                policy.Follow_Up_Task_Id__c = task.Id;
                policy.Follow_Up_Task_Due_Date__c = task.ActivityDate;
                policiesToUpdate.add(policy);
            }
            System.debug('Policies to update: ' + policiesToUpdate);
            // Update policies
            if (!policiesToUpdate.isEmpty()) {
                update policiesToUpdate;
            }
            System.debug('Policies updated: ' + policiesToUpdate);
        } catch(Exception e) {
            throw new AuraHandledException('Error updating policies with tasks: ' + e.getMessage());
        }
    }
}
