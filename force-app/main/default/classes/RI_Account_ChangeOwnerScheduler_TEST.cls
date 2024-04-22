@IsTest
private class RI_Account_ChangeOwnerScheduler_TEST {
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
            testAccountOne = RI_TestUtility.createAccount('TestAccount One');
			testAccountOne.VRNA__First_Name__c = 'TestAccount';
			testAccountOne.VRNA__Last_Name__c = 'One';
            testAccountOne.VRNA__Email__c = 'testaccount.one@example.com';
            testAccountOne.Phone = '7776665555';
            testAccountOne.RecordTypeId = accountSuspect;
            insert testAccountOne;

            testPolicyOne = RI_TestUtility.createPolicy(testAccountOne.Id, null, false);
            testPolicyOne.VRNA__Effective_Date__c = System.today().addDays(-15);
            insert testPolicyOne;

            testAccountTwo = RI_TestUtility.createAccount('TestAccount Two');
			testAccountTwo.VRNA__First_Name__c = 'TestAccount';
			testAccountTwo.VRNA__Last_Name__c = 'Two';
            testAccountTwo.VRNA__Email__c = 'testaccount.two@example.com';
            testAccountTwo.Phone = '8887776666';
            testAccountTwo.RecordTypeId = accountSuspect;
            insert testAccountTwo;

            testPolicyTwo = RI_TestUtility.createPolicy(testAccountTwo.Id, null, false);
            testPolicyTwo.VRNA__Effective_Date__c = System.today();
            insert testPolicyTwo;
        }

		System.runAs(adminUser) {
			// Execution - Execute the batch class
			Test.startTest();
			RI_Account_ChangeOwnerScheduler batchInstance = new RI_Account_ChangeOwnerScheduler();
			Database.executeBatch(batchInstance);
			Test.stopTest();

			// Verification - Assert the outcomes
            Account accountOneAfterExecution = [
				SELECT Id, OwnerId
				FROM Account
				WHERE Id = :testAccountOne.Id
			];
			System.assertEquals(
                adminUser.Id,
                accountOneAfterExecution.OwnerId,
				'Owner Should be updated to Veruna Admin'
			);

            Account accountTwoAfterExecution = [
				SELECT Id, OwnerId
				FROM Account
				WHERE Id = :testAccountTwo.Id
			];
			System.assertEquals(
				producerUser.Id,
				accountTwoAfterExecution.OwnerId,
				'Owner Should Remain Intact Because Criteria Were Not Met'
			);
		}
	}
}