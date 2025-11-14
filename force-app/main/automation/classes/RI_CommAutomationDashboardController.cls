/**
 * @description Dashboard controller for Communication Automation operations
 *              Handles dashboard-related operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationDashboardController {
    /**
     * @description Gets record counts for specific automations (for section-based lazy loading)
     * @param automationIds List of automation IDs to get record counts for
     * @return List<RI_CommAutomationWrapperHelper.RecordCountWrapper> List of automation record counts
     */
    @AuraEnabled
    public static List<RI_CommAutomationWrapperHelper.RecordCountWrapper> getAutomationRecordCountsForSection(
        List<String> automationIds
    ) {
        return RI_CommAutomationDashboardHelper.getAutomationRecordCountsForSection(automationIds);
    }

    /**
     * @description Gets summary counts for automation dashboard
     * @return Map<String, Integer> Summary counts for active, inactive, daily, and today
     */
    @AuraEnabled
    public static Map<String, Integer> getAutomationSummaryCounts() {
        return RI_CommAutomationDashboardHelper.getAutomationSummaryCounts();
    }

    /**
     * @description Gets skipped automation records for a specific automation
     * @param automationId The ID of the communication automation
     * @param startDateStr Start date for filtering (optional)
     * @param endDateStr End date for filtering (optional)
     * @return List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> List of skipped automation records
     */
    @AuraEnabled
    public static List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> getSkippedAutomationRecords(
        String automationId,
        String startDateStr,
        String endDateStr
    ) {
        return RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(automationId, startDateStr, endDateStr);
    }

    /**
     * @description Returns up to maxRecords records for the given automation using its target object and where clause
     * @param automationId The automation ID
     * @param maxRecords Optional max number of records to return (defaults to 200)
     * @return List<RI_CommAutomationWrapperHelper.AutomationListRecord> List of automation records
     */
    @AuraEnabled
    public static List<RI_CommAutomationWrapperHelper.AutomationListRecord> getAutomationRecords(
        String automationId,
        Integer maxRecords
    ) {
        return RI_CommAutomationRecordsHelper.getAutomationRecords(automationId, maxRecords);
    }

    /**
     * @description Returns up to maxRecords records for the given target object and where clause (for condition validation)
     * @param targetObject The target object API name (e.g., VRNA__Policy__c)
     * @param whereClause The where clause to filter records (without the WHERE keyword)
     * @param maxRecords Optional max number of records to return (defaults to 200)
     * @param targetAgencies Comma-separated agency names for filtering
     * @param targetProducers Comma-separated producer IDs for filtering
     * @param ownerId Owner ID for default producer filtering
     * @return List<RI_CommAutomationWrapperHelper.AutomationListRecord> List of matching records
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static List<RI_CommAutomationWrapperHelper.AutomationListRecord> getAutomationRecordsForValidation(
        String targetObject,
        String whereClause,
        Integer maxRecords,
        String targetAgencies,
        String targetProducers,
        Id ownerId
    ) {
        return RI_CommAutomationRecordsHelper.getAutomationRecords(
            targetObject,
            whereClause,
            maxRecords,
            targetAgencies,
            targetProducers,
            ownerId
        );
    }

    /**
     * @description Gets the name of a record by its ID
     * @param recordId The ID of the record
     * @param targetObject The target object type
     * @return String The name of the record
     */
    @AuraEnabled
    public static String getRecordName(String recordId, String targetObject) {
        return RI_CommunicationAutomationRecordHelper.getRecordName(recordId, targetObject);
    }
}
