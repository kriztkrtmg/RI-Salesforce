/**
 * @description       : Apex class to create a task from a file upload or comments adding in the proposal modal
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-26-2025
**/
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
public with sharing class RI_CreateTaskFromFilesController {
    @AuraEnabled
    public static String createTaskFromFiles(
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
 
        // Query the policy to get the Account ID
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE Id = :policyId LIMIT 1];
        
        // Query the most recent contact from the account
        Contact recentContact = [
            SELECT Id, Name 
            FROM Contact 
            WHERE AccountId = :policy.VRNA__Account__c 
            ORDER BY LastModifiedDate DESC , Id DESC
            LIMIT 1
        ];
        
        Id contactId = recentContact.Id;

        Task policyTask = new Task(
            WhatId = policyId,
            OwnerId = UserInfo.getUserId(),
            WhoId = contactId,
            Subject = subject,
            Status = status,
            Type = type,
            Priority = priority,
            ActivityDate = Date.valueOf(activityDate),
            Description = description
        );
        insert policyTask;
        return policyTask.Id;
    }
}