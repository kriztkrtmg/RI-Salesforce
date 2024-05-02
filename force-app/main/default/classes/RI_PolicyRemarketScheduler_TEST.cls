@IsTest
public class RI_PolicyRemarketScheduler_TEST {
	@IsTest
	static void testScheduler() {
		// Create test policies for Written_P_and_C and Written_PL record types
		RecordType writtenPCRecordType = [
			SELECT Id
			FROM RecordType
			WHERE DeveloperName = 'Written_P_and_C' AND SObjectType = 'VRNA__Policy__c'
			LIMIT 1
		];
		RecordType writtenPLRecordType = [
			SELECT Id
			FROM RecordType
			WHERE DeveloperName = 'Written_PL' AND SObjectType = 'VRNA__Policy__c'
			LIMIT 1
		];
		User user = RI_TestUtility.createAdminUser();
		user.VRNA__Account_Manager__c = true;
		update user;
		System.runAs(user) {
			Account testAccount = RI_TestUtility.createAccount('Test Account');
			insert testAccount;

			VRNA__Policy__c writtenPCPolicy = RI_TestUtility.createPolicyWithRecordType(
				testAccount.Id,
				RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_COMMERCIAL),
				Date.today(),
				Date.today().addDays(90)
			);
			writtenPCPolicy.VRNA__Policy_Type__c = 'Accident';
			writtenPCPolicy.VRNA__Account_Manager__c = user.Id;
			writtenPCPolicy.Approval_Status__c = 'Submitted';
			writtenPCPolicy.VRNA__Status__c = 'Pending Cancellation';
			writtenPCPolicy.Policy_Term__c = '3';

			VRNA__Policy__c writtenPLPolicy = RI_TestUtility.createPolicyWithRecordType(
				testAccount.Id,
				RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL),
				Date.today(),
				Date.today().addDays(60)
			);
			writtenPLPolicy.VRNA__Account_Manager__c = user.Id;
			writtenPLPolicy.Approval_Status__c = 'Submitted';
			writtenPLPolicy.VRNA__Status__c = 'Pending Cancellation';
			writtenPLPolicy.Policy_Term__c = 'Other';

			VRNA__Policy__c writtenPLPolicy1 = RI_TestUtility.createPolicyWithRecordType(
				testAccount.Id,
				RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL),
				Date.today(),
				Date.today().addDays(60)
			);
			writtenPLPolicy1.VRNA__Account_Manager__c = user.Id;
			writtenPLPolicy1.Approval_Status__c = 'Submitted';
			writtenPLPolicy1.VRNA__Status__c = 'Pending Cancellation';
			writtenPLPolicy1.Policy_Term__c = 'Other';
			writtenPLPolicy1.CCV_Policy__c = true;

			VRNA__Policy__c writtenPLPolicy2 = RI_TestUtility.createPolicyWithRecordType(
				testAccount.Id,
				RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL),
				Date.today(),
				Date.today()
			);
			writtenPLPolicy2.VRNA__Account_Manager__c = user.Id;
			writtenPLPolicy2.Approval_Status__c = 'Submitted';
			writtenPLPolicy2.VRNA__Status__c = 'Pending Cancellation';
			writtenPLPolicy2.Policy_Term__c = 'Other';

			VRNA__Policy__c writtenPLPolicy3 = RI_TestUtility.createPolicyWithRecordType(
				testAccount.Id,
				RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL),
				Date.newInstance(2023, 3, 5),
				Date.newInstance(2023, 9, 1)
			);
			writtenPLPolicy3.VRNA__Account_Manager__c = user.Id;
			writtenPLPolicy3.Approval_Status__c = 'Submitted';
			writtenPLPolicy3.VRNA__Status__c = 'Pending Cancellation';
			writtenPLPolicy3.Policy_Term__c = 'Other';

			VRNA__Policy__c writtenPLPolicy4 = RI_TestUtility.createPolicyWithRecordType(
				testAccount.Id,
				RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL),
				Date.newInstance(2023, 3, 5),
				Date.newInstance(2023, 9, 9)
			);
			writtenPLPolicy4.VRNA__Account_Manager__c = user.Id;
			writtenPLPolicy4.Approval_Status__c = 'Submitted';
			writtenPLPolicy4.VRNA__Status__c = 'Pending Cancellation';
			writtenPLPolicy4.Policy_Term__c = 'Other';

			insert new List<VRNA__Policy__c>{
				writtenPCPolicy,
				writtenPLPolicy,
				writtenPLPolicy1,
				writtenPLPolicy2,
				writtenPLPolicy3,
				writtenPLPolicy4
			};

			// Execute the batch
			Test.startTest();
			RI_PolicyRemarketScheduler policyRemarketBatch = new RI_PolicyRemarketScheduler();
			Database.executeBatch(policyRemarketBatch);
			Test.stopTest();

			// Verify that new policies are created
			Integer newPoliciesCount = [
				SELECT COUNT()
				FROM VRNA__Policy__c
				WHERE RecordType.DeveloperName IN ('Remarket_P_C', 'Remarket_PL')
			];
			System.assertEquals(4, newPoliciesCount, 'Four policies should have been cloned for remarketing.');
			writtenPLPolicy = [SELECT VRNA__Superseded_By__c FROM VRNA__Policy__c WHERE Id = :writtenPLPolicy.Id];
			writtenPCPolicy = [SELECT VRNA__Superseded_By__c FROM VRNA__Policy__c WHERE Id = :writtenPCPolicy.Id];
			VRNA__Policy__c remarketPLPolicy1 = [
				SELECT Id, VRNA__Expiration_Date__c
				FROM VRNA__Policy__c
				WHERE VRNA__Prior_Expired_Policy__c = :writtenPLPolicy3.Id
			];
			VRNA__Policy__c remarketPLPolicy2 = [
				SELECT Id, VRNA__Expiration_Date__c
				FROM VRNA__Policy__c
				WHERE VRNA__Prior_Expired_Policy__c = :writtenPLPolicy4.Id
			];

			System.assertNotEquals(null, writtenPLPolicy.VRNA__Superseded_By__c, 'Superseded field should be updated.');
			System.assertEquals(Date.newInstance(2024, 3, 1), remarketPLPolicy1.VRNA__Expiration_Date__c);
			System.assertEquals(Date.newInstance(2024, 4, 9), remarketPLPolicy2.VRNA__Expiration_Date__c);
		}
	}
}
