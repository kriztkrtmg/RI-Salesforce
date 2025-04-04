@SuppressWarnings('PMD.ApexCRUDViolation')
public class RI_UnresolvedIssueRiskFlagging implements Database.Batchable<sObject>, Schedulable {
	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		return Database.getQueryLocator('SELECT Id, Resolution__c, Customer_Number__c FROM Call_Log__c');
	}

	public void execute(Database.BatchableContext batchableContext, List<Call_Log__c> callLogs) {
		// Map to store count of total and resolved calls per customer number
		Map<String, Map<String, Integer>> callCounts = countCallLogs(callLogs);

		// Identify phone numbers with ≤ 25% resolution rate
		Set<String> flaggedPhoneNumbers = getFlaggedPhoneNumbers(callCounts);

		if (flaggedPhoneNumbers.isEmpty()) {
			return; // No flagged phone numbers, exit early
		}

		// Get flagged accounts
		Set<Id> flaggedAccounts = getFlaggedAccounts(flaggedPhoneNumbers);

		if (flaggedAccounts.isEmpty()) {
			return; // No accounts, exit early
		}

		// Fetch Policies related to flagged Accounts
		List<VRNA__Policy__c> policyList = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : [
			SELECT Id, Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c IN :flaggedAccounts
		]) {
			Set<String> riskSet = (!String.isBlank(policy.Engagement_Related_Risk__c))
				? new Set<String>(policy.Engagement_Related_Risk__c.split(';'))
				: new Set<String>();

			if (!riskSet.contains('Unresolved_Issue')) {
				riskSet.add('Unresolved_Issue');
				policy.Engagement_Related_Risk__c = String.join(new List<String>(riskSet), ';');
				policyList.add(policy);
			}
		}

		// Update policies if there are changes
		if (!policyList.isEmpty()) {
			List<Database.SaveResult> results = Database.update(policyList, false);
			logSaveResults(results);
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_UnresolvedIssueRiskFlagging Batch Completed');
		Logger.saveLog();
	}

	public void execute(SchedulableContext schedulableContext) {
		Database.executeBatch(this); // Execute batch with defined size
	}

	// Count total and resolved calls per customer number
	private static Map<String, Map<String, Integer>> countCallLogs(List<Call_Log__c> callLogs) {
		Map<String, Map<String, Integer>> callCounts = new Map<String, Map<String, Integer>>();

		for (Call_Log__c call : callLogs) {
			String customerNumber = call.Customer_Number__c;
			if (String.isBlank(customerNumber)) {
				continue; // Skip null or empty customer numbers
			}

			// Initialize map if not present
			if (!callCounts.containsKey(customerNumber)) {
				callCounts.put(customerNumber, new Map<String, Integer>{ 'total' => 0, 'resolved' => 0 });
			}

			// Increment total calls
			callCounts.get(customerNumber).put('total', callCounts.get(customerNumber).get('total') + 1);

			// Increment resolved calls if applicable
			if ('Resolved'.equalsIgnoreCase(call.Resolution__c)) {
				callCounts.get(customerNumber).put('resolved', callCounts.get(customerNumber).get('resolved') + 1);
			}
		}
		return callCounts;
	}

	// Identify phone numbers with ≤ 25% resolution rate
	private static Set<String> getFlaggedPhoneNumbers(Map<String, Map<String, Integer>> callCounts) {
		Set<String> flaggedPhoneNumbers = new Set<String>();

		for (String phoneNumber : callCounts.keySet()) {
			Map<String, Integer> counts = callCounts.get(phoneNumber);
			Integer totalCalls = counts.get('total');
			Integer resolvedCalls = counts.get('resolved');

			// Ensure totalCalls > 0 before calculating percentage
			if (totalCalls > 0) {
				Decimal resolutionPercentage = (Decimal.valueOf(resolvedCalls) / Decimal.valueOf(totalCalls)) * 100;
				if (resolutionPercentage <= 25) {
					flaggedPhoneNumbers.add(phoneNumber);
				}
			}
		}
		return flaggedPhoneNumbers;
	}

	// Retrieve accounts associated with flagged phone numbers
	private static Set<Id> getFlaggedAccounts(Set<String> flaggedPhoneNumbers) {
		Set<Id> accountIds = new Set<Id>();

		for (Call_Log_Junction__c junction : [
			SELECT Account__c
			FROM Call_Log_Junction__c
			WHERE Customer_Number__c IN :flaggedPhoneNumbers
		]) {
			if (junction.Account__c != null) {
				accountIds.add(junction.Account__c);
			}
		}
		return accountIds;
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
