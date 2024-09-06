@isTest
private class RI_InsuredAccountRequestAPI_TEST {
	@testSetup
	static void setup() {
		// Create mock data for account and policies
		Account acc = RI_TestUtility.createAccount('Test Account for testing insured account request');
		acc.VRNA__First_Name__c = 'John';
		acc.VRNA__Last_Name__c = 'Doe';
		insert acc;

		VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(acc.Id, null, false);
		policy1.VRNA__Policy_Number__c = 'POL123';
		VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(acc.Id, null, false);
		insert new List<VRNA__Policy__c>{ policy1, policy2 };
	}

	@isTest
	static void testValidAccountIdRequest() {
		List<Account> accounts = [
			SELECT Id
			FROM Account
			WHERE Name = 'Test Account for testing insured account request'
		];

		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/insured/accounts/' + accounts[0].Id;
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_InsuredAccountRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(200, RestContext.response.statusCode);
	}

	@isTest
	static void testAccountWithPoliciesRequest() {
		List<Account> accounts = [
			SELECT Id
			FROM Account
			WHERE Name = 'Test Account for testing insured account request'
		];

		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/insured/accounts/' + accounts[0].Id + '/policies';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_InsuredAccountRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(200, RestContext.response.statusCode);
	}

	@isTest
	static void testInvalidAccountIdRequest() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/insured/accounts/';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_InsuredAccountRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(400, RestContext.response.statusCode);
	}

	@isTest
	static void testAccountNotFoundRequest() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/insured/accounts/INVALID_ACCOUNT_ID';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_InsuredAccountRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(500, RestContext.response.statusCode);
	}
}
