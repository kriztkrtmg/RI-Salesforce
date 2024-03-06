@isTest
public class RI_Policy_UpdateAccountManager_TEST {
	@isTest
	static void testBatch() {
		User adminUser = RI_TestUtility.createAdminUser();
		adminUser.VRNA__Account_Manager__c = true;
		update adminUser;

		System.runAs(adminUser) {
			// Create some accounts with the required conditions
			Account testAccount = RI_TestUtility.createAccount('testAccount');
			insert testAccount;

			VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			insert testPolicy;

			Test.startTest();
			// Execute the batch
			RI_Policy_UpdateAccountManager batchInstance = new RI_Policy_UpdateAccountManager(
				new Map<Id, Id>{ testPolicy.Id => adminUser.Id }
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
				adminUser.Id,
				updatedPolicy.VRNA__Account_Manager__c,
				'Success Updating Account Manager Name'
			);
		}
	}
}
