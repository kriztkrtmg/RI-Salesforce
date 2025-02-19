public with sharing class RI_CallLogController {
    
    @AuraEnabled(cacheable=true)
    public static List<Call_Log__c> getCallLogsByAccountId(Id accountId) {
        Set<Id> callLogs = new Set<Id>();
        for(Call_Log_Junction__c clj : [
            SELECT Id, Account__c, Call_Log__c
            FROM Call_Log_Junction__c
            WHERE Account__c = :accountId AND Call_Log__c != NULL
        ]) {
            callLogs.add(clj.Call_Log__c);
        }
        
        if(callLogs.isEmpty()){
            return new List<Call_Log__c>();
        }
        
        return [
            SELECT Id, Name, Channel_Name__c, Duration__c, Direction__c, Media_Type__c, CSAT_Score__c, Interaction_Creation_Time__c
            FROM Call_Log__c
            WHERE Id IN :callLogs
        ];
    }
}