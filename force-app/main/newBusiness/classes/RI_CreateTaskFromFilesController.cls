/**
 * @description       : Apex class to create a task from a file upload or comments adding in the proposal modal
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-21-2025
 * @last modified by  : Sumee
**/
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
public with sharing class RI_CreateTaskFromFilesController {
    @AuraEnabled
    public static void createTaskFromFiles(
        Id policyId, 
        String activityDate, 
        String description,
        String subject,
        String status,
        String type,
        String priority
    ) {
        if (policyId == null) {
            throw new AuraHandledException('Policy ID is required.');
        }
 
        Task policyTask = new Task(
            WhatId = policyId,
            OwnerId = UserInfo.getUserId(),
            Subject = subject,
            Status = status,
            Type = type,
            Priority = priority,
            ActivityDate = Date.valueOf(activityDate),
            Description = description
        );
        insert policyTask;
    }
}