public with sharing class RI_WebsiteLeadAssignmentSelector {

	@TestVisible
	static List<Website_Lead_Assignment__c> mockedData;

	public static List<Website_Lead_Assignment__c> getWebsiteLeadAssignmentByState(String state) {
			String query = 'SELECT Id, State__c, Lead_Assignee__c FROM Website_Lead_Assignment__c';
			query += ' WHERE State__c = :state AND Lead_Assignee__c != null LIMIT 1';
				return queryData(query, state);
	}

	static List<Website_Lead_Assignment__c> queryData(String query) {
		if (Test.isRunningTest() && mockedData != null) {
			return mockedData;
		}
		return Database.query(query);
	}

}