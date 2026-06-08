/**
 * @description Helper class for Communication Automation dashboard and summary operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationDashboardHelper {
    /**
     * @description Gets summary counts for automation dashboard
     * @return Map<String, Integer> Summary counts for active, inactive, daily, and today
     */
    public static Map<String, Integer> getAutomationSummaryCounts() {
        try {
            if (!Schema.sObjectType.Communication_Automation__c.isAccessible()) {
                return new Map<String, Integer>();
            }
            // Get all automations (excluding Immediate which don't need scheduling)
            List<Communication_Automation__c> automations = [
                SELECT
                    Id,
                    Name,
                    Is_Active__c,
                    Schedule_Frequency__c,
                    Execution_Time__c,
                    Next_Execution_Time__c,
                    Target_Agencies__c,
                    Target_Producers__c,
                    OwnerId,
                    Type__c,
                    Job_Id__c
                FROM Communication_Automation__c
                WHERE Schedule_Frequency__c != 'Immediate'
            ];

            Map<String, Integer> summaryCounts = new Map<String, Integer>();
            Integer activeCount = 0;
            Integer inactiveCount = 0;
            Integer dailyCount = 0;
            Integer todayCount = 0;

            Date today = Date.today();
            for (Communication_Automation__c automation : automations) {
                if (automation.Is_Active__c == true) {
                    activeCount++;
                    switch on automation.Schedule_Frequency__c {
                        when 'Daily' {
                            dailyCount++;
                        }
                    }
                    if (
                        automation.Next_Execution_Time__c != null &&
                        automation.Next_Execution_Time__c.date() == today
                    ) {
                        todayCount++;
                    }
                } else {
                    inactiveCount++;
                }
            }

            summaryCounts.put('active', activeCount);
            summaryCounts.put('inactive', inactiveCount);
            summaryCounts.put('daily', dailyCount);
            summaryCounts.put('today', todayCount);
            return summaryCounts;
        } catch (Exception e) {
            return new Map<String, Integer>();
        }
    }

    /**
     * @description Gets all execution dates for a list of automations by querying actual target
     *              records and calculating when the automation will fire for each
     * @param automationIds List of automation IDs to calculate execution dates for
     * @return Map<String, List<String>> Map of automation ID to list of execution dates (yyyy-MM-dd)
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Map<String, List<String>> getAutomationTargetDates(List<String> automationIds) {
        Map<String, List<String>> targetDates = new Map<String, List<String>>();

        if (automationIds == null || automationIds.isEmpty()) {
            return targetDates;
        }

        List<Communication_Automation__c> automations = [
            SELECT Id, Where_Clause__c, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id IN :automationIds
        ];

        for (Communication_Automation__c automation : automations) {
            try {
                targetDates.put(
                    automation.Id,
                    RI_CommunicationAutomationDateUtils.calculateExecutionDates(
                        automation.Target_Object__c,
                        automation.Where_Clause__c
                    )
                );
            } catch (Exception e) {
                targetDates.put(automation.Id, new List<String>());
            }
        }

        return targetDates;
    }

    /**
     * @description Gets all skipped automation records for multiple automations in a single query
     * @param automations List of automations to get skipped records for
     * @return Map<String, Set<String>> Map of automation ID to set of skipped record IDs
     */
    private static Map<String, Set<String>> getBulkSkippedAutomationRecords(
        List<Communication_Automation__c> automations
    ) {
        Map<String, Set<String>> skippedRecordsByAutomation = new Map<String, Set<String>>();

        if (automations.isEmpty() || !Schema.sObjectType.Skipped_Automation__c.isAccessible()) {
            return skippedRecordsByAutomation;
        }

        // Initialize empty sets for all automations
        Set<String> automationIds = new Set<String>();
        for (Communication_Automation__c automation : automations) {
            automationIds.add(automation.Id);
            skippedRecordsByAutomation.put(automation.Id, new Set<String>());
        }

        // Single query to get all skipped automation records for all automations
        Date currentExecutionDate = Date.today();
        List<Skipped_Automation__c> skippedRecords = [
            SELECT Communication_Automation__c, Target_Record_ID__c
            FROM Skipped_Automation__c
            WHERE
                Communication_Automation__c IN :automationIds
                AND Next_Execution_Date__c >= :currentExecutionDate
                AND Active__c = TRUE
        ];

        // Group skipped records by automation ID
        for (Skipped_Automation__c skipped : skippedRecords) {
            String automationId = skipped.Communication_Automation__c;
            if (skippedRecordsByAutomation.containsKey(automationId)) {
                skippedRecordsByAutomation.get(automationId).add(skipped.Target_Record_ID__c);
            }
        }

        return skippedRecordsByAutomation;
    }

    /**
     * @description Gets record counts for specific automations (for section-based lazy loading)
     * @param automationIds List of automation IDs to get record counts for
     * @return List<RI_CommAutomationWrapperHelper.RecordCountWrapper> List of automation record counts
     */
    public static List<RI_CommAutomationWrapperHelper.RecordCountWrapper> getAutomationRecordCountsForSection(
        List<String> automationIds
    ) {
        try {
            List<RI_CommAutomationWrapperHelper.RecordCountWrapper> automationCounts = new List<RI_CommAutomationWrapperHelper.RecordCountWrapper>();

            if (automationIds == null || automationIds.isEmpty()) {
                return automationCounts;
            }

            // Get automations for the specified IDs.
            // Lifecycle_Stage__c, Period__c, Sub_Menu__c, and Biz_Days_From_Anchor__c are required
            // for RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition to look up the
            // matching Lifecycle_Stage_Mapping__c row and AND-join the anchor-date filter; without
            // them getPopulatedFieldsAsMap returns null and the count silently bypasses biz-days.
            // Catchup_Baseline_Time__c is required for RI_CommunicationAutomationDateUtils.
            // computeLookbackBizDays so the dashboard count includes catch-up window records
            // (matches what the scheduler will fire next — see spec §6.3 dashboard parity).
            List<Communication_Automation__c> automations = [
                SELECT
                    Id,
                    Name,
                    Target_Object__c,
                    Lifecycle_Stage__c,
                    Period__c,
                    Sub_Menu__c,
                    Biz_Days_From_Anchor__c,
                    Schedule_Frequency__c,
                    Catchup_Baseline_Time__c,
                    Where_Clause__c,
                    Is_Active__c,
                    Target_Agencies__c,
                    Target_Producers__c,
                    OwnerId,
                    Owner.Profile.Name,
                    Type__c,
                    Job_Id__c,
                    // Channel children are required so RI_CommAutomationSchedulerHelper
                    // .automationHasEmailOrSmsChild() can tell whether the insured-communication
                    // gate (Automated_Insured_Communication__c / Related_Branch__r
                    // .Insured_Communication__c / CCV_Policy__c) should be applied. Without these
                    // subqueries that helper returns false, appendCommunicationFlags skips the gate,
                    // and the count over-reports records that will never actually send.
                    (SELECT Id FROM Email_Automations__r),
                    (SELECT Id FROM SMS_Automations__r),
                    (SELECT Id FROM Task_Automations__r)
                FROM Communication_Automation__c
                WHERE Id IN :automationIds
            ];

            // Pre-fetch all skipped automation records to avoid individual queries
            Map<String, Set<String>> skippedRecordsByAutomation = getBulkSkippedAutomationRecords(automations);

            for (Communication_Automation__c automation : automations) {
                try {
                    Integer recordCount = RI_CommunicationAutomationDataHelper.getRecordCountForAutomationOptimized(
                        automation,
                        skippedRecordsByAutomation.get(automation.Id)
                    );
                    automationCounts.add(
                        new RI_CommAutomationWrapperHelper.RecordCountWrapper(automation.Id, recordCount)
                    );
                } catch (Exception e) {
                    Logger.error(
                        'Error getting count for automation ' + automation.Name + ' (section): ' + e.getMessage(),
                        e
                    );
                    // Fallback to original method if optimized version fails
                    try {
                        Integer recordCount = RI_CommunicationAutomationDataHelper.getRecordCountForAutomation(
                            automation
                        );
                        automationCounts.add(
                            new RI_CommAutomationWrapperHelper.RecordCountWrapper(automation.Id, recordCount)
                        );
                    } catch (Exception fallbackError) {
                        Logger.error(
                            'Error getting count for automation ' +
                                automation.Name +
                                ' (section fallback): ' +
                                fallbackError.getMessage(),
                            fallbackError
                        );
                        automationCounts.add(new RI_CommAutomationWrapperHelper.RecordCountWrapper(automation.Id, -1)); // -1 indicates error
                    }
                }
            }

            return automationCounts;
        } catch (Exception e) {
            Logger.error('Error getting automation record counts for section: ' + e.getMessage(), e);
            throw new AuraHandledException('Error getting record counts for section: ' + e.getMessage());
        }
    }
}
