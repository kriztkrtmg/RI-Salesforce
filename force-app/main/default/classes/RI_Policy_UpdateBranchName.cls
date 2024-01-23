public class RI_Policy_UpdateBranchName implements Database.Batchable<sObject> {
	private Map<Id, String> policyBranchMap;
	public RI_Policy_UpdateBranchName(Map<Id, String> policyBranchMap) {
		this.policyBranchMap = policyBranchMap;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		Set<Id> policyIds = policyBranchMap.keySet();
		String query = 'SELECT Id, VRNA__Agency__c, VRNA__Branch__c FROM VRNA__Policy__c WHERE Id IN :policyIds';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
		
		for (VRNA__Policy__c policy : policies) {
			policy.VRNA__Agency__c = 'Renegade Insurance';
            policy.VRNA__Branch__c = policyBranchMap.get(policy.Id);
			policiesToUpdate.add(policy);
		}
		if (!policiesToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
			Logger.info('RI_Policy_UpdateBranchName Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_Certificates_DescOfOperation Batch Completed');
		Logger.saveLog();
	}
}