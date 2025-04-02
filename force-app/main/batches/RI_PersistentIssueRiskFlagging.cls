@SuppressWarnings('PMD.ApexCRUDViolation, PMD.CognitiveComplexity')
public class RI_PersistentIssueRiskFlagging implements Database.Batchable<sObject>, Schedulable {
	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		// Fetch all inbound call logs from the last 30 days
		String query = 'SELECT Id, Customer_Number__c FROM Call_Log__c WHERE Direction__c = \'In Bound\' AND CreatedDate >= LAST_N_DAYS:30';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<Call_Log__c> callLogs) {
		// Map to store count of calls per customer number
		Map<String, Integer> callCountMap = new Map<String, Integer>();

		for (Call_Log__c callLog : callLogs) {
			if (callCountMap.containsKey(callLog.Customer_Number__c)) {
				callCountMap.put(callLog.Customer_Number__c, callCountMap.get(callLog.Customer_Number__c) + 1);
			} else {
				callCountMap.put(callLog.Customer_Number__c, 1);
			}
		}

		// Identify phone numbers that meet the threshold (≥3 calls)
		Set<String> flaggedPhoneNumbers = new Set<String>();
		for (String phone : callCountMap.keySet()) {
			if (callCountMap.get(phone) >= 3) {
				flaggedPhoneNumbers.add(phone);
			}
		}

		if (flaggedPhoneNumbers.isEmpty()) {
			return; // No flagged phone numbers, exit early
		}

		// Fetch related Accounts
		Set<Id> accountIds = new Set<Id>();
		for (Call_Log_Junction__c callLogJunction : [
			SELECT Account__c
			FROM Call_Log_Junction__c
			WHERE Customer_Number__c IN :flaggedPhoneNumbers
		]) {
			accountIds.add(callLogJunction.Account__c);
		}

		// Fetch Policies related to these Accounts
		List<VRNA__Policy__c> policyList = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : [
			SELECT Id, Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c IN :accountIds
		]) {
			Set<String> riskSet = (!String.isBlank(policy.Engagement_Related_Risk__c))
				? new Set<String>(policy.Engagement_Related_Risk__c.split(';'))
				: new Set<String>();

			if (!riskSet.contains('Persistent_Issue')) {
				riskSet.add('Persistent_Issue');
				policy.Engagement_Related_Risk__c = String.join(new List<String>(riskSet), ';');
				policyList.add(policy);
			}
		}

		if (!policyList.isEmpty()) {
			List<Database.SaveResult> results = Database.update(policyList, false);
			logSaveResults(results);
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_PersistentIssueRiskFlagging Batch Completed');
		Logger.saveLog();
	}

	public void execute(SchedulableContext schedulableContext) {
		Database.executeBatch(this);
	}

	// Log save results, handling errors in bulk
	private void logSaveResults(List<Database.SaveResult> results) {
		List<String> errorMessages = new List<String>();
		for (Database.SaveResult result : results) {
			if (!result.isSuccess()) {
				errorMessages.add('Failed to save record. Errors: ' + result.getErrors());
			}
		}
		if (!errorMessages.isEmpty()) {
			Logger.error(String.join(errorMessages, '\n'));
			Logger.saveLog();
		}
	}
}
