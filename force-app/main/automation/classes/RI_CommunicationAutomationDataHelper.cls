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

            // Filter out records that should be skipped based on Skipped_Automation__c records
            Date currentExecutionDate = Date.today();
            List<SObject> filteredRecords = RI_SkippedAutomationHandler.filterAlreadySkippedRecords(
                automation.Id,
                allRecords,
                currentExecutionDate
            );

            // Apply producer eligibility filtering (same as scheduler)
            List<SObject> producerFilteredRecords = RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility(
                filteredRecords,
                automation.Target_Object__c
            );

            // Apply user activation filtering
            List<SObject> userFilteredRecords = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
                producerFilteredRecords,
                automation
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

            // Filter out records that should be skipped using pre-fetched skipped record IDs
            List<SObject> filteredRecords = RI_SkippedAutomationHandler.filterSkippedRecordsOptimized(
                allRecords,
                skippedRecordIds
            );

            // Apply producer eligibility filtering (same as scheduler)
            List<SObject> producerFilteredRecords = RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility(
                filteredRecords,
                automation.Target_Object__c
            );

            // Apply user activation filtering
            List<SObject> userFilteredRecords = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
                producerFilteredRecords,
                automation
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
    private static List<SObject> buildRecordsQueryForAutomation(Communication_Automation__c automation) {
        String targetObject = automation.Target_Object__c;
        String whereClause = automation.Where_Clause__c;

        // Process dynamic date replacements
        whereClause = RI_CommunicationAutomationUtils.processDynamicDates(whereClause);

        // Apply agency/producer targeting filters
        whereClause = RI_CommAutomationEligibilityHelper.applyAgencyProducerFilters(whereClause, automation);

        // Build the count query
        String countQuery = 'SELECT COUNT() FROM ' + targetObject;

        List<String> conditions = new List<String>();

        // Add the main where clause if it exists
        if (String.isNotBlank(whereClause)) {
            conditions.add('(' + whereClause + ')');
        }

        // Append communication flags for relevant objects
        String communicationFlags = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(
            whereClause,
            targetObject
        );
        if (String.isNotBlank(communicationFlags) && communicationFlags != whereClause) {
            // If communication flags were added, replace the original where clause
            conditions.clear();
            conditions.add('(' + communicationFlags + ')');
        }

        // Combine all conditions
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
        }

        String recordsQuery = countQuery.replace('SELECT COUNT()', selectFields);
        recordsQuery += ' LIMIT 10000'; // Reasonable limit for counting

        return Database.query(recordsQuery);
    }
}
