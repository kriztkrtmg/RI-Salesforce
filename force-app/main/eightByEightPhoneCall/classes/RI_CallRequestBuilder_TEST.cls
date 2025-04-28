@IsTest
public class RI_CallRequestBuilder_TEST {
	@TestSetup
	static void setupTestData() {
		// Standard test setup
		User userWithAgentId = RI_TestUtility.createAdminUser();
		userWithAgentId.Eightx8_Agent_ID__c = 'AGENT_123';
		update userWithAgentId;

		System.runAs(userWithAgentId) {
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
	}

	@IsTest
	static void testBuildCallRequestFromPolicy() {
		User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

		System.runAs(user) {
			Account acc = RI_TestUtility.createAccount('Test Account');
			acc.Agency__c = 'Renegade Insurance';
			acc.Branch__c = 'HIG Insurance';
			acc.Phone = '9876543210';
			insert acc;

			VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
			policy.VRNA__Agency__c = 'Renegade Insurance';
			policy.VRNA__Branch__c = 'HIG Insurance';
			insert policy;

			Test.startTest();
			RI_CallRequestDTO result = RI_CallRequestBuilder.buildCallRequest(policy.Id, 'TestSource');
			Test.stopTest();

			System.assertEquals(policy.Id, result.policyId, 'Policy Id mismatch');
			System.assertEquals(null, result.taskId, 'Task Id must be empty');
			System.assertEquals(acc.Id, result.accountId, 'Account Id mismatch');
			System.assertEquals('237', result.queueId, 'Queue Id mismatch');
			System.assertEquals('TestSource', result.callSource, 'Call Source mismatch');
			System.assertEquals('9876543210', result.contactNumber, 'Contat Number mismatch');
		}
	}

	@IsTest
	static void testBuildCallRequestFromTask() {
		User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

		System.runAs(user) {
			Account acc = RI_TestUtility.createAccount('Test Account');
			acc.Agency__c = 'Renegade Insurance';
			acc.Branch__c = 'HIG Insurance';
			acc.Phone = '9876543210';
			insert acc;

			VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
			policy.VRNA__Agency__c = 'Renegade Insurance';
			policy.VRNA__Branch__c = 'HIG Insurance';
			insert policy;

			Task task = new Task(Subject = 'Call', WhatId = policy.Id);
			insert task;

			Test.startTest();
			RI_CallRequestDTO result = RI_CallRequestBuilder.buildCallRequest(task.Id, 'FromTask');
			Test.stopTest();

			System.assertEquals(task.Id, result.taskId, 'Task Id mismatch');
			System.assertEquals(policy.Id, result.policyId, 'Policy Id mismatch');
			System.assertEquals(acc.Id, result.accountId, 'Account Id mismatch');
			System.assertEquals('237', result.queueId, 'Queue Id mismatch');
			System.assertEquals('FromTask', result.callSource, 'Call Source mismatch');
			System.assertEquals('9876543210', result.contactNumber, 'Contat Number mismatch');
		}
	}

	@IsTest
	static void testBuildCallRequestFromTaskRelatedToAccount() {
		User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

		System.runAs(user) {
			Account acc = RI_TestUtility.createAccount('Test Account');
			acc.Agency__c = 'Renegade Insurance';
			acc.Branch__c = 'HIG Insurance';
			acc.Phone = '9876543210';
			insert acc;

			Task task = new Task(Subject = 'Call', WhatId = acc.Id);
			insert task;

			try {
				RI_CallRequestBuilder.buildCallRequest(task.Id, 'TestSource');
				System.assert(false, 'Expected AuraHandledException');
			} catch (AuraHandledException e) {
				System.assertEquals(
					true,
					e.getMessage().contains('Call initiation failed'),
					'Exception message mismatch: ' + e.getMessage()
				);
			}
		}
	}

	@IsTest
	static void testMissingAgentIdThrowsException() {
		Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
		User user = RI_TestUtility.createUser('Test', 'User', profileId); // no agent ID
		user.Id = null;
		insert user;

		System.runAs(user) {
			Account acc = RI_TestUtility.createAccount('Test Account');
			acc.Agency__c = 'Renegade Insurance';
			acc.Branch__c = 'HIG Insurance';
			acc.Phone = '9876543210';
			insert acc;

			VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
			policy.VRNA__Agency__c = 'Renegade Insurance';
			policy.VRNA__Branch__c = 'HIG Insurance';
			insert policy;

			try {
				RI_CallRequestBuilder.buildCallRequest(policy.Id, 'TestSource');
				System.assert(false, 'Expected AuraHandledException');
			} catch (AuraHandledException e) {
				System.assertEquals(
					true,
					e.getMessage().contains('Agent ID not found'),
					'Exception message mismatch: ' + e.getMessage()
				);
			}
		}
	}

	@IsTest
	static void testMissingAccountPhoneThrowsException() {
		User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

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
				RI_CallRequestBuilder.buildCallRequest(policy.Id, 'TestSource');
				System.assert(false, 'Expected AuraHandledException');
			} catch (AuraHandledException e) {
				System.assertEquals(
					true,
					e.getMessage().contains('Phone number not found'),
					'Exception message mismatch: ' + e.getMessage()
				);
			}
		}
	}

	@IsTest
	static void testMissingQueueIdThrowsException() {
		User user = [SELECT Id, Eightx8_Agent_ID__c FROM User WHERE Eightx8_Agent_ID__c != NULL LIMIT 1];

		System.runAs(user) {
			Account acc = RI_TestUtility.createAccount('Test Account');
			acc.Agency__c = 'Renegade Insurance';
			acc.Branch__c = 'Morning Star Insurance Agency'; // Not in map
			acc.Phone = '9876543210';
			insert acc;

			VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
			policy.VRNA__Agency__c = 'Renegade Insurance';
			policy.VRNA__Branch__c = 'Morning Star Insurance Agency';
			insert policy;

			try {
				RI_CallRequestBuilder.buildCallRequest(policy.Id, 'TestSource');
				System.assert(false, 'Expected AuraHandledException');
			} catch (AuraHandledException e) {
				System.assertEquals(
					true,
					e.getMessage().contains('only available for users on the 8x8 platform'),
					'Exception message mismatch : ' + e.getMessage()
				);
			}
		}
	}
}
