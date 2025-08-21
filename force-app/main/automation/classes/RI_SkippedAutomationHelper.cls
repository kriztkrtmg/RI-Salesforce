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
}
