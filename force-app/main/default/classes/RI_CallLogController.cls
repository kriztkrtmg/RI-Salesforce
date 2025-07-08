/**
 * @description       : Controller for Call Log related operations
 * @author            : Christopher Thokar
 * @group             : Call Management
 * @last modified on  : 06-20-2025
 * @last modified by  : Arijeet
 **/
public with sharing class RI_CallLogController {
    /**
     * @description : Get call logs by account id
     * @param accountId : Account id
     * @return List<Call_Log__c> : List of call logs
     */
    @AuraEnabled(cacheable=true)
    public static List<Call_Log__c> getCallLogsByAccountId(Id accountId) {
        if (!Schema.sObjectType.Call_Log__c.isAccessible() || !Schema.sObjectType.Call_Log_Junction__c.isAccessible()) {
            throw new AuraHandledException('You do not have access to Call Log records');
        }
        Set<Id> callLogs = new Set<Id>();
        for (Call_Log_Junction__c clj : [
            SELECT Id, Account__c, Call_Log__c
            FROM Call_Log_Junction__c
            WHERE Account__c = :accountId AND Call_Log__c != NULL
        ]) {
            callLogs.add(clj.Call_Log__c);
        }
        if (callLogs.isEmpty()) {
            return new List<Call_Log__c>();
        }
        return [
            SELECT
                Id,
                Name,
                Channel_Name__c,
                Duration__c,
                Direction__c,
                Media_Type__c,
                CSAT_Score__c,
                Interaction_Creation_Time__c
            FROM Call_Log__c
            WHERE Id IN :callLogs
        ];
    }

    /**
     * @description : Get recent call events by related id
     * @param relatedId : Related id
     * @return List<Event> : List of call events
     */
    @AuraEnabled(cacheable=true)
    public static List<Event> getRecentCallLogsById(Id relatedId) {
        if (!Schema.sObjectType.Event.isAccessible()) {
            throw new AuraHandledException('You do not have access to Call Log records');
        }
        return [
            SELECT
                Id,
                AccountId,
                Policy__c,
                CreatedDate,
                Call_Log__c,
                Call_Log__r.Summary__c,
                Call_Log__r.Call_Reason__c,
                Call_Log__r.Agent_Names__c,
                Call_Log__r.Outcome__c,
                Created_Date_Time__c,
                Subject,
                Description
            FROM Event
            WHERE Type = 'Call' AND (Policy__c = :relatedId OR AccountId = :relatedId)
            ORDER BY CreatedDate DESC
            LIMIT 5
        ];
    }
}
