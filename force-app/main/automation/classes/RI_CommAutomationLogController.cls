/**
 * @description Controller for Communication Automation log/history operations.
 *              Exposes RI_Log__c–backed history for use in the lifecycle UI and other clients.
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_CommAutomationLogController {
    /**
     * @description Returns recent RI_Log__c entries for a given communication automation,
     *              ordered from newest to oldest. Used by the lifecycle layout to display
     *              execution history (emails, tasks, SMS) for admins and agency managers.
     * @param automationId The automation Id to fetch logs for
     * @param maxRecords Optional maximum number of log rows to return (defaults to 200)
     * @return List<RI_CommAutomationWrapperHelper.AutomationLogEntry> List of log entries
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_CommAutomationWrapperHelper.AutomationLogEntry> getAutomationLogs(
        String automationId,
        Integer maxRecords
    ) {
        List<RI_CommAutomationWrapperHelper.AutomationLogEntry> results = new List<RI_CommAutomationWrapperHelper.AutomationLogEntry>();

        if (String.isBlank(automationId) || !Schema.sObjectType.RI_Log__c.isAccessible()) {
            return results;
        }

        Integer limitSize = (maxRecords != null && maxRecords > 0) ? maxRecords : 200;

        List<RI_Log__c> logs = [
            SELECT
                Id,
                Action__c,
                Status__c,
                Description__c,
                CreatedDate,
                Policy__c,
                Account__c,
                Record_ID__c,
                SObject_Type__c,
                Job_Id__c
            FROM RI_Log__c
            WHERE Communication_Automation__c = :automationId
            ORDER BY Job_Id__c DESC NULLS LAST, CreatedDate DESC
            LIMIT :limitSize
        ];

        for (RI_Log__c log : logs) {
            results.add(new RI_CommAutomationWrapperHelper.AutomationLogEntry(log));
        }

        return results;
    }
}
