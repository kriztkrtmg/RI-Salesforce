public class RI_PolicyUpdateSupersededFieldBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
	private  Map<Id, Id> supersededPoliciesMap;
    public RI_PolicyUpdateSupersededFieldBatch(Map<Id, Id> supersededPoliciesMap){
        this.supersededPoliciesMap = supersededPoliciesMap;
    }
    public Database.QueryLocator start(Database.BatchableContext batchableContext){
        
        Set<Id> policyIds = supersededPoliciesMap.keySet();

		String query = 'SELECT Id, VRNA__Superseded_By__c FROM VRNA__Policy__c WHERE Id IN :policyIds';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies){
        
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        
        for (VRNA__Policy__c policy : policies){
            policy.VRNA__Superseded_By__c = supersededPoliciesMap.get(policy.Id);
            policiesToUpdate.add(policy);
        }
        
        if(!policiesToUpdate.isEmpty()){
            
            List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
            
            Logger.info('RI_PolicyUpdateSupersededFieldBatch Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
        }
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_PolicyUpdateSupersededFieldBatch Batch completed');
        Logger.saveLog();
    }
}