@SuppressWarnings('PMD.ApexCRUDViolation')
public class RI_LowCSATScoreRiskFlagging implements Database.Batchable<sObject>, Schedulable {
	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query = 'SELECT Id FROM Call_Log__c WHERE CSAT_Score__c <= 3 AND LastModifiedDate >= YESTERDAY';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<Call_Log__c> callLogs) {
		List<Id> callLogIds = new List<Id>();
		for (Call_Log__c callLog : callLogs) {
			callLogIds.add(callLog.Id);
		}

		Set<Id> accountIds = new Set<Id>();
		for (Call_Log_Junction__c callLogJunction : [
			SELECT Id, Account__c
			FROM Call_Log_Junction__c
			WHERE Call_Log__c IN :callLogIds
		]) {
			accountIds.add(callLogJunction.Account__c);
		}

		List<VRNA__Policy__c> policyList = new List<VRNA__Policy__c>();
		for (VRNA__Policy__c policy : [
			SELECT Id, Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c IN :accountIds
		]) {
			Set<String> riskSet = new Set<String>();

			if (policy.Engagement_Related_Risk__c != null && policy.Engagement_Related_Risk__c != '') {
				riskSet = new Set<String>(policy.Engagement_Related_Risk__c.split(';'));
			}

			if (!riskSet.contains('Low_CSAT')) {
				riskSet.add('Low_CSAT');
				policy.Engagement_Related_Risk__c = String.join(new List<String>(riskSet), ';');
				policyList.add(policy);
			}
		}

		if (!policyList.isEmpty()) {
			List<Database.SaveResult> results = Database.update(policyList, false);
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_LowCSATScoreRiskFlagging Batch Completed');
		Logger.saveLog();
	}

	public void execute(SchedulableContext schedulableContext) {
		Database.executeBatch(this);
	}
}
