@isTest
private class RI_LowCSATScoreRiskFlagging_TEST {
	@testSetup
	static void setupTestData() {
		User testUser = RI_TestUtility.createAdminUser();
		testUser.VRNA__Account_Manager__c = true;
		update testUser;

		System.runAs(testUser) {
            // Create test Accounts
			Account testAccount1 = RI_TestUtility.createAccount('Test Account 1');
			testAccount1.VRNA__Email__c = 'test.account1@mailinator.com';
			testAccount1.Phone = '2222222222';

			Account testAccount2 = RI_TestUtility.createAccount('Test Account 2');
			testAccount2.VRNA__Email__c = 'test.account2@yopmail.com';
			testAccount2.Phone = '3333333333';

			Account testAccount3 = RI_TestUtility.createAccount('Test Account 3');
			testAccount3.VRNA__Email__c = 'test.account3@test.com';
			testAccount3.Phone = '4444444444';

            insert new List<Account>{ testAccount1, testAccount2, testAccount3 };

            // Create Test Policies
			VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount1.Id, null, false);
			policy1.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_RT_ID;

			VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount2.Id, null, false);
			policy2.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_RT_ID;
			policy2.Engagement_Related_Risk__c = 'No_Recent_Contact';

			VRNA__Policy__c policy3 = RI_TestUtility.createPolicy(testAccount3.Id, null, false);
			policy3.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_RT_ID;

            insert new List<VRNA__Policy__c>{ policy1, policy2, policy3 };
		}
	}

	@isTest
	static void testBatchJob() {
		// Create test Call Logs

		Call_Log__c callLog1 = RI_TestUtility.createCallLog('INT-TEST1');
        callLog1.Customer_Number__c = '2222222222';
        callLog1.CSAT_Score__c = 4;

        Call_Log__c callLog2 = RI_TestUtility.createCallLog('INT-TEST2');
        callLog2.Customer_Number__c = '3333333333';
        callLog2.CSAT_Score__c = 2;

        Call_Log__c callLog3 = RI_TestUtility.createCallLog('INT-TEST3');
        callLog3.Customer_Number__c = '4444444444';
        callLog3.CSAT_Score__c = 3;
        
		insert new List<Call_Log__c>{ callLog1, callLog2, callLog3 };

		Test.startTest();
		Database.executeBatch(new RI_LowCSATScoreRiskFlagging());
		Test.stopTest();

		Account testAccount1 = [SELECT Id FROM Account WHERE Phone = '2222222222' LIMIT 1];
		Account testAccount2 = [SELECT Id FROM Account WHERE Phone = '3333333333' LIMIT 1];
		Account testAccount3 = [SELECT Id FROM Account WHERE Phone = '4444444444' LIMIT 1];

		VRNA__Policy__c policy1 = [
			SELECT Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c = :testAccount1.Id
			LIMIT 1
		];
		VRNA__Policy__c policy2 = [
			SELECT Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c = :testAccount2.Id
			LIMIT 1
		];
		VRNA__Policy__c policy3 = [
			SELECT Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c = :testAccount3.Id
			LIMIT 1
		];

		System.assert(policy1.Engagement_Related_Risk__c == null, 'Policy1 should remain unchanged');
		System.assert(policy2.Engagement_Related_Risk__c.split(';').contains('Low_CSAT'), 'Policy2 should include Low_CSAT');
		System.assert(policy3.Engagement_Related_Risk__c.split(';').contains('Low_CSAT'), 'Policy3 should include Low_CSAT');
	}
}
