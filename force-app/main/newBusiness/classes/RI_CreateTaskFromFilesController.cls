/**
 * @description       : Apex class to create a task from a file upload or comments adding in the proposal modal
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-20-2025
 * @last modified by  : Sumee
**/
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_CreateTaskFromFilesController {
    @AuraEnabled
    public static void createTaskFromFiles(Id policyId, String activityDate, String description) {
        if (policyId == null) {
            throw new AuraHandledException('Policy ID is required.');
        }
 
        Task policyTask = new Task(
            WhatId = policyId,
            OwnerId = UserInfo.getUserId(),
            Subject = 'Quote Proposal',
            Status = 'Completed',
            Type = 'Proposal',
            Priority = 'Normal',
            ActivityDate = Date.valueOf(activityDate),
            Description = description
        );
        insert policyTask;
    }
}