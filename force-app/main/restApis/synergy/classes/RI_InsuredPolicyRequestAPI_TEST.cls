@isTest
private class RI_InsuredPolicyRequestAPI_TEST {
	@testSetup
	static void setup() {
		// Create mock data for policies
		Account acc = RI_TestUtility.createAccount('Test Account');
		acc.VRNA__First_Name__c = 'John';
		acc.VRNA__Last_Name__c = 'Doe';
		insert acc;

		VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(acc.Id, null, false);
		policy1.VRNA__Policy_Number__c = 'POL123';
		VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(acc.Id, null, false);
		insert new List<VRNA__Policy__c>{ policy1, policy2 };

		VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
			VRNA__Vehicle_VINIdentifier__c = 'WDDPK5HA4CF014395',
			VRNA__Policy__c = policy1.Id
		);
		insert vehicle;
	}

	@isTest
	static void testValidPolicyIdRequest() {
		List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'POL123'];
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/insured/policies/' + policies[0].ID;
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_InsuredPolicyRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(200, RestContext.response.statusCode);
	}

	@isTest
	static void testInvalidPolicyIdRequest() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/insured/policies/';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_InsuredPolicyRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(400, RestContext.response.statusCode);
	}

	@isTest
	static void testServerErrorHandling() {
		// Temporarily mock the method to throw an exception
		Test.startTest();
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/insured/policies/NO_POLICY';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		RI_InsuredPolicyRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(500, RestContext.response.statusCode);
	}
}
