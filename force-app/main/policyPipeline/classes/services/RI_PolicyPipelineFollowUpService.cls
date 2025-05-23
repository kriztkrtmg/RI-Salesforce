/**
 * @description       : Service class for creating follow-up tasks in the policy pipeline
 * @author            : Sankalpa KC
 * @group             : Policy Pipeline
 * @last modified on  : 05-23-2025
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
        } catch(Exception e) {
            throw new AuraHandledException('Error creating follow-up tasks: ' + e.getMessage());
        }
    }
}
