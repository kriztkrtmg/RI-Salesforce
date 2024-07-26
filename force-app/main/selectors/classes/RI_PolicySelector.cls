@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_PolicySelector {
	@TestVisible
	static List<VRNA__Policy__c> mockedData;
	static Set<String> fieldList = new Set<String>{
		'Id',
		'VRNA__Account__c',
		'Name',
		'VRNA__Department__c',
		'VRNA__Policy_Type__c',
		'VRNA__Effective_Date__c'
	};

	public static List<VRNA__Policy__c> getPolicyById(Id policyId) {
		String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM VRNA__Policy__c';
		query += ' WHERE Id = \'' + policyId + '\'';
		return queryData(query);
	}

	static List<VRNA__Policy__c> queryData(String query) {
		if (Test.isRunningTest() && mockedData != null) {
			return mockedData;
		}
		return Database.query(query);
	}
}
