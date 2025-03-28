@isTest
public class RI_Policy_RemoveLostReason_TEST {
	@isTest
	static void testBatch() {
		User adminUser = RI_TestUtility.createAdminUser();
		adminUser.VRNA__Account_Manager__c = true;
		adminUser.VRNA__Producer__c = true;
		update adminUser;

		System.runAs(adminUser) {
			// Test Data Preparation
			Account testAccount = RI_TestUtility.createAccount('Test Account');
			testAccount.Agency__c = null;
			testAccount.Branch__c = null;
			insert testAccount;

			VRNA__Policy__c testPolicy = RI_TestUtility.createPolicyWithRecordType(
				testAccount.Id,
				RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL),
				Date.today(),
				Date.today().addDays(90)
			);
			testPolicy.VRNA__Account_Manager__c = adminUser.Id;
			testPolicy.VRNA__Primary_Producer__c = adminUser.Id;
			testPolicy.VRNA__Status__c = 'Non-Renewed';
			testPolicy.Approval_Status__c = 'Submitted';
			testPolicy.Signed_Application_provided__c = 'Yes';
			testPolicy.Lost_Reason__c = 'Unhappy with Agent';
			testPolicy.Detailed_Lost_Reason__c = 'Unhappy with Agent Detailed Reason';
			insert testPolicy;

			VRNA__Change_Request_Endorsement__c testPolicyChange = new VRNA__Change_Request_Endorsement__c(
				VRNA__Policy__c = testPolicy.Id,
				VRNA__Type__c = 'Reinstatement',
				VRNA__Endorsement_Effective_Date__c = System.today(),
				VRNA__Status__c = 'Finished',
				VRNA__Description__c = 'Test PCH',
				VRNA__Is_Pushed__c = true
			);
			insert testPolicyChange;

			// Test Execution
			Test.startTest();
			RI_Policy_RemoveLostReason batchInstance = new RI_Policy_RemoveLostReason();
			Database.executeBatch(batchInstance);
			Test.stopTest();

			// Assertion for case 1
			VRNA__Policy__c updatedPolicy = [
				SELECT Id, Lost_Reason__c, Detailed_Lost_Reason__c
				FROM VRNA__Policy__c
				WHERE Id = :testPolicy.Id
			];
			System.assertEquals(updatedPolicy.Lost_Reason__c, null, 'Lost Reason Should Be Empty.');
			System.assertEquals(updatedPolicy.Detailed_Lost_Reason__c, null, 'Detailed Lost Reason Should Be Empty.');
		}
	}
}
