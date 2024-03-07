@IsTest
private class RI_GoalUpdateScheduler_TEST {
	@IsTest
	static void testExecute() {
		// Create a test data
		User adminUser = RI_TestUtility.createAdminUser();

		System.runAs(adminUser) {
			Agency__c testAgency = RI_TestUtility.createAgency('testAgency');
			testAgency.Id = null;
			insert testAgency;

			Agency_Member__c testAgencyMember = RI_TestUtility.createAgencyMember(
				testAgency.Id,
				adminUser.Id,
				'Producer'
			);
			testAgencyMember.Id = null;
			insert testAgencyMember;

			// Create a test Goal related to the Agency Member
			Goal__c testGoal = RI_TestUtility.createGoal(testAgencyMember.Id);
			testGoal.Id = null;
			insert testGoal;

			Account testAccount = RI_TestUtility.createAccount('test account');
			testAccount.OwnerId = adminUser.Id;
			insert testAccount;

			VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			testPolicy1.OwnerId = adminUser.Id;
			testPolicy1.VRNA__Annualized_Premium__c = 1200;
			insert testPolicy1;

			VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			testPolicy2.OwnerId = adminUser.Id;
			testPolicy2.VRNA__Annualized_Premium__c = 1200;
			insert testPolicy2;

			Partner__c testPartner = RI_TestUtility.createPartner();
			testPartner.OwnerId = adminUser.Id;
			insert testPartner;

			Task task1 = new Task();
			task1.WhatId = testPolicy1.Id;
			task1.Subject = 'In Person Meeting';
			task1.RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
				.get('In_Person_Meeting')
				.getRecordTypeId();
			task1.OwnerId = adminUser.Id;
			task1.Visit_Meeting_Date__c = Date.today();
			task1.Status = 'Completed';
			insert task1;

			// Execution - Execute the batch class
			Test.startTest();
			RI_GoalUpdateScheduler batchInstance = new RI_GoalUpdateScheduler();
			Database.executeBatch(batchInstance);
			Test.stopTest();

			// Verification - Assert the outcomes
			Goal__c updatedGoal = [
				SELECT
					Accumulated_Sum_Of_Premium__c,
					Acquired_Number_Of_Partners__c,
					Completed_Number_of_Visits__c,
					Acquired_Number_of_Opportunities__c
				FROM Goal__c
				WHERE Id = :testGoal.Id
			];

			System.assertEquals(2400.0, updatedGoal.Accumulated_Sum_Of_Premium__c, 'Premium sum should be updated');
			System.assertEquals(1.0, updatedGoal.Acquired_Number_Of_Partners__c, 'Partner count should be updated');
			System.assertEquals(1.0, updatedGoal.Completed_Number_of_Visits__c, 'Completed visits should be updated');
			System.assertEquals(
				2.0,
				updatedGoal.Acquired_Number_of_Opportunities__c,
				'Opportunities count should be updated'
			);
		}

	}
}
