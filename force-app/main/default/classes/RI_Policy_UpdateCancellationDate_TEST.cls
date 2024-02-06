@isTest
public class RI_Policy_UpdateCancellationDate_TEST {
	@isTest
	static void testBatch() {
		User csrUser = RI_TestUtility.createAdminUser();
		System.runAs(csrUser) {
			// Create some certificates with the required conditions
			Account testAccount = RI_TestUtility.createAccount('testAccount');
			insert testAccount;

			VRNA__Policy__c testPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
			testPolicy.VRNA__Status__c = 'Cancelled';
			testPolicy.VRNA__Agency__c = null;
			testPolicy.VRNA__Branch__c = null;
			insert testPolicy;

			Test.startTest();
			// Execute the batch
			RI_Policy_UpdateCancellationDate batchInstance = new RI_Policy_UpdateCancellationDate(
				new List<Id>{ testPolicy.Id }
			);
			Database.executeBatch(batchInstance);
			Test.stopTest();

			// Verify that the cancellation date was updated correctly
			VRNA__Policy__c updatedPolicy = [
				SELECT Id, VRNA__Cancellation_Date__c, VRNA__Expiration_Date__c
				FROM VRNA__Policy__c
				WHERE Id = :testPolicy.Id
			];
			System.assertEquals(
				updatedPolicy.VRNA__Cancellation_Date__c,
				updatedPolicy.VRNA__Expiration_Date__c,
				'Success Updating Cancellation Date'
			);
		}
	}
}
