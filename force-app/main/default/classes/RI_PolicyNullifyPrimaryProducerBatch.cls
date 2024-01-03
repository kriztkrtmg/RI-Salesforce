public class RI_PolicyNullifyPrimaryProducerBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
	private List<Id> policyIds;
    public RI_PolicyNullifyPrimaryProducerBatch(List<Id> policyIds){
        this.policyIds = policyIds;
    }
    public Database.QueryLocator start(Database.BatchableContext batchableContext){

        String query = 'SELECT Id, VRNA__Primary_Producer__c, VRNA__House__c  FROM VRNA__Policy__c WHERE Id IN :policyIds';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies){
        
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        
        for (VRNA__Policy__c policy : policies){
            policy.VRNA__Primary_Producer__c = null;
            policy.VRNA__House__c = true;
            policiesToUpdate.add(policy);
        }
        
        if(!policiesToUpdate.isEmpty()){
            
            List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);

            Logger.info('RI_PolicyNullifyPrimaryProducerBatch Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
        }
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_PolicyNullifyPrimaryProducerBatch Batch completed');
        Logger.saveLog();
    }
}