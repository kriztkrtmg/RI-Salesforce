/**
 * @description Handler class for managing skipped automations when onboarding toggle is off
 * @author AI Assistant
 * @date 2025-01-27
 */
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
        try {
            System.debug(
                'toggleSkippedAutomation called - automationId: ' +
                    automationId +
                    ', recordId: ' +
                    recordId +
                    ', recordType: ' +
                    recordType +
                    ', nextExecutionDate: ' +
                    nextExecutionDate +
                    ', isActive: ' +
                    isActive
            );

            // Check if Skipped_Automation__c object exists
            Schema.SObjectType skippedAutomationType = Schema.getGlobalDescribe().get('Skipped_Automation__c');
            if (skippedAutomationType == null) {
                System.debug('Skipped_Automation__c object does not exist, skipping record creation');
                return;
            }

            // Find existing skipped automation record
            List<Skipped_Automation__c> existingSkipped = [
                SELECT Id, Active__c, Next_Execution_Date__c
                FROM Skipped_Automation__c
                WHERE
                    Communication_Automation__c = :automationId
                    AND Target_Record_ID__c = :recordId
                    AND Next_Execution_Date__c = :nextExecutionDate
                LIMIT 1
            ];

            System.debug('Found ' + existingSkipped.size() + ' existing skipped automation records');

            if (!existingSkipped.isEmpty()) {
                // Update existing record
                Skipped_Automation__c existingRecord = existingSkipped[0];
                existingRecord.Active__c = isActive;
                update existingRecord;

                System.debug(
                    'Updated skipped automation: ' +
                        existingRecord.Id +
                        ' for automation: ' +
                        automationId +
                        ', record: ' +
                        recordId +
                        ', active: ' +
                        isActive
                );
            } else {
                // Create new record
                Skipped_Automation__c newSkippedAutomation = new Skipped_Automation__c(
                    Communication_Automation__c = automationId,
                    Target_Record_ID__c = recordId,
                    Target_Record_Type__c = recordType,
                    Next_Execution_Date__c = nextExecutionDate,
                    Skipped_Date__c = Date.today(),
                    Active__c = isActive
                );

                insert newSkippedAutomation;

                System.debug(
                    'Created skipped automation: ' +
                        newSkippedAutomation.Id +
                        ' for automation: ' +
                        automationId +
                        ', record: ' +
                        recordId +
                        ', active: ' +
                        isActive
                );
            }
        } catch (Exception e) {
            System.debug('Error toggling skipped automation: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }

    /**
     * @description Records multiple skipped automations in bulk
     * @param automationId The ID of the communication automation
     * @param records List of records that were supposed to be processed
     * @param recordType The type of records
     * @param skippedDate The date when the automation was supposed to execute
     */
    public static void recordSkippedAutomations(
        String automationId,
        List<SObject> records,
        String recordType,
        Date skippedDate
    ) {
        try {
            if (records == null || records.isEmpty()) {
                return;
            }

            // Check if Skipped_Automation__c object exists
            Schema.SObjectType skippedAutomationType = Schema.getGlobalDescribe().get('Skipped_Automation__c');
            if (skippedAutomationType == null) {
                System.debug('Skipped_Automation__c object does not exist, skipping record creation');
                return;
            }

            // Get existing skipped automations to avoid duplicates
            Set<String> existingRecordIds = new Set<String>();
            for (Skipped_Automation__c existing : [
                SELECT Target_Record_ID__c
                FROM Skipped_Automation__c
                WHERE Communication_Automation__c = :automationId AND Skipped_Date__c = :skippedDate
            ]) {
                existingRecordIds.add(existing.Target_Record_ID__c);
            }

            // Create skipped automation records for new records
            List<Skipped_Automation__c> skippedAutomations = new List<Skipped_Automation__c>();

            for (SObject record : records) {
                String recordId = (String) record.get('Id');

                // Skip if already recorded
                if (existingRecordIds.contains(recordId)) {
                    continue;
                }

                Skipped_Automation__c skippedAutomation = new Skipped_Automation__c(
                    Communication_Automation__c = automationId,
                    Target_Record_ID__c = recordId,
                    Target_Record_Type__c = recordType,
                    Skipped_Date__c = skippedDate
                );

                skippedAutomations.add(skippedAutomation);
            }

            if (!skippedAutomations.isEmpty()) {
                insert skippedAutomations;
                System.debug(
                    'Recorded ' + skippedAutomations.size() + ' skipped automations for automation: ' + automationId
                );
            }
        } catch (Exception e) {
            System.debug('Error recording skipped automations in bulk: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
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
                return records;
            }

            // Filter out records that should be skipped based on active toggle settings
            // Use today's date as the current execution date
            Date currentExecutionDate = Date.today();
            List<SObject> recordsToProcess = filterAlreadySkippedRecords(automation.Id, records, currentExecutionDate);

            System.debug(
                'Filtered records for automation: ' +
                    automation.Name +
                    ' - Original: ' +
                    records.size() +
                    ', After filtering: ' +
                    recordsToProcess.size()
            );

            return recordsToProcess;
        } catch (Exception e) {
            System.debug('Error processing automation with onboarding check: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            // Return original records in case of error to avoid blocking automations
            return records;
        }
    }

    /**
     * @description Gets skipped automation records for a specific automation
     * @param automationId The ID of the communication automation
     * @param startDate Start date for filtering (optional)
     * @param endDate End date for filtering (optional)
     * @return List<Skipped_Automation__c> List of skipped automation records
     */
    public static List<Skipped_Automation__c> getSkippedAutomations(String automationId, Date startDate, Date endDate) {
        try {
            // Check if Skipped_Automation__c object exists
            Schema.SObjectType skippedAutomationType = Schema.getGlobalDescribe().get('Skipped_Automation__c');
            if (skippedAutomationType == null) {
                System.debug('Skipped_Automation__c object does not exist, returning empty list');
                return new List<Skipped_Automation__c>();
            }

            String query =
                'SELECT Id, Name, Communication_Automation__c, Target_Record_ID__c, Target_Record_Type__c, Skipped_Date__c, CreatedDate ' +
                'FROM Skipped_Automation__c ' +
                'WHERE Communication_Automation__c = :automationId';

            if (startDate != null) {
                query += ' AND Skipped_Date__c >= :startDate';
            }

            if (endDate != null) {
                query += ' AND Skipped_Date__c <= :endDate';
            }

            query += ' ORDER BY Skipped_Date__c DESC';

            return Database.query(query);
        } catch (Exception e) {
            System.debug('Error getting skipped automations: ' + e.getMessage());
            return new List<Skipped_Automation__c>();
        }
    }

    /**
     * @description Gets skipped automation records for a specific automation (all records)
     * @param automationId The ID of the communication automation
     * @return List<Skipped_Automation__c> List of skipped automation records
     */
    public static List<Skipped_Automation__c> getSkippedAutomations(String automationId) {
        return getSkippedAutomations(automationId, null, null);
    }

    /**
     * @description Gets the next execution date for a communication automation
     * @param automationId The ID of the communication automation
     * @return Date The next execution date (defaults to today's date)
     */
    public static Date getNextExecutionDate(String automationId) {
        try {
            // Get the automation to find its next execution date
            Communication_Automation__c automation = [
                SELECT Id, Next_Execution_Time__c, Execution_Time__c
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            // Use Next_Execution_Time__c if available, otherwise use Execution_Time__c
            if (automation.Next_Execution_Time__c != null) {
                System.debug(
                    'getNextExecutionDate returning Next_Execution_Time__c: ' + automation.Next_Execution_Time__c.date()
                );
                return automation.Next_Execution_Time__c.date();
            } else if (automation.Execution_Time__c != null) {
                System.debug(
                    'getNextExecutionDate returning Execution_Time__c: ' + automation.Execution_Time__c.date()
                );
                return automation.Execution_Time__c.date();
            } else {
                // Fallback to today's date
                Date today = Date.today();
                System.debug('getNextExecutionDate returning fallback: ' + today);
                return today;
            }
        } catch (Exception e) {
            System.debug('Error getting next execution date: ' + e.getMessage());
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
            if (triggeringRecords == null || triggeringRecords.isEmpty()) {
                return new List<SObject>();
            }

            // Check if Skipped_Automation__c object exists
            Schema.SObjectType skippedAutomationType = Schema.getGlobalDescribe().get('Skipped_Automation__c');
            if (skippedAutomationType == null) {
                System.debug('Skipped_Automation__c object does not exist, returning all triggering records');
                return triggeringRecords;
            }

            // Get all record IDs from the triggering records
            Set<String> triggeringRecordIds = new Set<String>();
            for (SObject record : triggeringRecords) {
                triggeringRecordIds.add((String) record.get('Id'));
            }

            // Get active skipped records for this automation and current execution date
            Set<String> skippedRecordIds = new Set<String>();
            for (Skipped_Automation__c skipped : [
                SELECT Target_Record_ID__c
                FROM Skipped_Automation__c
                WHERE
                    Communication_Automation__c = :automationId
                    AND Next_Execution_Date__c = :currentExecutionDate
                    AND Active__c = TRUE
                    AND Target_Record_ID__c IN :triggeringRecordIds
            ]) {
                skippedRecordIds.add(skipped.Target_Record_ID__c);
            }

            // Filter out skipped records
            List<SObject> filteredRecords = new List<SObject>();
            for (SObject record : triggeringRecords) {
                String recordId = (String) record.get('Id');
                if (!skippedRecordIds.contains(recordId)) {
                    filteredRecords.add(record);
                }
            }

            System.debug(
                'Filtered out ' +
                    skippedRecordIds.size() +
                    ' skipped records from ' +
                    triggeringRecords.size() +
                    ' triggering records'
            );
            System.debug('Remaining records to process: ' + filteredRecords.size());

            return filteredRecords;
        } catch (Exception e) {
            System.debug('Error filtering skipped records: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
            // Return original records in case of error
            return triggeringRecords;
        }
    }
}
