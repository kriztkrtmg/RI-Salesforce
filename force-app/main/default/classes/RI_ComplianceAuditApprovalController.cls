/**
 * @description       : Controller for Compliance Audit Approval
 * @group             : Compliance Audit Approval
 */
public with sharing class RI_ComplianceAuditApprovalController {
    /**
     * @description Get the compliance audit record id from the compliance audit task id
     * @param complianceAuditTaskId The id of the compliance audit task
     * @return The id of the compliance audit record
     */
    @AuraEnabled(cacheable=true)
    public static String getComplianceAuditRecordId(String complianceAuditTaskId) {
        try {
            String policyId = getPolicyIdFromComplianceAuditTask(complianceAuditTaskId);
            return getComplianceAuditIdFromPolicy(policyId);
        } catch (Exception e) {
            Logger.error('Error getting compliance audit record id: ' + e.getMessage());
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Get the policy id from the compliance audit task id
     * @param complianceAuditTaskId The id of the compliance audit task
     * @return The id of the policy
     */
    private static String getPolicyIdFromComplianceAuditTask(String complianceAuditTaskId) {
        if (!Schema.sObjectType.Task.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Task records');
        }
        Task task = [SELECT Id, WhatId FROM Task WHERE Id = :complianceAuditTaskId LIMIT 1];
        return task.WhatId;
    }

    /**
     * @description Get the compliance audit id from the policy id
     * @param policyId The id of the policy
     * @return The id of the compliance audit
     */
    private static String getComplianceAuditIdFromPolicy(String policyId) {
        if (!Schema.sObjectType.Task.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Task records');
        }
        List<Task> tasks = [
            SELECT Id, Compliance_Audit__c
            FROM Task
            WHERE WhatId = :policyId AND Task_Category__c = 'Audit Request Task' AND Compliance_Audit__c != NULL
            LIMIT 1
        ];
        if (tasks.isEmpty()) {
            return null;
        }
        return tasks[0].Compliance_Audit__c;
    }

    /**
     * @description Check if the compliance audit record has a process instance work item
     * @param complianceAuditRecordId The id of the compliance audit record
     * @return True if the compliance audit record has a process instance work item, false otherwise
     */
    @AuraEnabled(cacheable=true)
    public static Boolean hasProcessInstanceWorkItem(String complianceAuditRecordId) {
        try {
            String processInstanceId = getProcessInstanceId(complianceAuditRecordId);
            return hasActiveWorkItem(processInstanceId);
        } catch (Exception e) {
            Logger.error('Error getting process instance work item: ' + e.getMessage());
            Logger.saveLog();
            return false;
        }
    }

    /**
     * @description Get the process instance id from the compliance audit id
     * @param complianceAuditId The id of the compliance audit
     * @return The id of the process instance
     */
    private static String getProcessInstanceId(String complianceAuditId) {
        if (!Schema.sObjectType.ProcessInstance.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access ProcessInstance records');
        }
        return [
            SELECT Id
            FROM ProcessInstance
            WHERE TargetObjectId = :complianceAuditId
            ORDER BY CreatedDate DESC
            LIMIT 1
        ]
        .Id;
    }

    /**
     * @description Check if the process instance has an active work item
     * @param processInstanceId The id of the process instance
     * @return True if the process instance has an active work item, false otherwise
     */
    private static Boolean hasActiveWorkItem(Id processInstanceId) {
        if (!Schema.sObjectType.ProcessInstanceWorkitem.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access ProcessInstanceWorkitem records');
        }
        List<ProcessInstanceWorkitem> activeWorkItems = [
            SELECT Id
            FROM ProcessInstanceWorkitem
            WHERE ProcessInstanceId = :processInstanceId
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        if (activeWorkItems.isEmpty()) {
            return false;
        }
        return true;
    }
}
