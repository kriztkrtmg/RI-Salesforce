@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_ClaimSelector {
	@TestVisible
	static List<VRNA__Claims__c> mockedData;
	
	static Set<String> fieldList = new Set<String>{
		'Id',
		'Name',
		'VRNA__Claim_Name__c',
		'VRNA__Account__c',
		'VRNA__Policy__c'
		};

	public static List<VRNA__Claims__c> getClaimById(Id claimId) {
		String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM VRNA__Claims__c';
		query += ' WHERE Id = \'' + claimId + '\'';
		return queryData(query);
	}

	public static List<VRNA__Claims__c> queryData(String query) {
		if (Test.isRunningTest() && mockedData != null) {
			return mockedData;
		}
		return Database.query(query);
	}

}
