@IsTest
public class RI_Policy_UpdateStatusScheduler_TEST {
	@IsTest
	public static void updateStatus() {
		String statusBefore;
		String statusAfter;

		User adminUser = RI_TestUtility.createAdminUser();
		adminUser.VRNA__Account_Manager__c = true;
		adminUser.VRNA__Producer__c = true;
		update adminUser;

		System.runAs(adminUser) {
			statusBefore = 'Non-Renewed';
			statusAfter = 'Pending Cancellation';

			Account testAccount = RI_TestUtility.createAccount('Rengade Test Account');
			insert testAccount;

            VRNA__Policy__c writtenPLPolicy = RI_TestUtility.createPolicyWithRecordType(testAccount.Id, RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL), Date.today(), Date.today().addDays(35));
            writtenPLPolicy.VRNA__Account_Manager__c = adminUser.Id;
            writtenPLPolicy.Approval_Status__c = 'Submitted';
            writtenPLPolicy.VRNA__Status__c = statusBefore;
            writtenPLPolicy.Signed_Application_provided__c = 'Yes';

			insert writtenPLPolicy;

			VRNA__Policy__c newWrittenPLPolicy = RI_TestUtility.createPolicyWithRecordType(testAccount.Id, RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL), Date.today(), Date.today().addDays(35));
            newWrittenPLPolicy.VRNA__Account_Manager__c = adminUser.Id;
            newWrittenPLPolicy.Approval_Status__c = 'Submitted';
            newWrittenPLPolicy.VRNA__Status__c = statusAfter;
            newWrittenPLPolicy.Signed_Application_provided__c = 'Yes';

			insert newWrittenPLPolicy;

			Test.startTest();
			RI_Policy_UpdateStatusScheduler batchInstance = new RI_Policy_UpdateStatusScheduler(
				statusBefore,
				statusAfter
			);
			Database.executeBatch(batchInstance);
			Test.stopTest();

			// Verify that the status was updated correctly
			VRNA__Policy__c updatedPolicy = [
				SELECT Id, VRNA__Status__c
				FROM VRNA__Policy__c
				WHERE Id = :writtenPLPolicy.Id
			];
			System.assertEquals(
				statusAfter,
				updatedPolicy.VRNA__Status__c,
				'Policy Status Did Not Update to New Status'
			);
		}
	}
}