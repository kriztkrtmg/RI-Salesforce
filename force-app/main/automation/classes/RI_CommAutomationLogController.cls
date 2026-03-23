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
    @AuraEnabled(cacheable=false)
    public static List<RI_CommAutomationWrapperHelper.AutomationLogEntry> getAutomationLogs(
        String automationId,
        Integer maxRecords
    ) {
        List<RI_CommAutomationWrapperHelper.AutomationLogEntry> results = new List<RI_CommAutomationWrapperHelper.AutomationLogEntry>();

        if (String.isBlank(automationId) || !Schema.sObjectType.RI_Log__c.isAccessible()) {
            return results;
        }

        Integer limitRows = (maxRecords != null && maxRecords > 0) ? Math.min(maxRecords, 500) : 200;
        List<RI_Log__c> logs = [
            SELECT
                Id,
                Action__c,
                Status__c,
                Description__c,
                CreatedDate,
                Policy__c,
                Policy__r.Name,
                Account__c,
                Account__r.Name,
                Record_ID__c,
                SObject_Type__c,
                Job_Id__c
            FROM RI_Log__c
            WHERE Communication_Automation__c = :automationId
            ORDER BY CreatedDate DESC
            LIMIT :limitRows
        ];

        for (RI_Log__c log : logs) {
            results.add(new RI_CommAutomationWrapperHelper.AutomationLogEntry(log));
        }

        return results;
    }

    /**
     * @description Returns the number of distinct execution runs (grouped by Job_Id__c)
     *              for each requested automation. Logs that do not have a Job_Id__c but
     *              exist for an automation are counted as a single run.
     * @param automationIds List of automation Ids to aggregate over
     * @return Map<Id, Integer> mapping automation Id -> number of runs
     */
    @AuraEnabled(cacheable=false)
    @SuppressWarnings('PMD.CyclomaticComplexity')
    public static Map<Id, Integer> getAutomationRunCounts(List<Id> automationIds) {
        Map<Id, Integer> results = new Map<Id, Integer>();

        if (automationIds == null || automationIds.isEmpty() || !Schema.sObjectType.RI_Log__c.isAccessible()) {
            return results;
        }

        List<AggregateResult> aggregates = [
            SELECT Communication_Automation__c automationId, COUNT_DISTINCT(Job_Id__c) runCount, COUNT(Id) totalCount
            FROM RI_Log__c
            WHERE Communication_Automation__c IN :automationIds
            GROUP BY Communication_Automation__c
        ];

        for (AggregateResult ar : aggregates) {
            Id automationId = (Id) ar.get('automationId');
            Integer distinctRuns = (Integer) ar.get('runCount');
            Integer totalLogs = (Integer) ar.get('totalCount');

            Integer effectiveRuns = (distinctRuns != null &&
                distinctRuns > 0)
                ? distinctRuns
                : (totalLogs != null && totalLogs > 0 ? 1 : 0);

            results.put(automationId, effectiveRuns);
        }

        // Ensure automations with no logs are present with count 0
        for (Id automationId : automationIds) {
            if (!results.containsKey(automationId)) {
                results.put(automationId, 0);
            }
        }

        return results;
    }
}
