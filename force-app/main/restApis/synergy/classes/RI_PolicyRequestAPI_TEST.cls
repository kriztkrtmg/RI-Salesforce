@isTest
private class RI_PolicyRequestAPI_TEST {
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
	static void testHandlePolicyNumberRequest() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/policies/POL123';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_PolicyRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(200, RestContext.response.statusCode);
	}

	@isTest
	static void testInvalidHandlePolicyNumberRequest() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/policies/POL125';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_PolicyRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(404, RestContext.response.statusCode);
	}

	@isTest
	static void testHandleVINRequest() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/policies/vin/WDDPK5HA4CF014395';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_PolicyRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(200, RestContext.response.statusCode);
	}

	@isTest
	static void testInvalidHandleVINRequest() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/policies/vin/WDDPK5HA4CF014387';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_PolicyRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(404, RestContext.response.statusCode);
	}

	@isTest
	static void testHandleNameAndZipRequest() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/policies/Doe/John/10101';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_PolicyRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(200, RestContext.response.statusCode);
	}

	@isTest
	static void testInvalidRequestPath() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/policies/invalid/extra/path/test';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_PolicyRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(400, RestContext.response.statusCode);
	}

	@isTest
	static void testInvalidRequestFormat() {
		RestRequest req = new RestRequest();
		req.requestURI = '/services/apexrest/v1/policies/invalid/extra/path';
		req.httpMethod = 'GET';
		RestContext.request = req;
		RestContext.response = new RestResponse();

		Test.startTest();
		RI_PolicyRequestAPI.doGet();
		Test.stopTest();

		// Assert the response
		System.assertEquals(404, RestContext.response.statusCode);
	}
}
