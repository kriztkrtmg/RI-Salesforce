public class RI_PolicyUpdateSupersededBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
	private List<Id> policyIds;
    public RI_PolicyUpdateSupersededBatch(List<Id> policyIds){
        this.policyIds = policyIds;
    }
    public Database.QueryLocator start(Database.BatchableContext batchableContext){
		String query = 'SELECT Id, VRNA__Superseded_By__c, VRNA__Prior_Expired_Policy__c FROM VRNA__Policy__c WHERE Id IN :policyIds AND VRNA__Prior_Expired_Policy__c != null';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies){
        
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        Set<Id> priorPolicyIds = new Set<Id>();
        Map<Id, Id> supersededPoliciesMap = new Map<Id, Id>();
        
        for (VRNA__Policy__c policy : policies){
            priorPolicyIds.add(policy.VRNA__Prior_Expired_Policy__c);
            supersededPoliciesMap.put(policy.VRNA__Prior_Expired_Policy__c, policy.Id);
        }
        
        if(!priorPolicyIds.isEmpty()){
            
            Map<Id, VRNA__Policy__c> priorPolicies = new Map<Id, VRNA__Policy__c>([SELECT Id, VRNA__Superseded_By__c FROM VRNA__Policy__c WHERE Id IN :priorPolicyIds AND VRNA__Superseded_By__c = null]);
            
            for (VRNA__Policy__c policy : priorPolicies.Values()){
                policy.VRNA__Superseded_By__c = supersededPoliciesMap.get(policy.Id);
                policiesToUpdate.add(policy);
            }
            if(!policiesToUpdate.isEmpty()){
            
            List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);

            Logger.info('RI_PolicyUpdateSupersededBatch Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
            }
        }
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_PolicyUpdateSupersededBatch Batch completed');
        Logger.saveLog();
    }
}