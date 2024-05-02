public without sharing class RI_Policy_StatusUpdateBatch implements Database.Batchable<SObject>, Database.Stateful {
 	public Database.QueryLocator start(Database.BatchableContext batchableContext){
        String query = 'SELECT Id, VRNA__Effective_Date__c, VRNA__Cancellation_Date__c, VRNA__Status__c FROM VRNA__Policy__c WHERE VRNA__Status__c != \'Flat Cancelled\' AND VRNA__Cancellation_Date__c != null';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        for(VRNA__Policy__c policy: policies) {
            if(policy.VRNA__Effective_Date__c >= policy.VRNA__Cancellation_Date__c) {
                policy.VRNA__Status__c = 'Flat Cancelled';
                policiesToUpdate.add(policy);
            }
        }
        update policiesToUpdate;
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_Policy_FlatCancellationStatusBatch Batch completed');
        Logger.saveLog();
    }
}