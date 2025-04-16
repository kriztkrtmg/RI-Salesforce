@IsTest
public class RI_CallService_TEST {
	public class EightX8SuccessMock implements HttpCalloutMock {
		public HTTPResponse respond(HTTPRequest req) {
			HttpResponse res = new HttpResponse();
			res.setStatusCode(200);
			res.setHeader('Content-Type', 'application/json');
			res.setBody(JSON.serialize(new Map<String, Object>{ 'interactionGuid' => 'guid123', 'message' => 'OK' }));
			return res;
		}
	}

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

	@IsTest
	static void testSuccessfulCall() {
        System.debug('testSuccessfulCall');
		Test.setMock(HttpCalloutMock.class, new EightX8SuccessMock());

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
			String result = RI_CallService.initiateRiskReviewCall(policy.Id);
			Test.stopTest();

			System.assertEquals('OK', result, 'Expected OK response');
			System.assertEquals(
				1,
				[SELECT COUNT() FROM Call_Interaction__c WHERE Policy__c = :policy.Id],
				'Expected one Call Interaction record'
			);
			System.assertEquals(
				'guid123',
				[SELECT Interaction_ID__c FROM Call_Interaction__c WHERE Policy__c = :policy.Id].Interaction_ID__c,
				'Expected interaction GUID to be set'
			);
		}
	}

	@IsTest
	static void testMissingAgentId() {
        System.debug('testMissingAgentId');
		User user = RI_TestUtility.createAdminUser();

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

			try {
				RI_CallService.initiateRiskReviewCall(policy.Id);
				System.assert(false, 'Expected AuraHandledException for missing agent ID');
			} catch (AuraHandledException ex) {
				System.assert(true, ex.getMessage().contains('Agent ID not found'));
			}
		}
	}

	@IsTest
	static void testMissingAccountPhone() {
        System.debug('testMissingAccountPhone');
		Test.setMock(HttpCalloutMock.class, new EightX8SuccessMock());

		User user = createUserWithAgentId();
		System.runAs(user) {
			Account acc = RI_TestUtility.createAccount('Test Account');
			acc.Agency__c = 'Renegade Insurance';
			acc.Branch__c = 'HIG Insurance';
			acc.Phone = null;
			insert acc;

			VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
			policy.VRNA__Agency__c = 'Renegade Insurance';
			policy.VRNA__Branch__c = 'HIG Insurance';
			insert policy;

			try {
				RI_CallService.initiateRiskReviewCall(policy.Id);
				System.assert(false, 'Expected AuraHandledException for missing account phone');
			} catch (AuraHandledException ex) {
				System.assert(true, ex.getMessage().contains('Phone number not found'));
			}
		}
	}

	@IsTest
	static void testMissingQueueId() {
        System.debug('testMissingQueueId');
		Test.setMock(HttpCalloutMock.class, new EightX8SuccessMock());

		User user = createUserWithAgentId();
		System.runAs(user) {
			Account acc = RI_TestUtility.createAccount('Test Account');
			acc.Agency__c = 'Renegade Insurance';
			acc.Branch__c = 'Peacock Insurance Agency';
			acc.Phone = '9877654321';
			insert acc;

			VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
			policy.VRNA__Agency__c = 'Renegade Insurance';
			policy.VRNA__Branch__c = 'Peacock Insurance Agency';
			insert policy;

			try {
				RI_CallService.initiateRiskReviewCall(policy.Id);
				System.assert(false, 'Expected AuraHandledException for missing queue ID');
			} catch (AuraHandledException ex) {
				System.assert(true, ex.getMessage().contains('Queue ID not found'));
			}
		}
	}

	private static User createUserWithAgentId() {
		User user = RI_TestUtility.createAdminUser();
		user.Eightx8_Agent_ID__c = 'AGENT_X123';
		update user;
		return user;
	}
}
