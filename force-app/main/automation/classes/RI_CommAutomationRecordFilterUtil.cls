/**
 * @description Utility for applying skipped record, producer eligibility, and user activation filters
 *              Shared by record-count and record-list helpers to reduce duplication.
 */
public with sharing class RI_CommAutomationRecordFilterUtil {
    /**
     * @description Applies skipped-record, producer-eligibility, and user-activation filters in the standard order.
     * @param automation The automation driving the filters. Must include Owner.Profile.Name if admin detection is required.
     * @param baseRecords Records retrieved from the automation query.
     * @param skipProducerFilter Whether to skip producer eligibility filtering (e.g., admin viewers).
     * @param bypassUserFilter Whether to bypass user activation filtering (e.g., admin viewers).
     * @return Filtered list of records ready for display or counting.
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static List<sObject> applyFilters(
        Communication_Automation__c automation,
        List<sObject> baseRecords,
        Boolean skipProducerFilter,
        Boolean bypassUserFilter
    ) {
        if (automation == null || baseRecords == null || baseRecords.isEmpty()) {
            return new List<sObject>();
        }

        // Step 1: filter skipped automation records (date-based)
        List<sObject> scopedRecords = applySkippedRecordFilter(automation, baseRecords);

        // Step 1b: filter records already successfully processed in current period (RI_Log__c).
        // Shared with scheduler runtime — see RI_CommAutomationProcessedFilter for period semantics.
        scopedRecords = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(automation, scopedRecords);

        // Step 2: optionally filter by producer eligibility
        scopedRecords = applyProducerFilter(automation, scopedRecords, skipProducerFilter);

        // Step 3: optionally filter by user activations
        scopedRecords = applyUserActivationFilter(automation, scopedRecords, bypassUserFilter);

        return scopedRecords;
    }

    private static List<sObject> applySkippedRecordFilter(
        Communication_Automation__c automation,
        List<sObject> baseRecords
    ) {
        if (automation.Id == null) {
            return baseRecords;
        }

        try {
            Date currentExecutionDate = Date.today();
            return RI_SkippedAutomationHandler.filterSkippedRecordsOptimized(
                automation.Id,
                baseRecords,
                currentExecutionDate
            );
        } catch (Exception e) {
            Logger.error('Error applying skipped record filter: ' + e.getMessage(), e);
            return baseRecords;
        }
    }

    private static List<sObject> applyProducerFilter(
        Communication_Automation__c automation,
        List<sObject> records,
        Boolean skipProducerFilter
    ) {
        if (skipProducerFilter || records.isEmpty()) {
            return records;
        }

        return RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility(
            records,
            automation.Target_Object__c
        );
    }

    private static List<sObject> applyUserActivationFilter(
        Communication_Automation__c automation,
        List<sObject> records,
        Boolean bypassUserFilter
    ) {
        if (records.isEmpty()) {
            return records;
        }

        if (bypassUserFilter) {
            return records;
        }

        return RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(records, automation);
    }
}
