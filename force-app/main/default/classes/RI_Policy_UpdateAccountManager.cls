public class RI_Policy_UpdateAccountManager implements Database.Batchable<sObject> {
	private Map<Id, Id> policyAMMap;
	public RI_Policy_UpdateAccountManager(Map<Id, Id> policyAMMap) {
		this.policyAMMap = policyAMMap;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		Set<Id> policyIds = policyAMMap.keySet();
		String query = 'SELECT Id, VRNA__Account_Manager__c FROM VRNA__Policy__c WHERE Id IN :policyIds';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : policies) {
			policy.VRNA__Account_Manager__c = policyAMMap.get(policy.Id);
			policiesToUpdate.add(policy);
		}
		if (!policiesToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
			Logger.info('RI_Policy_UpdateAccountManager Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_Policy_UpdateAccountManager Batch Completed');
		Logger.saveLog();
	}
}
