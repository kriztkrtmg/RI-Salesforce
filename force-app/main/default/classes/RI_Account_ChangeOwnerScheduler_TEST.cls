@IsTest
private class RI_Account_ChangeOwnerScheduler_TEST {
	@IsTest
	static void testExecute() {
		// Create a test data
        User adminUser;
		User producerUser;

        User verunaAdminUser = [SELECT Id FROM User WHERE Name = 'Veruna Admin'];
		User unclaimedAccountUser = [SELECT Id FROM User WHERE Name = 'Unclaimed Account'];

		Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

		User someProducerUser = RI_TestUtility.createUser('New', 'Producer', profileId);
		someProducerUser.Id = null;
		someProducerUser.Username = 'someproducer@yopmail.com';
		someProducerUser.Email = 'someproducer@yopmail.com';
		insert someProducerUser;

		if (unclaimedAccountUser != null) {
			producerUser = unclaimedAccountUser;
		} else {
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
		Account testAccountThree;

        VRNA__Policy__c testPolicyOne;
        VRNA__Policy__c testPolicyTwo;
        VRNA__Policy__c testPolicyThree;
        VRNA__Policy__c testPolicyFour;

		Id accountSuspect = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
			.get('Individual_Account_Suspect_Prospect')
			.getRecordTypeId();

		testAccountOne = RI_TestUtility.createAccount('TestAccount One');
		testAccountOne.VRNA__First_Name__c = 'TestAccount';
		testAccountOne.VRNA__Last_Name__c = 'One';
		testAccountOne.VRNA__Email__c = 'testaccount.one@example.com';
		testAccountOne.Phone = '7776665555';
		testAccountOne.RecordTypeId = accountSuspect;
	
		testAccountTwo = RI_TestUtility.createAccount('TestAccount Two');
		testAccountTwo.VRNA__First_Name__c = 'TestAccount';
		testAccountTwo.VRNA__Last_Name__c = 'Two';
		testAccountTwo.VRNA__Email__c = 'testaccount.two@example.com';
		testAccountTwo.Phone = '8887776666';
		testAccountTwo.RecordTypeId = accountSuspect;

		testAccountThree = RI_TestUtility.createAccount('TestAccount Three');
		testAccountThree.VRNA__First_Name__c = 'TestAccount';
		testAccountThree.VRNA__Last_Name__c = 'Three';
		testAccountThree.VRNA__Email__c = 'testaccount.three@example.com';
		testAccountThree.Phone = '8887775555';
		testAccountThree.RecordTypeId = accountSuspect;

        System.runAs(producerUser) {
            insert testAccountOne;

			testPolicyOne = RI_TestUtility.createPolicy(testAccountOne.Id, null, false);
			testPolicyOne.VRNA__Effective_Date__c = System.today().addDays(-15);
            insert testPolicyOne;

            insert testAccountTwo;

			testPolicyTwo = RI_TestUtility.createPolicy(testAccountTwo.Id, null, false);
			testPolicyTwo.VRNA__Effective_Date__c = System.today();
            insert testPolicyTwo;

            insert testAccountThree;

			testPolicyThree = RI_TestUtility.createPolicy(testAccountThree.Id, null, false);
			testPolicyThree.VRNA__Effective_Date__c = System.today().addDays(-15);
            insert testPolicyThree;
        }

		System.runAs(adminUser) {
			AccountShare newAccountShare = new AccountShare(
				AccountId = testAccountThree.Id,
				UserOrGroupId = someProducerUser.Id,
				AccountAccessLevel = 'Edit',
				OpportunityAccessLevel = 'Edit',
				RowCause = 'Manual'
			);
			insert newAccountShare;
		}

		System.runAs(someProducerUser) {
			testPolicyFour = RI_TestUtility.createPolicy(testAccountThree.Id, null, false);
			testPolicyFour.VRNA__Effective_Date__c = System.today().addDays(-15);
            insert testPolicyFour;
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

            Account accountThreeAfterExecution = [
				SELECT Id, OwnerId
				FROM Account
				WHERE Id = :testAccountThree.Id
			];
			System.assertEquals(
				producerUser.Id,
				accountThreeAfterExecution.OwnerId,
				'Owner Should Remain Intact Because Criteria Were Not Met'
			);
		}
	}
}