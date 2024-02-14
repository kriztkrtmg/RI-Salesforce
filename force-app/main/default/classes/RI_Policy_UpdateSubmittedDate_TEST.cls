@isTest
public class RI_Policy_UpdateSubmittedDate_TEST {
	@isTest
	static void testBatch() {
		User csrUser = RI_TestUtility.createAdminUser();
		System.runAs(csrUser) {
			Account testAccount = RI_TestUtility.createAccount('testAccount');
			insert testAccount;

			VRNA__Policy__c testPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
			testPolicy.Migration_Source__c = 'EPIC';
			testPolicy.Approval_Status__c = null;
			testPolicy.Submitted_Date__c = null;
			testPolicy.VRNA__Superseded_By__c = null;
			testPolicy.VRNA__Agency__c = null;
			testPolicy.VRNA__Branch__c = null;
			insert testPolicy;

			Test.startTest();
			// Execute the batch
			RI_Policy_UpdateSubmittedDate batchInstance = new RI_Policy_UpdateSubmittedDate('2025-02-14');
			Database.executeBatch(batchInstance);
			Test.stopTest();

			// Verify that the Expiration date was updated correctly
			VRNA__Policy__c updatedPolicy = [
				SELECT Id, Approval_Status__c, Submitted_Date__c, VRNA__Effective_Date__c
				FROM VRNA__Policy__c
				WHERE Id = :testPolicy.Id
			];
			System.assertEquals(updatedPolicy.Approval_Status__c, 'Submitted', 'Success Updating Approval Status');
			System.assertEquals(
				updatedPolicy.Submitted_Date__c,
				updatedPolicy.VRNA__Effective_Date__c,
				'Success Updating Submitted Date'
			);
		}
	}
}
