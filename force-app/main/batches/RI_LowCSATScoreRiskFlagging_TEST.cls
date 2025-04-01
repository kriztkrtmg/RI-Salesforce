@isTest
private class RI_LowCSATScoreRiskFlagging_TEST {
	@TestVisible
	static final Id POLICY_PROSPECTIVE_PL = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
		.get('Prospective_PL')
		.getRecordTypeId();

	private static User testUser;
	private static Account testAccount1;
	private static Account testAccount2;
	private static Account testAccount3;

	@testSetup
	static void setupTestData() {
		testUser = RI_TestUtility.createAdminUser();
		testUser.VRNA__Account_Manager__c = true;
		update testUser;

		System.runAs(testUser) {
			testAccount1 = RI_TestUtility.createAccount('Test Account 1');
			testAccount1.VRNA__Email__c = 'test.account1@mailinator.com';
			testAccount1.Phone = '2222222222';
			insert testAccount1;

			testAccount2 = RI_TestUtility.createAccount('Test Account 2');
			testAccount2.VRNA__Email__c = 'test.account2@yopmail.com';
			testAccount2.Phone = '3333333333';
			insert testAccount2;

			testAccount3 = RI_TestUtility.createAccount('Test Account 3');
			testAccount3.VRNA__Email__c = 'test.account3@test.com';
			testAccount3.Phone = '4444444444';
			insert testAccount3;

			VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount1.Id, null, false);
			policy1.RecordTypeId = POLICY_PROSPECTIVE_PL;
			insert policy1;

			VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount2.Id, null, false);
			policy2.RecordTypeId = POLICY_PROSPECTIVE_PL;
			policy2.Engagement_Related_Risk__c = 'No_Recent_Contact';
			insert policy2;

			VRNA__Policy__c policy3 = RI_TestUtility.createPolicy(testAccount3.Id, null, false);
			policy3.RecordTypeId = POLICY_PROSPECTIVE_PL;
			insert policy3;
		}
	}

	@isTest
	static void testBatchJob() {
		// Create test Call Logs
		Call_Log__c callLog1 = new Call_Log__c(
			Customer_Number__c = '2222222222',
			CSAT_Score__c = 4,
			Interaction_Creation_Time__c = System.now(),
			Interaction_Finished_Time__c = System.now().addMinutes(5)
		);
		Call_Log__c callLog2 = new Call_Log__c(
			Customer_Number__c = '3333333333',
			CSAT_Score__c = 3,
			Interaction_Creation_Time__c = System.now(),
			Interaction_Finished_Time__c = System.now().addMinutes(10)
		);
		Call_Log__c callLog3 = new Call_Log__c(
			Customer_Number__c = '4444444444',
			CSAT_Score__c = 2,
			Interaction_Creation_Time__c = System.now(),
			Interaction_Finished_Time__c = System.now().addMinutes(15)
		);
		insert new List<Call_Log__c>{ callLog1, callLog2, callLog3 };

		Account testAccount1 = [SELECT Id FROM Account WHERE Phone = '2222222222' LIMIT 1];
		Account testAccount2 = [SELECT Id FROM Account WHERE Phone = '3333333333' LIMIT 1];
		Account testAccount3 = [SELECT Id FROM Account WHERE Phone = '4444444444' LIMIT 1];

		Test.startTest();
		Database.executeBatch(new RI_LowCSATScoreRiskFlagging());
		Test.stopTest();

		VRNA__Policy__c policy1 = [
			SELECT Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c = :testAccount1.Id
		];
		VRNA__Policy__c policy2 = [
			SELECT Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c = :testAccount2.Id
		];
		VRNA__Policy__c policy3 = [
			SELECT Engagement_Related_Risk__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c = :testAccount3.Id
		];

		System.assert(policy1.Engagement_Related_Risk__c == null, 'Policy1 should remain unchanged');
		System.assert(policy2.Engagement_Related_Risk__c.contains('Low_CSAT'), 'Policy2 should include Low_CSAT');
		System.assert(policy3.Engagement_Related_Risk__c.contains('Low_CSAT'), 'Policy3 should include Low_CSAT');
	}
}
