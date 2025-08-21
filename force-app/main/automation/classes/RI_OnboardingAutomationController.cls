/**
 * @description Controller for handling onboarding automation toggle functionality
 * @author AI Assistant
 * @date 2025-01-27
 */
public with sharing class RI_OnboardingAutomationController {
    /**
     * @description Handles the toggle button click for onboarding automation
     * @param automationId The ID of the communication automation
     * @param recordId The ID of the record (e.g., Policy ID)
     * @param recordType The type of record (e.g., 'VRNA__Policy__c')
     * @param isEnabled Whether the toggle is being turned on (true) or off (false)
     * @return Boolean Success status
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static Boolean handleOnboardingToggle(
        String automationId,
        String recordId,
        String recordType,
        Boolean isEnabled
    ) {
        try {
            Boolean shouldSkip = !isEnabled;

            // Get the next execution date from the communication automation
            Date nextExecutionDate = RI_SkippedAutomationHandler.getNextExecutionDate(automationId);

            // Toggle the skipped automation record
            RI_SkippedAutomationHandler.toggleSkippedAutomation(
                automationId,
                recordId,
                recordType,
                nextExecutionDate,
                shouldSkip
            );

            return true;
        } catch (Exception e) {
            return false;
        }
    }

    /**
     * @description Convenience method for policy onboarding toggle
     * @param automationId The ID of the communication automation
     * @param policyId The ID of the policy
     * @param isEnabled Whether the toggle is being turned on (true) or off (false)
     * @return Boolean Success status
     */
    @AuraEnabled
    public static Boolean handlePolicyOnboardingToggle(String automationId, String policyId, Boolean isEnabled) {
        return handleOnboardingToggle(automationId, policyId, 'VRNA__Policy__c', isEnabled);
    }

    /**
     * @description Gets the current onboarding automation status for a record based on Skipped_Automation__c records
     * @param automationId The ID of the communication automation
     * @param recordId The ID of the record
     * @return Boolean True if onboarding automation is enabled (not skipped), false if disabled (skipped)
     */
    @AuraEnabled
    public static Boolean getOnboardingStatus(String automationId, String recordId) {
        try {
            if (!Schema.sObjectType.Skipped_Automation__c.isAccessible()) {
                return false;
            }

            // Get the next execution date for this automation
            Date nextExecutionDate = RI_SkippedAutomationHandler.getNextExecutionDate(automationId);

            // Check if there's an active skipped automation record for this execution date
            List<Skipped_Automation__c> skippedRecords = [
                SELECT Id, Active__c, Next_Execution_Date__c, Target_Record_Type__c
                FROM Skipped_Automation__c
                WHERE
                    Communication_Automation__c = :automationId
                    AND Target_Record_ID__c = :recordId
                    AND Next_Execution_Date__c = :nextExecutionDate
                    AND Active__c = TRUE
                LIMIT 1
            ];

            return skippedRecords.isEmpty();
        } catch (Exception e) {
            return true;
        }
    }
}
