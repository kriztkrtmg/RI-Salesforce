@isTest
public class RI_Policy_UpdateExpirationDate_TEST {
	@isTest
	static void testBatch() {
		User csrUser = RI_TestUtility.createAdminUser();
		System.runAs(csrUser) {
			Account testAccount = RI_TestUtility.createAccount('testAccount');
			insert testAccount;

			VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			insert testPolicy;

			Test.startTest();
			// Execute the batch
			RI_Policy_UpdateExpirationDate batchInstance = new RI_Policy_UpdateExpirationDate(
				new Map<Id, String>{ testPolicy.Id => '2025-02-05' }
			);
			Database.executeBatch(batchInstance);
			Test.stopTest();

			// Verify that the Expiration date was updated correctly
			VRNA__Policy__c updatedPolicy = [
				SELECT Id, VRNA__Expiration_Date__c
				FROM VRNA__Policy__c
				WHERE Id = :testPolicy.Id
			];
			String dateString = '2025-02-05';
			Date expirationDate = Date.valueOf(dateString);
			System.assertEquals(
				updatedPolicy.VRNA__Expiration_Date__c,
				expirationDate,
				'Success Updating Expiration Date'
			);
		}
	}
}
