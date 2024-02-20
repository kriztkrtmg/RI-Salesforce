@isTest
private class RI_ProcessInstanceUpdateBatch_TEST {
	@isTest
	static void testProcessInstanceStepRejection() {
		// Setup test data
		User adminUser = RI_TestUtility.createAdminUser();
		adminUser.FirstName = 'Renegade';
		adminUser.LastName = 'System';
		adminUser.VRNA__Account_Manager__c = true;
		adminUser.VRNA__Producer__c = true;
		update adminUser;
		System.runAs(adminUser) {
			Account testAccount = RI_TestUtility.createAccount('testAccount');
			insert testAccount;

			VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			testPolicy.VRNA__Account_Manager__c = adminUser.Id;
			testPolicy.OwnerId = adminUser.Id;
			testPolicy.Id = null;
			insert testPolicy;

			Approval.ProcessSubmitRequest submitRequest = new Approval.ProcessSubmitRequest();
			submitRequest.setObjectId(testPolicy.Id);
			submitRequest.setProcessDefinitionNameOrId('Policy_Submission_Approval');
			submitRequest.setSubmitterId(adminUser.Id);
			Approval.ProcessResult submitResult = Approval.process(submitRequest);

			VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			testPolicy1.VRNA__Account_Manager__c = adminUser.Id;
			testPolicy1.OwnerId = adminUser.Id;
			testPolicy1.Id = null;
			insert testPolicy1;

			Approval.ProcessSubmitRequest submitRequest1 = new Approval.ProcessSubmitRequest();
			submitRequest1.setObjectId(testPolicy1.Id);
			submitRequest1.setProcessDefinitionNameOrId('Policy_Submission_Approval');
			submitRequest1.setSubmitterId(adminUser.Id);
			Approval.ProcessResult submitResult1 = Approval.process(submitRequest1);

			System.assert(submitResult.isSuccess(), 'The record should be submitted successfully.');

			System.assert(submitResult1.isSuccess(), 'The record should be submitted successfully.');

			List<ProcessInstance> processInstances1 = [
				SELECT Id, Status
				FROM ProcessInstance
				WHERE TargetObjectId = :testPolicy1.Id
			];

			// Execute the batch job
			Test.startTest();
			RI_ProcessInstanceUpdateBatch batchProcess = new RI_ProcessInstanceUpdateBatch(
				Date.today(),
				'Approve',
				'Approved by Renegade System.',
				new List<String>{ processInstances1[0].Id }
			);
			Database.executeBatch(batchProcess);

			Test.stopTest();

			List<ProcessInstance> processInstances2 = [
				SELECT Status
				FROM ProcessInstance
				WHERE TargetObjectId = :testPolicy.Id
			];
			System.assert(
				!processInstances2.isEmpty(),
				'There should be at least one ProcessInstance related to the testPolicy record.'
			);
			Boolean isApproved = false;

			for (ProcessInstance pi : processInstances2) {
				if ('Approved'.equals(pi.Status)) {
					isApproved = true;
					break;
				}
			}
			System.assert(isApproved, 'The approval request should be approved.');
		}
	}
}
