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

	static Set<String> fieldListForPolicyNumber = new Set<String>{
		'VRNA__Status__c',
		'VRNA__Policy_Number__c',
		'VRNA__Account__r.VRNA__First_Name__c',
		'VRNA__Account__r.VRNA__Last_Name__c',
		'VRNA__Account__r.BillingStreet',
		'VRNA__Account__r.BillingCity',
		'VRNA__Account__r.BillingState',
		'VRNA__Account__r.BillingPostalCode',
		'Name',
		'VRNA__Account__r.Name',
		'VRNA__Department__c',
		'VRNA__Policy_Type__c',
		'VRNA__Effective_Date__c',
		'VRNA__Expiration_Date__c'
	};

	public static List<VRNA__Policy__c> getPoliciesByPolicyNumber(String policyNumber) {
		policyNumber = String.escapeSingleQuotes(policyNumber);
		String query = 'SELECT ' + String.join(fieldListForPolicyNumber, ',') + ' FROM VRNA__Policy__c';
		query += ' WHERE VRNA__Policy_Number__c = \'' + policyNumber + '\'';
		query += ' ORDER BY VRNA__Effective_Date__c DESC';

		System.debug('Get policy query: ' + query);
		return queryData(query);
	}

	public static List<VRNA__Policy__c> getPoliciesByNameAndZip(String lastName, String firstName, String zipCode) {
		firstName = String.escapeSingleQuotes(firstName);
		lastName = String.escapeSingleQuotes(lastName);
		zipCode = String.escapeSingleQuotes(zipCode);

		String query = 'SELECT ' + String.join(fieldListForPolicyNumber, ',') + ' FROM VRNA__Policy__c';
		query += ' WHERE VRNA__Account__r.VRNA__First_Name__c = \'' + firstName + '\'';
		query += ' AND VRNA__Account__r.VRNA__Last_Name__c = \'' + lastName + '\'';
		query += ' AND (VRNA__Account__r.BillingPostalCode = \'' + zipCode + '\'';
		query += ' OR VRNA__Account__r.ShippingPostalCode = \'' + zipCode + '\')';
		query += ' ORDER BY VRNA__Effective_Date__c DESC';

		System.debug('Get policy query: ' + query);
		return Database.query(query);
	}

	public static List<VRNA__Policy__c> getPoliciesByVINNumber(String vinNumber) {
		vinNumber = String.escapeSingleQuotes(vinNumber);

		String query = 'SELECT ' + String.join(fieldListForPolicyNumber, ',') + ' FROM VRNA__Policy__c';
		query += ' WHERE Id IN (SELECT VRNA__Policy__c FROM VRNA__PL_Vehicle__c';
		query += ' WHERE VRNA__Vehicle_VINIdentifier__c = \'' + vinNumber + '\')';
		query += ' ORDER BY VRNA__Effective_Date__c DESC';

		System.debug('Get policy query: ' + query);
		return queryData(query);
	}

	static List<VRNA__Policy__c> queryData(String query) {
		if (Test.isRunningTest() && mockedData != null) {
			return mockedData;
		}
		return Database.query(query);
	}
}
