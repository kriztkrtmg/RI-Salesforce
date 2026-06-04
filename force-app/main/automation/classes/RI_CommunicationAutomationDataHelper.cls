/**
 * @description Helper class for Communication Automation data processing and record counting
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_CommunicationAutomationDataHelper {
    /**
     * @description Updates related automation records
     * @param automationId The automation ID
     * @param automationData The automation data
     * @date 2025
     */
    public static void updateRelatedAutomations(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        try {
            if (
                !Schema.sObjectType.Email_Automation__c.isAccessible() ||
                !Schema.sObjectType.SMS_Automation__c.isAccessible() ||
                !Schema.sObjectType.Task_Automation__c.isAccessible()
            ) {
                return;
            }

            // Update each automation type separately
            RI_CommEmailAutomations.updateEmailAutomations(automationId, automationData);
            RI_CommSMSAutomations.updateSMSAutomations(automationId, automationData);
            RI_CommTaskAutomations.updateTaskAutomations(automationId, automationData);
        } catch (Exception e) {
            Logger.error('Error updating related automations: ' + e.getMessage(), e);
            return;
        }
    }

    /**
     * @description Gets the record count for an automation
     * @param automation The automation record
     * @return Integer The record count
     */
    public static Integer getRecordCountForAutomation(Communication_Automation__c automation) {
        try {
            List<SObject> allRecords = buildRecordsQueryForAutomation(automation);

            // For lifecycle record counts we do not apply producer-eligibility filtering.
            // User activation filtering should ALWAYS be applied so counts respect
            // which producers/users have actually subscribed to the automation.
            Boolean skipProducerFilter = true;
            Boolean bypassUserFilter = false;

            List<SObject> userFilteredRecords = RI_CommAutomationRecordFilterUtil.applyFilters(
                automation,
                allRecords,
                skipProducerFilter,
                bypassUserFilter
            );

            Integer recordCount = userFilteredRecords.size();

            return recordCount;
        } catch (Exception e) {
            throw e;
        }
    }

    /**
     * @description Gets the record count for an automation using pre-fetched skipped records (optimized version)
     * @param automation The automation record
     * @param skippedRecordIds Pre-fetched set of skipped record IDs for this automation
     * @return Integer The record count
     */
    public static Integer getRecordCountForAutomationOptimized(
        Communication_Automation__c automation,
        Set<String> skippedRecordIds
    ) {
        try {
            List<SObject> allRecords = buildRecordsQueryForAutomation(automation);

            // For lifecycle record counts we do not apply producer-eligibility filtering.
            // User activation filtering should ALWAYS be applied so counts respect
            // which producers/users have actually subscribed to the automation.
            Boolean skipProducerFilter = true;
            Boolean bypassUserFilter = false;

            List<SObject> userFilteredRecords = RI_CommAutomationRecordFilterUtil.applyFilters(
                automation,
                allRecords,
                skipProducerFilter,
                bypassUserFilter
            );

            Integer recordCount = userFilteredRecords.size();

            return recordCount;
        } catch (Exception e) {
            throw e;
        }
    }

    /**
     * @description Builds and executes the query to get records for an automation
     * @param automation The automation record
     * @return List<SObject> The queried records
     */
    public static List<SObject> buildRecordsQueryForAutomation(Communication_Automation__c automation) {
        String recordsQuery = buildRecordsSoqlForAutomation(automation);
        return Database.query(recordsQuery);
    }

    /**
     * @description Builds the SOQL string used by buildRecordsQueryForAutomation. Extracted so
     *              dashboard parity tests (Task 10 of catch-up window plan) can assert the SELECT
     *              shape directly. Visible for test only — production callers should continue to
     *              use buildRecordsQueryForAutomation, which executes the query.
     * @param automation The automation record
     * @return String The assembled SOQL query
     */
    @TestVisible
    private static String buildRecordsSoqlForAutomation(Communication_Automation__c automation) {
        String targetObject = automation.Target_Object__c;
        String whereClause = automation.Where_Clause__c;

        // Append biz-days anchor condition (resolved against Lifecycle_Stage_Mapping__c).
        // MUST happen before processDynamicDates so the appended TODAY_BIZ_DAYS_*_N literal
        // gets resolved. Shared helper with the scheduler so dashboard counts match runtime.
        whereClause = RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition(whereClause, automation);

        // Process dynamic date replacements
        whereClause = RI_CommunicationAutomationUtils.processDynamicDates(whereClause);

        // Apply agency/producer targeting filters
        whereClause = RI_CommAutomationEligibilityHelper.applyAgencyProducerFilters(whereClause, automation);

        // Apply communication flags so lifecycle counts and record lists match what will actually run
        // (Automated_Insured_Communication__c, Related_Branch__r.Insured_Communication__c, CCV_Policy__c, etc.)
        // Task-only automations skip these gates — insured-comm opt-in only applies to Email/SMS.
        Boolean hasEmailOrSmsForFlags = RI_CommAutomationSchedulerHelper.automationHasEmailOrSmsChild(automation);
        whereClause = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(
            whereClause,
            targetObject,
            hasEmailOrSmsForFlags
        );

        // Build the count query
        String countQuery = 'SELECT COUNT() FROM ' + targetObject;

        List<String> conditions = new List<String>();

        // Add the combined where clause (condition + targeting + communication flags)
        if (String.isNotBlank(whereClause)) {
            conditions.add('(' + whereClause + ')');
        }

        if (!conditions.isEmpty()) {
            countQuery += ' WHERE ' + String.join(conditions, ' AND ');
        }

        // Get the actual records to filter out skipped ones
        // Include fields needed for producer eligibility and agency filtering
        String selectFields = 'SELECT Id';
        if (targetObject == 'VRNA__Policy__c') {
            selectFields += ', VRNA__House__c, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, VRNA__Agency__c';
        } else if (targetObject == 'Account') {
            selectFields += ', VRNA__Primary_Producer__c, Agency__c, OwnerId';
        } else if (targetObject == 'VRNA__Change_Request_Endorsement__c') {
            selectFields += ', VRNA__Policy__c';
        }

        // Include the biz-days anchor field in SELECT so LoggingHelper can populate
        // RI_Log__c.Anchor_Date_Value__c per record and ProcessedFilter can dedup by
        // anchor-keyed identity (see Tasks 11/12 of catch-up window plan). This mirrors
        // RI_CommAutomationSchedulerHelper.buildTargetQuery so the dashboard's
        // "Next target records" pill stays in lockstep with the scheduler runtime
        // (§6.3 of the spec). Gate on Biz_Days_From_Anchor__c FIRST (matches the
        // null-guard in applyBizDaysAnchorCondition) so legacy callers that load
        // the automation without lifecycle/mapping fields don't trip
        // findMappingForAutomation's field reads.
        Object bizDaysObjForSelect = automation.getPopulatedFieldsAsMap().get('Biz_Days_From_Anchor__c');
        if (bizDaysObjForSelect != null) {
            Lifecycle_Stage_Mapping__c anchorMapping = RI_CommAutomationSchedulerHelper.findMappingForAutomation(
                automation
            );
            if (anchorMapping != null && String.isNotBlank(anchorMapping.Anchor_Date_Field__c)) {
                String anchorField = anchorMapping.Anchor_Date_Field__c;
                // Append to the comma-separated selectFields list only when not already present
                // (case-insensitive, comma-fenced) so we don't introduce duplicate field references
                // when the anchor happens to also live in the default per-object SELECT additions.
                String upperFieldList = ',' + selectFields.substring(7).toUpperCase().replaceAll('\\s+', '') + ',';
                String needle = ',' + anchorField.toUpperCase() + ',';
                if (!upperFieldList.contains(needle)) {
                    selectFields += ', ' + anchorField;
                }
            }
        }

        String recordsQuery = countQuery.replace('SELECT COUNT()', selectFields);
        recordsQuery += ' LIMIT 10000'; // Reasonable limit for counting

        return recordsQuery;
    }

    private static Boolean isAdminOwner(Communication_Automation__c automation) {
        return automation != null &&
            automation.Owner != null &&
            automation.Owner.Profile != null &&
            automation.Owner.Profile.Name == 'System Administrator';
    }
}
