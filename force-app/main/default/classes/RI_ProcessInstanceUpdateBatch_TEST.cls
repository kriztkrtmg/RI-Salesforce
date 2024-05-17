@isTest
private class RI_ProcessInstanceUpdateBatch_TEST {
	@isTest
	static void testProcessInstanceUpdate() {
		// Setup test data
		User adminUser = RI_TestUtility.createAdminUser();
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

			System.assert(submitResult.isSuccess(), 'The record should be submitted successfully.');
            
			ProcessInstance processInstance = [
				SELECT Id, Status
				FROM ProcessInstance
				WHERE TargetObjectId = :testPolicy.Id
			];
            
			// Execute the batch job
			Test.startTest();
			RI_ProcessInstanceUpdateBatch batchProcess = new RI_ProcessInstanceUpdateBatch(
				'Approve',
				'Approved by Renegade System.',
				new List<Id>{ processInstance.Id }
			);
			Database.executeBatch(batchProcess);
			Test.stopTest();
            
            ProcessInstance processInstanceAfterExecution = [
				SELECT Status
				FROM ProcessInstance
				WHERE TargetObjectId = :testPolicy.Id
			];
            
            System.assertEquals(
                'Approved',
				processInstanceAfterExecution.Status,
				'Status should be Approved'
			);
		}
	}
}