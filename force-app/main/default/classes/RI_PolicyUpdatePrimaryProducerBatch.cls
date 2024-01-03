public class RI_PolicyUpdatePrimaryProducerBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
	private Map<Id, Id> policyIdsVsPrimaryProducers;
    public RI_PolicyUpdatePrimaryProducerBatch(Map<Id, Id> policyIdsVsPrimaryProducers){
        this.policyIdsVsPrimaryProducers = policyIdsVsPrimaryProducers;
    }
    public Database.QueryLocator start(Database.BatchableContext batchableContext){
        List<Id> policyIds = new List<Id>(policyIdsVsPrimaryProducers.keySet());

        String query = 'SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c WHERE Id IN :policyIds';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies){
        System.debug('policies: '+ policies);
        
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        
        for (VRNA__Policy__c policy : policies){
            policy.VRNA__Primary_Producer__c = policyIdsVsPrimaryProducers.get(policy.Id);
            policiesToUpdate.add(policy);
        }
        
        if(!policiesToUpdate.isEmpty()){
            
            List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);

            Logger.info('RI_PolicyUpdatePrimaryProducerBatch Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
        }
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_PolicyUpdatePrimaryProducerBatch Batch completed');
        Logger.saveLog();
    }
}