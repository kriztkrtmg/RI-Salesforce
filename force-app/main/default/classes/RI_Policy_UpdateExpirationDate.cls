public class RI_Policy_UpdateExpirationDate implements Database.Batchable<sObject> {
	private Map<Id, String> policyExpDateMap;
	public RI_Policy_UpdateExpirationDate(Map<Id, String> policyExpDateMap) {
		this.policyExpDateMap = policyExpDateMap;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		Set<Id> policyIds = policyExpDateMap.keySet();
		String query = 'SELECT Id, VRNA__Expiration_Date__c FROM VRNA__Policy__c ' + 'WHERE Id IN :policyIds ';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : policies) {
			String dateString = policyExpDateMap.get(policy.Id);
			// Attempt to parse the dateString into a Date object
			try {
				Date expirationDate = Date.valueOf(dateString);
				policy.VRNA__Expiration_Date__c = expirationDate;
				policiesToUpdate.add(policy);
			} catch (Exception e) {
				// Handle the parsing error
				System.debug('Error parsing date: ' + e.getMessage());
			}
		}
		if (!policiesToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(policiesToUpdate, false);
			Logger.info('RI_Policy_UpdateExpirationDate Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_Policy_UpdateExpirationDate Batch Completed');
		Logger.saveLog();
	}
}
