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
	private class EightByEightResponseMock implements HttpCalloutMock {
		public HTTPResponse respond(HTTPRequest req) {
			HttpResponse res = new HttpResponse();
			res.setStatusCode(200);
			res.setHeader('Content-Type', 'application/json');
			res.setBody(JSON.serialize(new Map<String, Object>{ 'interactionGuid' => 'guid123', 'message' => 'OK' }));
			return res;
		}
	}

	@IsTest
	static void testInitiatePhoneCallToCustomer() {
		Test.setMock(HttpCalloutMock.class, new EightByEightResponseMock());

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

	@isTest
	static void testGetTaskInfo() {
		Account acc = RI_TestUtility.createAccount('Test Account');
		acc.Agency__c = 'Renegade Insurance';
		acc.Branch__c = 'HIG Insurance';
		acc.Phone = '9877654321';
		insert acc;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
		policy.VRNA__Agency__c = 'Renegade Insurance';
		policy.VRNA__Branch__c = 'HIG Insurance';
		insert policy;

		// Create a Task related to the policy
		Task taskOne = RI_TestUtility.createTask(policy.Id);
		taskOne.Type = 'Test Task Type';
		insert taskOne;

		Task taskTwo = RI_TestUtility.createTask(acc.Id);
		taskTwo.Type = 'Test Task Type';
		insert taskTwo;

		// Call the method under test
		Test.startTest();
		Map<String, Object> taskInfoMapOne = RI_EightByEightCallController.getTaskInfo(taskOne.Id);
		Map<String, Object> taskInfoMapTwo = RI_EightByEightCallController.getTaskInfo(taskTwo.Id);
		Test.stopTest();

		// Verify the result
		System.assertEquals(
			policy.Id,
			taskInfoMapOne.get('policyId'),
			'The returned WhatId should match the test Policy Id.'
		);
		System.assertEquals(
			'Test Task Type',
			taskInfoMapOne.get('taskType'),
			'The returned Task Type should match to that of the test task.'
		);
		System.assertEquals(
			null,
			taskInfoMapTwo.get('policyId'),
			'The returned WhatId should be null, as the task is associated to an account.'
		);
	}

	@isTest
	static void testGetTaskInfoWithInvalidTaskId() {
		// This test expects an exception for a non-existent Task ID
		Test.startTest();
		Task task = new Task();

		try {
			RI_EightByEightCallController.getTaskInfo(task.Id);
			System.assert(false, 'Expected exception for invalid Task Id');
		} catch (Exception e) {
			System.assert(
				e.getMessage().contains('Error Fetching Task Information'),
				'Expected Exception for missing Task'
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
