/**
 * @description Handler class for managing skipped automations when onboarding toggle is off
 * @author Binod Mishra
 * @date 2025-01-27
 */
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.CognitiveComplexity')
public with sharing class RI_SkippedAutomationHandler {
    /**
     * @description Creates or updates a skipped automation record when toggle is clicked
     * @param automationId The ID of the communication automation
     * @param recordId The ID of the record (e.g., Policy ID)
     * @param recordType The type of record (e.g., 'VRNA__Policy__c')
     * @param nextExecutionDate The next execution date from the communication automation
     * @param isActive Whether the skip should be active (true) or inactive (false)
     */
    public static void toggleSkippedAutomation(
        String automationId,
        String recordId,
        String recordType,
        Date nextExecutionDate,
        Boolean isActive
    ) {
        RI_SkippedAutomationHelper.toggleSkippedAutomation(
            automationId,
            recordId,
            recordType,
            nextExecutionDate,
            isActive
        );
    }

    /**
     * @description Bulk creates or updates skipped automation records
     * @param automationId The ID of the communication automation
     * @param recordIds Set of record IDs to process
     * @param recordType The type of record (e.g., 'VRNA__Policy__c')
     * @param nextExecutionDate The next execution date from the communication automation
     * @param isActive Whether the skip should be active (true) or inactive (false)
     */
    public static void bulkToggleSkippedAutomation(
        String automationId,
        Set<String> recordIds,
        String recordType,
        Date nextExecutionDate,
        Boolean isActive
    ) {
        RI_SkippedAutomationHelper.bulkToggleSkippedAutomation(
            automationId,
            recordIds,
            recordType,
            nextExecutionDate,
            isActive
        );
    }

    /**
     * @description Processes automation records and filters out those that should be skipped based on toggle settings
     * @param automation The communication automation
     * @param records List of records that match the automation criteria
     * @param skippedDate The date when the automation was supposed to execute
     * @return List<SObject> Records that should be processed (filtered out skipped ones)
     */
    public static List<SObject> processAutomationWithOnboardingCheck(
        Communication_Automation__c automation,
        List<SObject> records,
        Date skippedDate
    ) {
        try {
            if (records == null || records.isEmpty()) {
                Logger.info('No records to process for automation: ' + automation.Name);
                return records;
            }

            Logger.info('Processing ' + records.size() + ' records for automation: ' + automation.Name);

            // Filter out records that should be skipped based on active toggle settings
            // Use today's date as the current execution date
            Date currentExecutionDate = Date.today();
            List<SObject> recordsToProcess = filterAlreadySkippedRecords(automation.Id, records, currentExecutionDate);

            Logger.info('After filtering, ' + recordsToProcess.size() + ' records remain for processing');

            return recordsToProcess;
        } catch (Exception e) {
            Logger.error('Error processing automation with onboarding check: ' + e.getMessage(), e);
            // Return original records in case of error to avoid blocking automations
            return records;
        }
    }

    /**
     * @description Gets the next execution date for a communication automation
     * @param automationId The ID of the communication automation
     * @return Date The next execution date (defaults to today's date)
     */
    public static Date getNextExecutionDate(String automationId) {
        try {
            if (!Schema.sObjectType.Communication_Automation__c.isAccessible()) {
                return Date.today();
            }

            // Get the automation to find its next execution date
            Communication_Automation__c automation = [
                SELECT Id, Next_Execution_Time__c, Execution_Time__c, Job_Id__c
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            // Use Next_Execution_Time__c if available, otherwise use Execution_Time__c
            if (automation.Next_Execution_Time__c != null) {
                return automation.Next_Execution_Time__c.date();
            } else if (automation.Execution_Time__c != null) {
                return automation.Execution_Time__c.date();
            } else {
                // Fallback to today's date
                Date today = Date.today();
                return today;
            }
        } catch (Exception e) {
            // Return today's date as fallback
            return Date.today();
        }
    }

    /**
     * @description Filters out records that should be skipped based on active skipped automation records
     * @param automationId The Communication Automation ID
     * @param triggeringRecords The list of records that would trigger the automation
     * @param currentExecutionDate The current execution date (today's date when automation runs)
     * @return List of records that should be processed (excluding skipped ones)
     */
    public static List<SObject> filterAlreadySkippedRecords(
        String automationId,
        List<SObject> triggeringRecords,
        Date currentExecutionDate
    ) {
        try {
            if (!validateFilterInput(triggeringRecords)) {
                return new List<SObject>();
            }

            if (!validateSkippedAutomationObject()) {
                return triggeringRecords;
            }

            Set<String> triggeringRecordIds = extractTriggeringRecordIds(triggeringRecords);
            Set<String> skippedRecordIds = getSkippedRecordIds(automationId, currentExecutionDate, triggeringRecordIds);

            return filterOutSkippedRecords(triggeringRecords, skippedRecordIds);
        } catch (Exception e) {
            Logger.error('Error filtering skipped records: ' + e.getMessage(), e);
            // Return original records in case of error
            return triggeringRecords;
        }
    }

    /**
     * @description Validates input for filtering
     * @param triggeringRecords The triggering records to validate
     * @return Boolean True if input is valid
     */
    private static Boolean validateFilterInput(List<SObject> triggeringRecords) {
        return triggeringRecords != null &&
            !triggeringRecords.isEmpty() &&
            Schema.sObjectType.Skipped_Automation__c.isAccessible();
    }

    /**
     * @description Validates that Skipped_Automation__c object exists
     * @return Boolean True if object exists
     */
    private static Boolean validateSkippedAutomationObject() {
        Schema.SObjectType skippedAutomationType = Schema.getGlobalDescribe().get('Skipped_Automation__c');
        return skippedAutomationType != null;
    }

    /**
     * @description Extracts record IDs from triggering records
     * @param triggeringRecords The triggering records
     * @return Set<String> Set of record IDs
     */
    private static Set<String> extractTriggeringRecordIds(List<SObject> triggeringRecords) {
        Set<String> triggeringRecordIds = new Set<String>();
        for (SObject record : triggeringRecords) {
            triggeringRecordIds.add((String) record.get('Id'));
        }
        return triggeringRecordIds;
    }

    /**
     * @description Gets skipped record IDs for the automation
     * @param automationId The automation ID
     * @param currentExecutionDate The current execution date
     * @param triggeringRecordIds Set of triggering record IDs
     * @return Set<String> Set of skipped record IDs
     */
    private static Set<String> getSkippedRecordIds(
        String automationId,
        Date currentExecutionDate,
        Set<String> triggeringRecordIds
    ) {
        Set<String> skippedRecordIds = new Set<String>();
        if (!Schema.sObjectType.Skipped_Automation__c.isAccessible()) {
            Logger.warn('Skipped_Automation__c object not accessible');
            return skippedRecordIds;
        }

        List<Skipped_Automation__c> skippedRecords = [
            SELECT Target_Record_ID__c, Next_Execution_Date__c
            FROM Skipped_Automation__c
            WHERE
                Communication_Automation__c = :automationId
                AND Next_Execution_Date__c >= :currentExecutionDate
                AND Active__c = TRUE
                AND Target_Record_ID__c IN :triggeringRecordIds
        ];

        for (Skipped_Automation__c skipped : skippedRecords) {
            skippedRecordIds.add(skipped.Target_Record_ID__c);
        }

        Logger.info(
            'Found ' +
                skippedRecordIds.size() +
                ' skipped records for automation ' +
                automationId +
                ' (current date: ' +
                currentExecutionDate +
                ')'
        );

        return skippedRecordIds;
    }

    /**
     * @description Filters out skipped records from triggering records
     * @param triggeringRecords The triggering records
     * @param skippedRecordIds Set of skipped record IDs
     * @return List<SObject> Filtered records
     */
    private static List<SObject> filterOutSkippedRecords(
        List<SObject> triggeringRecords,
        Set<String> skippedRecordIds
    ) {
        List<SObject> filteredRecords = new List<SObject>();
        for (SObject record : triggeringRecords) {
            String recordId = (String) record.get('Id');
            if (!skippedRecordIds.contains(recordId)) {
                filteredRecords.add(record);
            }
        }
        return filteredRecords;
    }

    /**
     * @description Optimized method to filter skipped records without individual SOQL queries
     * @param automationId The automation ID
     * @param records The records to filter
     * @param currentExecutionDate The current execution date
     * @return List<SObject> Filtered records
     */
    public static List<SObject> filterSkippedRecordsOptimized(
        String automationId,
        List<SObject> records,
        Date currentExecutionDate
    ) {
        try {
            if (records == null || records.isEmpty() || !Schema.sObjectType.Skipped_Automation__c.isAccessible()) {
                return records;
            }

            // Extract record IDs
            Set<String> recordIds = new Set<String>();
            for (SObject record : records) {
                recordIds.add((String) record.get('Id'));
            }

            // Single query to get all skipped records for this automation
            List<Skipped_Automation__c> skippedRecords = [
                SELECT Target_Record_ID__c
                FROM Skipped_Automation__c
                WHERE
                    Communication_Automation__c = :automationId
                    AND Next_Execution_Date__c >= :currentExecutionDate
                    AND Active__c = TRUE
                    AND Target_Record_ID__c IN :recordIds
            ];

            // Build set of skipped record IDs
            Set<String> skippedRecordIds = new Set<String>();
            for (Skipped_Automation__c skipped : skippedRecords) {
                skippedRecordIds.add(skipped.Target_Record_ID__c);
            }

            // Filter out skipped records
            return filterOutSkippedRecords(records, skippedRecordIds);
        } catch (Exception e) {
            Logger.error('Error filtering skipped records: ' + e.getMessage(), e);
            // Return original records in case of error
            return records;
        }
    }

    /**
     * @description Optimized method to filter skipped records using pre-fetched skipped record IDs
     * @param records The records to filter
     * @param skippedRecordIds Pre-fetched set of skipped record IDs
     * @return List<SObject> Filtered records
     */
    public static List<SObject> filterSkippedRecordsOptimized(List<SObject> records, Set<String> skippedRecordIds) {
        try {
            if (records == null || records.isEmpty()) {
                return records;
            }

            // Filter out skipped records using pre-fetched data
            return filterOutSkippedRecords(records, skippedRecordIds != null ? skippedRecordIds : new Set<String>());
        } catch (Exception e) {
            Logger.error('Error filtering skipped records with pre-fetched data: ' + e.getMessage(), e);
            // Return original records in case of error
            return records;
        }
    }
}
