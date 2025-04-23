@IsTest
public class RI_EightByEightCallController_TEST {
	@TestSetup
	static void setupTestData() {
		AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
		insert billingFormat;

		AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
		insert bank;

		AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
		ledger.Name = 'Renegade Insurance';
		insert ledger;

		Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
		insert billingCompany;
	}

	// Mock for successful response
	private class EightByEightSuccessMock implements HttpCalloutMock {
		public HTTPResponse respond(HTTPRequest req) {
			HttpResponse res = new HttpResponse();
			res.setStatusCode(200);
			res.setHeader('Content-Type', 'application/json');
			res.setBody(JSON.serialize(new Map<String, Object>{ 'interactionGuid' => 'guid123', 'message' => 'OK' }));
			return res;
		}
	}

	// Mock for AuraHandledException response
	private class EightByEightAuraErrorMock implements HttpCalloutMock {
		public HttpResponse respond(HttpRequest req) {
			HttpResponse res = new HttpResponse();
			res.setStatusCode(200);
			res.setBody(JSON.serialize(new Map<String, Object>{ 'message' => 'No interactionGuid' }));
			return res;
		}
	}

	@IsTest
	static void testInitiatePhoneCallToCustomerSuccess() {
		Test.setMock(HttpCalloutMock.class, new EightByEightSuccessMock());

		User user = createUserWithAgentId();
		System.runAs(user) {
			Account acc = RI_TestUtility.createAccount('Test Account');
			acc.Agency__c = 'Renegade Insurance';
			acc.Branch__c = 'HIG Insurance';
			acc.Phone = '9877654321';
			insert acc;

			VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
			policy.VRNA__Agency__c = 'Renegade Insurance';
			policy.VRNA__Branch__c = 'HIG Insurance';
			insert policy;

			Test.startTest();
			// Use try/catch to ensure no exception is thrown
			try {
				RI_EightByEightCallController.initiatePhoneCallToCustomer(policy.Id, 'Risk Review Call');
				System.assert(true, 'Call executed successfully');
			} catch (Exception e) {
				System.assert(false, 'Did not expect exception: ' + e.getMessage());
			}

			Test.stopTest();
		}
	}

	@IsTest
	static void testInitiatePhoneCallToCustomerUnexpectedException() {
		Test.startTest();

		try {
			// Use a syntactically valid but non-existent Id
			Id fakePolicyId = 'a0B000000000000AAA';
			RI_EightByEightCallController.initiatePhoneCallToCustomer(fakePolicyId, 'Risk Review Call');
			System.assert(false, 'Expected AuraHandledException to be thrown');
		} catch (AuraHandledException e) {
			System.assertEquals(
				true,
				e.getMessage().contains('An unexpected error occurred. Please contact support.'),
				'Exception message mismatch : ' + e.getMessage()
			);
		}

		Test.stopTest();
	}

	private static User createUserWithAgentId() {
		User user = RI_TestUtility.createAdminUser();
		user.Eightx8_Agent_ID__c = 'AGENT_X123';
		update user;
		return user;
	}
}
