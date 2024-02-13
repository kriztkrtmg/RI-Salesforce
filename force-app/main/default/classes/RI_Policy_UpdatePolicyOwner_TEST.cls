@isTest
public class RI_Policy_UpdatePolicyOwner_TEST {
	@isTest
	static void testBatch() {
		User csrUser = RI_TestUtility.createAdminUser();
		csrUser.VRNA__Producer__c = true;
		update csrUser;

		System.runAs(csrUser) {
			Id profileId = [SELECT Id FROM Profile WHERE Name = 'Standard Platform User'].Id;
			User userA = RI_TestUtility.createUser('User', 'UserA', profileId);
			userA.Username = userA.Username + 'a';
			userA.Email = userA.Email + 'a';
			userA.Id = null;
			insert userA;

			Account testAccount = RI_TestUtility.createAccount('testAccount');
			insert testAccount;

			VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			testPolicy.OwnerId = userA.Id;
			testPolicy.VRNA__Primary_Producer__c = csrUser.Id;
			insert testPolicy;

			Test.startTest();
			// Execute the batch
			RI_Policy_UpdatePolicyOwner batchInstance = new RI_Policy_UpdatePolicyOwner(new List<Id>{ testPolicy.Id });
			Database.executeBatch(batchInstance);
			Test.stopTest();

			// Verify that the cancellation date was updated correctly
			VRNA__Policy__c updatedPolicy = [
				SELECT Id, OwnerId, VRNA__Primary_Producer__c
				FROM VRNA__Policy__c
				WHERE Id = :testPolicy.Id
			];
			System.assertEquals(
				updatedPolicy.OwnerId,
				updatedPolicy.VRNA__Primary_Producer__c,
				'Success Updating Policy Owner'
			);
		}
	}
}
