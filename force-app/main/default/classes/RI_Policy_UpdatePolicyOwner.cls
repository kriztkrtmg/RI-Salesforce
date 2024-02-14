public class RI_Policy_UpdatePolicyOwner implements Database.Batchable<sObject> {
	List<Id> policyIds = new List<Id>();
	public RI_Policy_UpdatePolicyOwner(List<Id> policyIds) {
		this.policyIds = policyIds;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query =
			'SELECT Id, OwnerId, VRNA__Primary_Producer__c FROM VRNA__Policy__c ' +
			'WHERE Id IN :policyIds ' +
			'AND VRNA__Primary_Producer__c != null';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
		for (VRNA__Policy__c policy : policies) {
			policy.OwnerId = policy.VRNA__Primary_Producer__c;
			policiesToUpdate.add(policy);
		}
		if (!policiesToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
			Logger.info('RI_Policy_UpdatePolicyOwner Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_Policy_UpdatePolicyOwner Batch Completed');
		Logger.saveLog();
	}
}
