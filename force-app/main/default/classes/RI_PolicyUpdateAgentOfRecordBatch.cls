public class RI_PolicyUpdateAgentOfRecordBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
    private List<Id> policyIds;
    public RI_PolicyUpdateAgentOfRecordBatch(List<Id> policyIds){
        this.policyIds = policyIds;
    }
    public Database.QueryLocator start(Database.BatchableContext batchableContext){
		String query = 'SELECT Id, Agent_of_Record__c FROM VRNA__Policy__c WHERE Id IN :policyIds AND Agent_of_Record__c != \'Mid-Term AOR\'';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies){
        
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

        
        for (VRNA__Policy__c policy : policies){
            policy.Agent_of_Record__c = 'Mid-Term AOR';
            policiesToUpdate.add(policy);
        }
        
        if(!policiesToUpdate.isEmpty()){
            
            List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);

            Logger.info('RI_PolicyUpdateAgentOfRecordBatch Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
        }
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_PolicyUpdateAgentOfRecordBatch Batch completed');
        Logger.saveLog();
    }

}