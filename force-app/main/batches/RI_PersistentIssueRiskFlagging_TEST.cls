@isTest
private class RI_PersistentIssueRiskFlagging_TEST {
	@testSetup
	static void setupTestData() {
		User testUser = RI_TestUtility.createAdminUser();
		testUser.VRNA__Account_Manager__c = true;
		update testUser;

		System.runAs(testUser) {
			// Create test Accounts
			Account testAccount1 = RI_TestUtility.createAccount('Test Account 1');
			testAccount1.VRNA__Email__c = 'testAccount1@test.com';
			testAccount1.Phone = '3333333333';

			Account testAccount2 = RI_TestUtility.createAccount('Test Account 2');
			testAccount2.VRNA__Email__c = 'testAccount2@test.com';
			testAccount2.Phone = '2222222222';

			insert new List<Account>{ testAccount1, testAccount2 };

			// Create Test Policies
			VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount1.Id, null, false);
			policy1.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_RT_ID;

			VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount2.Id, null, false);
			policy2.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_RT_ID;

			insert new List<VRNA__Policy__c>{ policy1, policy2 };
		}
	}

	@isTest
	static void testBatchJob() {
		// Create test Call Logs (More than 3 inbound calls for Account 2)
		List<Call_Log__c> callLogs = new List<Call_Log__c>();
		for (Integer i = 0; i < 3; i++) {
			Call_Log__c callLog = RI_TestUtility.createCallLog('TEST-CALL-' + i);
			callLog.Customer_Number__c = '2222222222'; // This account should get flagged
			callLog.Direction__c = 'In Bound';
			callLogs.add(callLog);
		}

		for (Integer i = 0; i < 2; i++) {
			Call_Log__c callLog = RI_TestUtility.createCallLog('TEST-ANOTHER-CALL-' + i);
			callLog.Customer_Number__c = '3333333333'; // This account should not get flagged
			callLog.Direction__c = 'In Bound';
			callLogs.add(callLog);
		}

		insert callLogs;

		Test.startTest();
		Database.executeBatch(new RI_PersistentIssueRiskFlagging());
		Test.stopTest();

		Account testAccount1 = [SELECT Id FROM Account WHERE Phone = '3333333333' LIMIT 1];
		VRNA__Policy__c policy1 = [
			SELECT Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c = :testAccount1.Id
			LIMIT 1
		];

		System.assert(policy1.Engagement_Related_Risk__c == null, 'Persistent_Issue should not be flagged');

		Account testAccount2 = [SELECT Id FROM Account WHERE Phone = '2222222222' LIMIT 1];
		VRNA__Policy__c policy2 = [
			SELECT Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c = :testAccount2.Id
			LIMIT 1
		];

		System.assert(
			policy2.Engagement_Related_Risk__c.split(';').contains('Persistent_Issue'),
			'Policy2 should include Persistent_Issue'
		);
	}
}
