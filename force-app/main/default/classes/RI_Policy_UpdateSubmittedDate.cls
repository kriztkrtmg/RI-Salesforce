public class RI_Policy_UpdateSubmittedDate implements Database.Batchable<sObject> {
	public RI_Policy_UpdateSubmittedDate(String createdDate) {
		try {
			Date createdDate = Date.valueOf(createdDate);
		} catch (Exception e) {
			// Handle the parsing error
			System.debug('Error parsing date: ' + e.getMessage());
		}
		this.createdDate = createdDate;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query =
			'SELECT Id, Approval_Status__c, Submitted_Date__c, VRNA__Effective_Date__c FROM VRNA__Policy__c ' +
			'WHERE Migration_Source__c = \'EPIC\' ' +
			'AND CreatedDate < :createdDate ' +
			'AND Approval_Status__c != \'Approved\' ' +
			'AND Submitted_Date__c = null ' +
			'AND RecordType.DeveloperName IN (\'Written_P_and_C\', \'Written_PL\', \'Written_CL_PL_LOB\', \'Written_PL_LOB\', \'Written_Benefits\', \'Remarket\', \'Pending Cancellation\') ' +
			'AND VRNA__Superseded_By__c = null';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : policies) {
			policy.Approval_Status__c = 'Submitted';
			policy.Submitted_Date__c = policy.VRNA__Effective_Date__c;
			policiesToUpdate.add(policy);
		}

		if (!policiesToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
			Logger.info('RI_Policy_UpdateSubmittedDate Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.saveLog();
	}
}
