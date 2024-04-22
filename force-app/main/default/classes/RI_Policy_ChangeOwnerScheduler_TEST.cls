@IsTest
private class RI_Policy_ChangeOwnerScheduler_TEST {
	@IsTest
	static void testExecute() {
		// Create a test data
		User adminUser;
		User producerUser;

        User verunaAdminUser = [SELECT Id FROM User WHERE Name = 'Veruna Admin'];
		User unclaimedAccountUser = [SELECT Id FROM User WHERE Name = 'Unclaimed Account'];

		if (unclaimedAccountUser != null) {
			producerUser = unclaimedAccountUser;
		} else {
			Id profileId = [SELECT Id FROM Profile WHERE Name = 'Veruna Lite User'].Id;
			producerUser = RI_TestUtility.createUser('Unclaimed', 'Account', profileId);
			insert producerUser;
		}

		if (verunaAdminUser != null) {
			adminUser = verunaAdminUser;
		} else {
			adminUser = RI_TestUtility.createAdminUser();
			adminUser.FirstName = 'Veruna';
			update adminUser;
		}

        Account testAccountOne;
        Account testAccountTwo;

        VRNA__Policy__c testPolicyOne;
        VRNA__Policy__c testPolicyTwo;

		Id accountSuspect = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
			.get('Individual_Account_Suspect_Prospect')
			.getRecordTypeId();

        System.runAs(producerUser) {
            testAccountOne = RI_TestUtility.createAccount('TestPolicy One');
			testAccountOne.VRNA__First_Name__c = 'TestPolicy';
			testAccountOne.VRNA__Last_Name__c = 'One';
            testAccountOne.VRNA__Email__c = 'testpolicy.one@example.com';
            testAccountOne.Phone = '7776665555';
            testAccountOne.RecordTypeId = accountSuspect;
            insert testAccountOne;

            testPolicyOne = RI_TestUtility.createPolicy(testAccountOne.Id, null, false);
            testPolicyOne.VRNA__Effective_Date__c = System.today().addDays(-15);
            insert testPolicyOne;

            testAccountTwo = RI_TestUtility.createAccount('TestPolicy Two');
			testAccountTwo.VRNA__First_Name__c = 'TestPolicy';
			testAccountTwo.VRNA__Last_Name__c = 'Two';
            testAccountTwo.VRNA__Email__c = 'testpolicy.two@example.com';
            testAccountTwo.Phone = '8887776666';
            insert testAccountTwo;

            testPolicyTwo = RI_TestUtility.createPolicy(testAccountTwo.Id, null, false);
            testPolicyTwo.VRNA__Effective_Date__c = System.today();
            insert testPolicyTwo;
        }

		System.runAs(adminUser) {
			// Execution - Execute the batch class
			Test.startTest();
			RI_Policy_ChangeOwnerScheduler batchInstance = new RI_Policy_ChangeOwnerScheduler();
			Database.executeBatch(batchInstance);
			Test.stopTest();

			// Verification - Assert the outcomes
            VRNA__Policy__c policyOneAfterExecution = [
				SELECT Id, OwnerId
				FROM VRNA__Policy__c
				WHERE Id = :testPolicyOne.Id
			];
			System.assertEquals(
                adminUser.Id,
                policyOneAfterExecution.OwnerId,
				'Owner Should be updated to Veruna Admin'
			);

            VRNA__Policy__c policyTwoAfterExecution = [
				SELECT Id, OwnerId
				FROM VRNA__Policy__c
				WHERE Id = :testPolicyTwo.Id
			];
			System.assertEquals(
				producerUser.Id,
				policyTwoAfterExecution.OwnerId,
				'Owner Should Remain Intact Because Criteria Were Not Met'
			);
		}
	}
}
