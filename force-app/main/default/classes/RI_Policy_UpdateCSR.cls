public class RI_Policy_UpdateCSR implements Database.Batchable<sObject> {
	private Map<Id, Id> policyCSRMap;
	public RI_Policy_UpdateCSR(Map<Id, Id> policyCSRMap) {
		this.policyCSRMap = policyCSRMap;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		Set<Id> policyIds = policyCSRMap.keySet();
		String query = 'SELECT Id, Customer_Service_Representative__c FROM VRNA__Policy__c WHERE Id IN :policyIds';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : policies) {
			policy.Customer_Service_Representative__c = policyCSRMap.get(policy.Id);
			policiesToUpdate.add(policy);
		}
		if (!policiesToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
			Logger.info('RI_Policy_UpdateCSR Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_Policy_UpdateCSR Batch Completed');
		Logger.saveLog();
	}
}
