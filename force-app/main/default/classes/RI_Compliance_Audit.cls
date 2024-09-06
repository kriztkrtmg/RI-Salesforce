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
			Map<Id, Compliance_Audit__c> approvedAudits = new Map<Id, Compliance_Audit__c>();
			Map<Id, Compliance_Audit__c> historyMap = new Map<Id, Compliance_Audit__c>(history);

			for (Compliance_Audit__c complianceAudit : current) {
				if (
					complianceAudit.Approval_Status__c != historyMap.get(complianceAudit.Id).Approval_Status__c &&
					complianceAudit.Approval_Status__c == 'Approved'
				) {
					approvedAudits.put(complianceAudit.Id, complianceAudit);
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
	public static List<Compliance_Audit__c> getErrorFreeComplianceAudits(Map<Id, Compliance_Audit__c> auditMap) {
		List<Compliance_Audit__c> errorFreeComplianceAudits = new List<Compliance_Audit__c>();

		// Query ProcessInstances and ProcessInstanceSteps in a single loop
		Map<Id, Boolean> complianceAuditErrorFreeMap = new Map<Id, Boolean>();
		for (ProcessInstanceStep step : [
			SELECT ProcessInstanceId, Comments, ProcessInstance.TargetObjectId
			FROM ProcessInstanceStep
			WHERE
				ProcessInstance.TargetObjectId IN :auditMap.keySet()
				AND ProcessInstance.Status = 'Approved'
				AND StepStatus = 'Approved'
				AND Comments != NULL
		]) {
			String normalizedComments = step.Comments.replaceAll('[^a-zA-Z0-9]', '').toLowerCase();

			if (normalizedComments.contains('errorfree')) {
				complianceAuditErrorFreeMap.put(step.ProcessInstance.TargetObjectId, true);
			}
		}

		// Identify error-free audits directly from the map
		for (Id auditId : complianceAuditErrorFreeMap.keySet()) {
			if (complianceAuditErrorFreeMap.get(auditId)) {
				errorFreeComplianceAudits.add(auditMap.get(auditId));
			}
		}

		return errorFreeComplianceAudits;
	}

	// Updates related tasks when audits are error-free
	public static void updateSendToProducerCheckOnComplianceAuditTask(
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
