@isTest
private class RI_InsuredPageAPI_TEST {
	@testSetup
	static void setup() {
		// Create mock data for account
		Account acc = RI_TestUtility.createAccount('Test Account for testing insured account request');
		acc.VRNA__First_Name__c = 'John';
		acc.VRNA__Last_Name__c = 'Doe';
		insert acc;

		RI_Crypto_Key__c setting = new RI_Crypto_Key__c();
		setting.Key__c = 'ahQG8T9cIqXGXUw6HmT88E7qu24kYKi4RCjEVqVBoik=';
		insert setting;
	}

	@isTest
	static void testValidAccountIdRequest() {
		List<Account> accounts = [
			SELECT Id
			FROM Account
			WHERE Name = 'Test Account for testing insured account request'
		];

		String encryptedId = RI_Utils.encryptString(accounts[0].Id);

		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/insured/pages/' + encryptedId;
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_InsuredPageAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(200, RestContext.response.statusCode);
	}

	@isTest
	static void testInvalidAccountIdRequest() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/insured/pages/';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_InsuredPageAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(400, RestContext.response.statusCode);
	}

	@isTest
	static void testAccountNotFoundRequest() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/insured/pages/INVALID_ACCOUNT_ID';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_InsuredPageAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(500, RestContext.response.statusCode);
	}
}
