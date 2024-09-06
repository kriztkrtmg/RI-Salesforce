/**
 * @description       : Test Class for RI_Compliance_Audit trigger handler
 * @author            : Ranjan Koirala
 * @last modified on  : 09-06-2024
 **/

@isTest
private class RI_Compliance_Audit_TEST {
	// Create Admin User
	private static User adminUser = RI_TestUtility.createAdminUser();

	@isTest
	static void testGetErrorFreeComplianceAudits() {
		System.runAs(adminUser) {
			Account testAccount;
			VRNA__Policy__c testPolicy;

			testAccount = RI_TestUtility.createAccount('Test Account');
			testAccount.VRNA__Email__c = 'account.testb@yopmail.com';
			testAccount.Phone = '9997775555';
			testAccount.Id = null;
			insert testAccount;

			testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
			insert testPolicy;

			// Create Compliance_Audit__c record
			Map<Id, Compliance_Audit__c> complianceAuditMap = new Map<Id, Compliance_Audit__c>();
			Compliance_Audit__c complianceAudit = new Compliance_Audit__c(
				Name = 'Compliance Audit Test',
				OwnerId = adminUser.Id,
				Policy__c = testPolicy.Id
			);
			insert complianceAudit;
			complianceAuditMap.put(complianceAudit.Id, complianceAudit);

			List<Id> nextApproverIds = new List<Id>{ adminUser.Id };
			Approval.ProcessSubmitRequest submitRequest = new Approval.ProcessSubmitRequest();
			submitRequest.setObjectId(complianceAudit.Id);
			submitRequest.setProcessDefinitionNameOrId('Compliance_Audit_Request_Approval');
			submitRequest.setSubmitterId(adminUser.Id);
			submitRequest.setNextApproverIds(nextApproverIds);
			Approval.ProcessResult submitResult = Approval.process(submitRequest);

			Id processInstanceId = [SELECT Id FROM ProcessInstance WHERE TargetObjectId = :complianceAudit.Id LIMIT 1]
			.Id;

			ProcessInstanceWorkitem workitem = [
				SELECT Id, ProcessInstanceId
				FROM ProcessInstanceWorkitem
				WHERE
					ProcessInstance.Status = 'Pending'
					AND ProcessInstanceId = :processInstanceId
					AND ActorId = :adminUser.Id
				LIMIT 1
			][0];

			Approval.ProcessWorkitemRequest approveRequest = new Approval.ProcessWorkitemRequest();
			approveRequest.setComments('Error Free Compliance Audit');
			approveRequest.setAction('Approve');
			approveRequest.setWorkitemId(workitem.Id);
			Approval.ProcessResult approveResult = Approval.process(approveRequest);

			Test.startTest();
			List<Compliance_Audit__c> errorFreeAudits = RI_Compliance_Audit.getErrorFreeComplianceAudits(
				complianceAuditMap
			);
			Test.stopTest();

			// Assert that the audit has been found as error-free
			System.assertEquals(1, errorFreeAudits.size(), 'Expected 1 error-free audit');
			System.assertEquals(complianceAudit.Id, errorFreeAudits[0].Id, 'Expected audit Id to match');
		}
	}
	@isTest
	static void testUpdateSendToProducerCheckOnComplianceAuditTask() {
		System.runAs(adminUser) {
			Account testAccountNew;
			VRNA__Policy__c testPolicyNew;

			testAccountNew = RI_TestUtility.createAccount('Test Account New');
			testAccountNew.VRNA__Email__c = 'account.test.newb@yopmail.com';
			testAccountNew.Phone = '9997773333';
			testAccountNew.Id = null;
			insert testAccountNew;

			testPolicyNew = RI_TestUtility.createPolicy(testAccountNew.Id, null, false);
			insert testPolicyNew;

			// Create Compliance_Audit__c record related to the policy
			Compliance_Audit__c complianceAudit = new Compliance_Audit__c(
				Name = 'Compliance Audit Test',
				OwnerId = adminUser.Id,
				Approval_Status__c = 'Approved',
				Policy__c = testPolicyNew.Id
			);
			insert complianceAudit;

			// Create Task record related to the policy and compliance audit
			Task taskToUpdate = new Task(
				WhatId = testPolicyNew.Id,
				Type = 'Internal Audit',
				Subject = 'Compliance Audit Task - Test',
				Send_To_Producer__c = true
			);
			insert taskToUpdate;

			Test.startTest();
			RI_Compliance_Audit.updateSendToProducerCheckOnComplianceAuditTask(
				new List<Compliance_Audit__c>{ complianceAudit }
			);
			Test.stopTest();

			// Query updated task
			Task updatedTask = [
				SELECT Id, Send_To_Producer__c
				FROM Task
				WHERE Id = :taskToUpdate.Id
			];

			// Assert that the task has been updated
			System.assertEquals(false, updatedTask.Send_To_Producer__c, 'Task not updated');
		}
	}
}
