@isTest
private class RI_ProcessInstanceStepRejectBatch_TEST {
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
			insert testPolicy;

			Approval.ProcessSubmitRequest submitRequest = new Approval.ProcessSubmitRequest();
			submitRequest.setObjectId(testPolicy.Id);
			submitRequest.setProcessDefinitionNameOrId('Policy_Submission_Approval');
			submitRequest.setSubmitterId(adminUser.Id);
			Approval.ProcessResult submitResult = Approval.process(submitRequest);

			System.assert(submitResult.isSuccess(), 'The record should be submitted successfully.');

			// Execute the batch job
			Test.startTest();
			RI_ProcessInstanceStepRejectBatch batchProcess = new RI_ProcessInstanceStepRejectBatch(
				DateTime.now(),
				'Removed'
			);
			Database.executeBatch(batchProcess);

			Test.stopTest();

			List<ProcessInstance> processInstances = [
				SELECT Status
				FROM ProcessInstance
				WHERE TargetObjectId = :testPolicy.Id
			];
			System.assert(
				!processInstances.isEmpty(),
				'There should be at least one ProcessInstance related to the testPolicy record.'
			);
			Boolean isRemoved = false;
			for (ProcessInstance pi : processInstances) {
				if ('Removed'.equals(pi.Status)) {
					isRemoved = true;
					break;
				}
			}
			System.assert(isRemoved, 'The approval request should be removed.');
		}
	}
}
