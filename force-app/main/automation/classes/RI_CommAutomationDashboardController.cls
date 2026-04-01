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
     * @description Gets target dates for automations based on their where clause date expressions
     * @param automationIds List of automation IDs to calculate target dates for
     * @return Map<String, String> Map of automation ID to target date in ISO format (yyyy-MM-dd)
     */
    @AuraEnabled
    public static Map<String, List<String>> getAutomationTargetDates(List<String> automationIds) {
        try {
            return RI_CommAutomationDashboardHelper.getAutomationTargetDates(automationIds);
        } catch (Exception e) {
            return new Map<String, List<String>>();
        }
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
     * @description Returns a single sample record Id for the given automation (used for previews).
     *              Applies the same filters as the lifecycle record list so previews match what
     *              the automation will actually run on.
     * @param automationId The automation ID
     * @return Id The first matching record Id, or null if none are found
     */
    @AuraEnabled(cacheable=true)
    public static Id getSampleRecordIdForAutomation(String automationId) {
        List<RI_CommAutomationWrapperHelper.AutomationListRecord> records = RI_CommAutomationRecordsHelper.getAutomationRecords(
            automationId,
            1
        );
        if (records == null || records.isEmpty()) {
            return null;
        }
        String idStr = records[0].id;
        return String.isBlank(idStr) ? null : (Id) idStr;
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
     * @description Returns a single sample record Id for a not-yet-saved automation definition,
     *              based on target object, where clause, and targeting fields. Uses the same
     *              query as the condition-validation record list (with communication flags;
     *              no user activation filter for unsaved automations).
     * @param targetObject The target object API name
     * @param whereClause The automation where clause
     * @param targetAgencies Comma-separated agency names
     * @param targetProducers Comma-separated producer Ids
     * @param ownerId Owner Id used for default producer filter
     * @return Id The first matching record Id, or null if none are found
     */
    @AuraEnabled(cacheable=true)
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static Id getSampleRecordIdForCondition(
        String targetObject,
        String whereClause,
        String targetAgencies,
        String targetProducers,
        Id ownerId
    ) {
        List<RI_CommAutomationWrapperHelper.AutomationListRecord> records = RI_CommAutomationRecordsHelper.getAutomationRecords(
            targetObject,
            whereClause,
            1,
            targetAgencies,
            targetProducers,
            ownerId
        );
        if (records == null || records.isEmpty()) {
            return null;
        }
        String idStr = records[0].id;
        return String.isBlank(idStr) ? null : (Id) idStr;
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
