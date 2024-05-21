public class RI_Policy_UpdateStatusScheduler implements Database.Batchable<sObject>, Schedulable {
	private String statusBefore;
	private String statusAfter;

	public RI_Policy_UpdateStatusScheduler(String statusBefore, String statusAfter) {
		this.statusBefore = statusBefore;
		this.statusAfter = statusAfter;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query = 'SELECT Id, VRNA__Status__c FROM VRNA__Policy__c ' + 'WHERE VRNA__Status__c = :statusBefore';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
		List<String> statusList = new List<String>();

		List<AggregateResult> aggregatedResults = [
			SELECT VRNA__Status__c, COUNT(Id)
			FROM VRNA__Policy__c
			GROUP BY VRNA__Status__c
		];

		for (AggregateResult aggResult : aggregatedResults) {
			statusList.add((String)aggResult.get('VRNA__Status__c'));
		}

		if (!policies.isEmpty() && statusList.contains(statusAfter)) {
			for (VRNA__Policy__c policy : policies) {
				policy.VRNA__Status__c = statusAfter;
				policiesToUpdate.add(policy);
			}
			if (!policiesToUpdate.isEmpty()) {
				List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
				Logger.info(JSON.serialize(updateResults));
				Logger.info('RI_Policy_UpdateStatusScheduler Batch');
				Logger.saveLog();
			}
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_Policy_UpdateStatusScheduler Batch Completed');
		Logger.saveLog();
	}

	public void execute(SchedulableContext schedulableContext) {
		Database.executeBatch(this);
	}
}
