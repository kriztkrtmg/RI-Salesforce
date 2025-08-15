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
    public static Boolean handleOnboardingToggle(
        String automationId,
        String recordId,
        String recordType,
        Boolean isEnabled
    ) {
        try {
            System.debug('=== handleOnboardingToggle called ===');
            System.debug(
                'Automation ID: ' +
                    automationId +
                    ', Record ID: ' +
                    recordId +
                    ', Record Type: ' +
                    recordType +
                    ', Toggle State: ' +
                    (isEnabled ? 'ON' : 'OFF')
            );

            // TOGGLE LOGIC:
            // When toggle is ON (isEnabled = true): User wants automation to run normally
            //   -> Set Active__c = false (don't skip the automation)
            // When toggle is OFF (isEnabled = false): User wants automation to be skipped
            //   -> Set Active__c = true (skip the automation)
            Boolean shouldSkip = !isEnabled;

            System.debug('Toggle is ' + (isEnabled ? 'ON' : 'OFF') + ', so shouldSkip = ' + shouldSkip);
            System.debug('This means Active__c will be set to: ' + shouldSkip);

            // Get the next execution date from the communication automation
            Date nextExecutionDate = RI_SkippedAutomationHandler.getNextExecutionDate(automationId);
            System.debug('Next execution date: ' + nextExecutionDate);

            // Toggle the skipped automation record
            RI_SkippedAutomationHandler.toggleSkippedAutomation(
                automationId,
                recordId,
                recordType,
                nextExecutionDate,
                shouldSkip
            );

            System.debug('toggleSkippedAutomation completed successfully');
            System.debug('=== handleOnboardingToggle completed ===');
            return true;
        } catch (Exception e) {
            System.debug('Error handling onboarding toggle: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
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
            System.debug('=== getOnboardingStatus called ===');
            System.debug('Automation ID: ' + automationId + ', Record ID: ' + recordId);

            // Get the next execution date for this automation
            Date nextExecutionDate = RI_SkippedAutomationHandler.getNextExecutionDate(automationId);
            System.debug('Next execution date: ' + nextExecutionDate);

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

            System.debug(
                'Found ' +
                    skippedRecords.size() +
                    ' active skipped records for automation: ' +
                    automationId +
                    ', record: ' +
                    recordId +
                    ', next execution date: ' +
                    nextExecutionDate
            );

            // Call debug method to show all skipped records for this automation and record
            debugSkippedAutomations(automationId, recordId);

            // TOGGLE LOGIC:
            // If there's an active skipped record (Active__c = true), the automation should be SKIPPED
            // This means the toggle should be OFF (disabled)
            // If no active skipped record, the automation should run normally
            // This means the toggle should be ON (enabled)
            Boolean isEnabled = skippedRecords.isEmpty();

            System.debug('=== TOGGLE STATE DETERMINATION ===');
            System.debug('Active skipped records found: ' + skippedRecords.size());
            System.debug('Toggle should be: ' + (isEnabled ? 'ON (enabled)' : 'OFF (disabled)'));

            // Additional debug: show the actual skipped record details if found
            if (!skippedRecords.isEmpty()) {
                Skipped_Automation__c skipped = skippedRecords[0];
                System.debug(
                    'Active skipped record found - ID: ' +
                        skipped.Id +
                        ', Active: ' +
                        skipped.Active__c +
                        ', Next_Execution_Date: ' +
                        skipped.Next_Execution_Date__c +
                        ', Record_Type: ' +
                        skipped.Target_Record_Type__c
                );
                System.debug('This means the automation should be SKIPPED, so toggle should be OFF');
            } else {
                System.debug('No active skipped record found, so automation should run normally, toggle should be ON');
            }

            return isEnabled;
        } catch (Exception e) {
            System.debug('Error getting onboarding status: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            // Default to enabled in case of error
            return true;
        }
    }

    /**
     * @description Debug method to check all skipped automation records for a specific automation and record
     * @param automationId The ID of the communication automation
     * @param recordId The ID of the record
     */
    @AuraEnabled
    public static void debugSkippedAutomations(String automationId, String recordId) {
        try {
            System.debug('=== DEBUG: Checking all skipped automation records ===');
            System.debug('Automation ID: ' + automationId);
            System.debug('Record ID: ' + recordId);

            List<Skipped_Automation__c> allSkipped = [
                SELECT
                    Id,
                    Communication_Automation__c,
                    Target_Record_ID__c,
                    Active__c,
                    Next_Execution_Date__c,
                    Skipped_Date__c,
                    Target_Record_Type__c
                FROM Skipped_Automation__c
                WHERE Communication_Automation__c = :automationId AND Target_Record_ID__c = :recordId
                ORDER BY CreatedDate DESC
            ];

            System.debug('Total skipped automation records found: ' + allSkipped.size());

            for (Skipped_Automation__c skipped : allSkipped) {
                System.debug(
                    'Skipped Record - ID: ' +
                        skipped.Id +
                        ', Active: ' +
                        skipped.Active__c +
                        ', Next_Execution_Date: ' +
                        skipped.Next_Execution_Date__c +
                        ', Skipped_Date: ' +
                        skipped.Skipped_Date__c +
                        ', Record_Type: ' +
                        skipped.Target_Record_Type__c
                );
            }

            Date today = Date.today();
            System.debug('Today\'s date: ' + today);

            List<Skipped_Automation__c> activeToday = [
                SELECT Id, Active__c, Next_Execution_Date__c
                FROM Skipped_Automation__c
                WHERE
                    Communication_Automation__c = :automationId
                    AND Target_Record_ID__c = :recordId
                    AND Next_Execution_Date__c = :today
                    AND Active__c = TRUE
            ];

            System.debug('Active skipped records for today: ' + activeToday.size());
        } catch (Exception e) {
            System.debug('Error in debugSkippedAutomations: ' + e.getMessage());
        }
    }

    /**
     * @description Debug method to manually check toggle state for a specific automation and record
     * @param automationId The ID of the communication automation
     * @param recordId The ID of the record
     * @return String Debug information about the toggle state
     */
    @AuraEnabled
    public static String debugToggleState(String automationId, String recordId) {
        try {
            System.debug('=== MANUAL TOGGLE STATE DEBUG ===');
            System.debug('Automation ID: ' + automationId + ', Record ID: ' + recordId);

            Date today = Date.today();
            System.debug('Today\'s date: ' + today);

            // Check for any skipped automation records
            List<Skipped_Automation__c> allRecords = [
                SELECT Id, Active__c, Next_Execution_Date__c, Target_Record_Type__c, CreatedDate
                FROM Skipped_Automation__c
                WHERE Communication_Automation__c = :automationId AND Target_Record_ID__c = :recordId
                ORDER BY CreatedDate DESC
            ];

            System.debug('Total skipped automation records: ' + allRecords.size());

            String debugInfo = 'Total records: ' + allRecords.size() + '\n';

            for (Skipped_Automation__c record : allRecords) {
                System.debug(
                    'Record - ID: ' +
                        record.Id +
                        ', Active: ' +
                        record.Active__c +
                        ', Next_Execution_Date: ' +
                        record.Next_Execution_Date__c +
                        ', Created: ' +
                        record.CreatedDate
                );
                debugInfo +=
                    'Record - ID: ' +
                    record.Id +
                    ', Active: ' +
                    record.Active__c +
                    ', Next_Execution_Date: ' +
                    record.Next_Execution_Date__c +
                    ', Created: ' +
                    record.CreatedDate +
                    '\n';
            }

            // Check for active records for today
            List<Skipped_Automation__c> activeToday = [
                SELECT Id, Active__c, Next_Execution_Date__c
                FROM Skipped_Automation__c
                WHERE
                    Communication_Automation__c = :automationId
                    AND Target_Record_ID__c = :recordId
                    AND Next_Execution_Date__c = :today
                    AND Active__c = TRUE
            ];

            System.debug('Active records for today: ' + activeToday.size());
            debugInfo += 'Active records for today: ' + activeToday.size() + '\n';

            Boolean shouldBeEnabled = activeToday.isEmpty();
            System.debug('Toggle should be: ' + (shouldBeEnabled ? 'ON' : 'OFF'));
            debugInfo += 'Toggle should be: ' + (shouldBeEnabled ? 'ON' : 'OFF') + '\n';

            return debugInfo;
        } catch (Exception e) {
            System.debug('Error in debugToggleState: ' + e.getMessage());
            return 'Error: ' + e.getMessage();
        }
    }
}
