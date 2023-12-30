public class RI_PolicyUpdateCCVBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
    private List<Id> policyIds;
    public RI_PolicyUpdateCCVBatch(List<Id> policyIds){
        this.policyIds = policyIds;
    }
    public Database.QueryLocator start(Database.BatchableContext batchableContext){
		String query = 'SELECT Id, CCV_Policy__c FROM VRNA__Policy__c WHERE Id IN :policyIds AND (CCV_Policy__c = false OR CCV_Policy__c = null)';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies){
        
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

        
        for (VRNA__Policy__c policy : policies){
            policy.CCV_Policy__c = true;
            policiesToUpdate.add(policy);
        }
        
        if(!policiesToUpdate.isEmpty()){
            
            List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);

            Logger.info('RI_PolicyUpdateCCV Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
        }
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_PolicyUpdateCCV Batch completed');
        Logger.saveLog();
    }
}