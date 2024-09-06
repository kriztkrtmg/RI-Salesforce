/**
 * @description       : Trigger Handler Class for Compliance Audit
 * @author            : Ranjan Koirala
 * @last modified on  : 09-06-2024
 **/

@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_Compliance_Audit {
	interface HandleTrigger {
		void handle(Compliance_Audit__c[] history, Compliance_Audit__c[] current);
	}

	// Mapping of trigger events to their respective handler classes
	static Map<String, Type> handlerMap = new Map<String, Type>{ 'AFTER_UPDATE' => AfterUpdate.class };

	public static void execute(Compliance_Audit__c[] history, Compliance_Audit__c[] current) {
		String key =
			(Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
			(Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

		if (handlerMap.containsKey(key)) {
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
		}
	}

	// Handles AFTER_UPDATE event
	public with sharing class AfterUpdate implements HandleTrigger {
		public void handle(Compliance_Audit__c[] history, Compliance_Audit__c[] current) {
			List<Compliance_Audit__c> approvedAudits = new List<Compliance_Audit__c>();
			Map<Id, Compliance_Audit__c> historyMap = new Map<Id, Compliance_Audit__c>(history);

			for (Compliance_Audit__c complianceAudit : current) {
				if (
					complianceAudit.Approval_Status__c != historyMap.get(complianceAudit.Id).Approval_Status__c &&
					complianceAudit.Approval_Status__c == 'Approved'
				) {
					approvedAudits.add(complianceAudit);
				}
			}

			if (!approvedAudits.isEmpty()) {
				List<Compliance_Audit__c> errorFreeComplianceAudits = getErrorFreeComplianceAudits(approvedAudits);
				if (!errorFreeComplianceAudits.isEmpty()) {
					updateSendToProducerCheckOnComplianceAuditTask(errorFreeComplianceAudits);
				}
			}
		}
	}

	// Retrieves compliance audits that are marked "error-free"
	private static List<Compliance_Audit__c> getErrorFreeComplianceAudits(List<Compliance_Audit__c> auditList) {
		Set<Id> complianceAuditIds = new Set<Id>();
		Map<Id, Id> complianceAuditToProcessInstanceMap = new Map<Id, Id>();
		Map<Id, ProcessInstanceStep> processInstanceToProcessInstanceStepMap = new Map<Id, ProcessInstanceStep>();
		List<Compliance_Audit__c> errorFreeComplianceAudits = new List<Compliance_Audit__c>();

		for (Compliance_Audit__c complianceAudit : auditList) {
			complianceAuditIds.add(complianceAudit.Id);
		}

		// Query ProcessInstances related to the audits
		for (ProcessInstance processInstance : [
			SELECT Id, Status, TargetObjectId
			FROM ProcessInstance
			WHERE Status = 'Approved' AND TargetObjectId IN :complianceAuditIds
		]) {
			complianceAuditToProcessInstanceMap.put(processInstance.TargetObjectId, processInstance.Id);
		}

		// Query ProcessInstanceSteps that are approved and contain comments
		for (ProcessInstanceStep processInstanceStep : [
			SELECT ProcessInstanceId, Comments
			FROM ProcessInstanceStep
			WHERE
				ProcessInstanceId IN :complianceAuditToProcessInstanceMap.values()
				AND StepStatus = 'Approved'
				AND Comments != null
		]) {
			processInstanceToProcessInstanceStepMap.put(processInstanceStep.ProcessInstanceId, processInstanceStep);
		}

		// Check for error-free audits
		for (Compliance_Audit__c complianceAudit : auditList) {
			if (
				complianceAuditToProcessInstanceMap.containsKey(complianceAudit.Id) &&
				processInstanceToProcessInstanceStepMap.containsKey(
					complianceAuditToProcessInstanceMap.get(complianceAudit.Id)
				)
			) {
				String comments = processInstanceToProcessInstanceStepMap.get(
						complianceAuditToProcessInstanceMap.get(complianceAudit.Id)
					)
					.Comments;

				// Normalize and check comments for "error-free"
				String normalizedComments = comments.replaceAll('[^a-zA-Z0-9]', '');
				if (normalizedComments.toLowerCase().contains('errorfree')) {
					errorFreeComplianceAudits.add(complianceAudit);
				}
			}
		}

		return errorFreeComplianceAudits;
	}

	// Updates related tasks when audits are error-free
	private static void updateSendToProducerCheckOnComplianceAuditTask(
		List<Compliance_Audit__c> errorFreeComplianceAudits
	) {
		List<Id> relatedPolicies = new List<Id>();
		List<Task> taskToUpdate = new List<Task>();

		for (Compliance_Audit__c complianceAudit : errorFreeComplianceAudits) {
			relatedPolicies.add(complianceAudit.Policy__c);
		}

		// Query tasks related to the error-free audits
		for (Task t : [
			SELECT Id, Send_To_Producer__c
			FROM Task
			WHERE
				WhatId IN :relatedPolicies
				AND Type = 'Internal Audit'
				AND Subject LIKE 'Compliance Audit Task%'
				AND Send_To_Producer__c = TRUE
		]) {
			t.Send_To_Producer__c = false;
			taskToUpdate.add(t);
		}

		// Perform bulk update and handle errors
		if (!taskToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(taskToUpdate, false);
			for (Database.SaveResult result : updateResults) {
				if (!result.isSuccess()) {
					Logger.error('Failed to update record. Errors: ' + result.getErrors());
				}
			}
		}
	}
}
