public class RI_Policy_UpdateCancellationDate implements Database.Batchable<sObject> {
	List<Id> policyIds = new List<Id>();
	public RI_Policy_UpdateCancellationDate(List<Id> policyIds) {
		this.policyIds = policyIds;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query =
			'SELECT Id, VRNA__Cancellation_Date__c, VRNA__Expiration_Date__c FROM VRNA__Policy__c ' +
			'WHERE Id IN :policyIds ' +
			'AND RecordType.DeveloperName IN (\'Written_P_and_C\', \'Written_PL\', \'Written_CL_PL_LOB\', \'Written_PL_LOB\', \'Written_Benefits\') ' +
			'AND VRNA__Status__c = \'Cancelled\'';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : policies) {
			policy.VRNA__Cancellation_Date__c = policy.VRNA__Expiration_Date__c;
			policiesToUpdate.add(policy);
		}
		if (!policiesToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
			Logger.info('RI_Policy_UpdateCancellationDate Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_Policy_UpdateCancellationDate Batch Completed');
		Logger.saveLog();
	}
}
