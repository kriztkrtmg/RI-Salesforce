@isTest
public class RI_Policy_UpdateAccountManager_TEST {
	@isTest
	static void testBatch() {
		User csrUser = RI_TestUtility.createAdminUser();

		System.runAs(csrUser) {
			Id profileId = [SELECT Id FROM Profile WHERE Name = 'Veruna Lite User'].Id;
			User amUser = RI_TestUtility.createUser('Account', 'Manager', profileId);
			amUser.VRNA__Account_Manager__c = true;
			amUser.Id = null;
			insert amUser;

			// Create some accounts with the required conditions
			Account testAccount = RI_TestUtility.createAccount('testAccount');
			insert testAccount;

			VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			insert testPolicy;

			Test.startTest();
			// Execute the batch
			RI_Policy_UpdateAccountManager batchInstance = new RI_Policy_UpdateAccountManager(
				new Map<Id, Id>{ testPolicy.Id => amUser.Id }
			);
			Database.executeBatch(batchInstance);
			Test.stopTest();

			// Verify that the description of operstions were updated correctly
			VRNA__Policy__c updatedPolicy = [
				SELECT Id, VRNA__Account_Manager__c
				FROM VRNA__Policy__c
				WHERE Id = :testPolicy.Id
			];
			System.assertEquals(
				amUser.Id,
				updatedPolicy.VRNA__Account_Manager__c,
				'Success Updating Account Manager Name'
			);
		}
	}
}
