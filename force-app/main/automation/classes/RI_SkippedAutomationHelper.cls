/**
 * @description Helper class for managing skipped automations to reduce complexity
 * @author Binod Mishra
 * @date 2025-01-27
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_SkippedAutomationHelper {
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
            // Check if Skipped_Automation__c object exists
            Schema.SObjectType skippedAutomationType = Schema.getGlobalDescribe().get('Skipped_Automation__c');
            if (
                skippedAutomationType == null ||
                !Schema.sObjectType.Skipped_Automation__c.isAccessible() ||
                !Schema.sObjectType.Skipped_Automation__c.isUpdateable() ||
                !Schema.sObjectType.Skipped_Automation__c.isCreateable()
            ) {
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

            if (!existingSkipped.isEmpty()) {
                // Update existing record
                Skipped_Automation__c existingRecord = existingSkipped[0];
                existingRecord.Active__c = isActive;
                update existingRecord;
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
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error toggling skipped automation: ' + e.getMessage());
        }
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
        try {
            if (
                recordIds == null ||
                recordIds.isEmpty() ||
                !Schema.sObjectType.Skipped_Automation__c.isAccessible() ||
                !Schema.sObjectType.Skipped_Automation__c.isUpdateable() ||
                !Schema.sObjectType.Skipped_Automation__c.isCreateable()
            ) {
                return;
            }

            // Find existing skipped automation records
            List<Skipped_Automation__c> existingSkipped = [
                SELECT Id, Target_Record_ID__c, Active__c, Next_Execution_Date__c
                FROM Skipped_Automation__c
                WHERE
                    Communication_Automation__c = :automationId
                    AND Target_Record_ID__c IN :recordIds
                    AND Next_Execution_Date__c = :nextExecutionDate
            ];

            // Create maps for existing records
            Map<String, Skipped_Automation__c> existingRecordsMap = new Map<String, Skipped_Automation__c>();
            for (Skipped_Automation__c existing : existingSkipped) {
                existingRecordsMap.put(existing.Target_Record_ID__c, existing);
            }

            insertOrUpdateSkippedAutomation(
                existingRecordsMap,
                recordIds,
                automationId,
                recordType,
                nextExecutionDate,
                isActive
            );
        } catch (Exception e) {
            Logger.error('Error in bulk toggle skipped automation: ' + e.getMessage(), e);
            throw new AuraHandledException('Error bulk toggling skipped automation: ' + e.getMessage());
        }
    }

    /**
     * @description Inserts or updates skipped automation records
     * @param existingRecordsMap Map of existing skipped automation records
     * @param recordIds Set of record IDs to process
     * @param automationId The ID of the communication automation
     * @param recordType The type of record (e.g., 'VRNA__Policy__c')
     * @param nextExecutionDate The next execution date from the communication automation
     * @param isActive Whether the skip should be active (true) or inactive (false)
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void insertOrUpdateSkippedAutomation(
        Map<String, Skipped_Automation__c> existingRecordsMap,
        Set<String> recordIds,
        String automationId,
        String recordType,
        Date nextExecutionDate,
        Boolean isActive
    ) {
        try {
            List<Skipped_Automation__c> recordsToUpdate = new List<Skipped_Automation__c>();
            List<Skipped_Automation__c> recordsToInsert = new List<Skipped_Automation__c>();

            for (String recordId : recordIds) {
                if (existingRecordsMap == null || existingRecordsMap.isEmpty()) {
                    continue;
                }

                if (existingRecordsMap.containsKey(recordId)) {
                    // Update existing record
                    Skipped_Automation__c existingRecord = existingRecordsMap.get(recordId);
                    existingRecord.Active__c = isActive;
                    recordsToUpdate.add(existingRecord);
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
                    recordsToInsert.add(newSkippedAutomation);
                }
            }
            //Bulk update existing records
            if (!recordsToUpdate.isEmpty()) {
                update recordsToUpdate;
            }

            // Bulk insert new records
            if (!recordsToInsert.isEmpty()) {
                insert recordsToInsert;
            }
        } catch (Exception e) {
            Logger.error('Error inserting or updating skipped automation: ' + e.getMessage(), e);
            throw new AuraHandledException('Error inserting or updating skipped automation: ' + e.getMessage());
        }
    }

    /**
     * @description Deactivates all skipped automation records that match the execution date
     *              This ensures that skipped records don't block future automation runs
     * @param automationId The ID of the communication automation
     * @param executionDate The execution date that just completed
     */
    public static void deactivateSkippedRecordsForExecutionDate(String automationId, Date executionDate) {
        try {
            if (
                !Schema.sObjectType.Skipped_Automation__c.isAccessible() ||
                !Schema.sObjectType.Skipped_Automation__c.isUpdateable()
            ) {
                Logger.warn('Skipped_Automation__c object not accessible or updateable');
                return;
            }

            // Find all active skipped records for this automation and execution date
            List<Skipped_Automation__c> skippedRecordsToDeactivate = [
                SELECT Id, Active__c, Next_Execution_Date__c, Target_Record_ID__c
                FROM Skipped_Automation__c
                WHERE
                    Communication_Automation__c = :automationId
                    AND Next_Execution_Date__c = :executionDate
                    AND Active__c = TRUE
            ];

            if (skippedRecordsToDeactivate.isEmpty()) {
                Logger.info(
                    'No skipped automation records found to deactivate for automation: ' +
                        automationId +
                        ' on date: ' +
                        executionDate
                );
                return;
            }

            // Deactivate all matching records
            for (Skipped_Automation__c skipped : skippedRecordsToDeactivate) {
                skipped.Active__c = false;
            }

            Database.update(skippedRecordsToDeactivate);

            Logger.info(
                'Successfully deactivated ' +
                    skippedRecordsToDeactivate.size() +
                    ' skipped automation records for automation: ' +
                    automationId +
                    ' on date: ' +
                    executionDate
            );
        } catch (Exception e) {
            Logger.error(
                'Error deactivating skipped automation records for automation: ' +
                    automationId +
                    ' on date: ' +
                    executionDate +
                    ' - ' +
                    e.getMessage(),
                e
            );
        }
    }
}
