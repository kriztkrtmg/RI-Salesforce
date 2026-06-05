/**
 * @description Helper class for Communication Automation lifecycle operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationLifecycleHelper {
    /**
     * @description Starts an automation by setting it to active and scheduling it
     * @param automationId The ID of the automation to start
     * @return String Success message
     */
    public static String startAutomation(String automationId) {
        try {
            if (
                !Schema.sObjectType.Communication_Automation__c.isAccessible() &&
                !Schema.sObjectType.Communication_Automation__c.isUpdateable()
            ) {
                return 'Automation is not accessible.';
            }
            Communication_Automation__c automation = [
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
                WHERE Id = :automationId
                LIMIT 1
            ];

            if (automation.Is_Active__c) {
                return 'Automation is already active.';
            }

            automation.Is_Active__c = true;
            // Anchor the catch-up window baseline on restart — long-paused automations are treated as fresh (lookback = 0), not a 7-day sweep.
            // Mirror touch-points: RI_CommAutomationSaveHelper (on create) and RI_CommAutomationScheduler.finish (every fire).
            automation.Catchup_Baseline_Time__c = DateTime.now();
            update automation;

            try {
                Logger.info(
                    'LifecycleHelper.startAutomation - ' +
                        automation.Name +
                        ' (ID: ' +
                        automation.Id +
                        ', Frequency: ' +
                        automation.Schedule_Frequency__c +
                        ', Execution Time: ' +
                        automation.Execution_Time__c +
                        ')'
                );

                String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);

                if (String.isNotBlank(jobId)) {
                    return 'Automation started and scheduled successfully';
                } else {
                    Logger.warn('LifecycleHelper.startAutomation - No job ID returned for: ' + automation.Name);
                    return 'Automation started but scheduling failed';
                }
            } catch (Exception e) {
                Logger.error(
                    'LifecycleHelper.startAutomation - Error: ' + e.getMessage() + ' | ' + e.getStackTraceString(),
                    e
                );
                Logger.saveLog();
                return 'Automation started but scheduling failed: ' + e.getMessage();
            }
        } catch (Exception e) {
            Logger.error('Error starting automation: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error starting automation: ' + e.getMessage());
        }
    }

    /**
     * @description Stops an automation by setting it to inactive and removing its schedule
     * @param automationId The ID of the automation to stop
     * @return String Success message
     */
    public static String stopAutomation(String automationId) {
        try {
            Communication_Automation__c automation = [
                SELECT Id, Name, Is_Active__c, Target_Agencies__c, Target_Producers__c, OwnerId, Type__c, Job_Id__c
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            if (!automation.Is_Active__c) {
                return 'Automation is already inactive.';
            }

            // Remove the schedule first
            try {
                RI_CommAutomationSchedulerUtils.removeAutomationSchedule(automationId);
                Logger.info('Successfully removed schedule for automation: ' + automation.Name);
            } catch (Exception e) {
                Logger.error('Error removing automation schedule: ' + e.getMessage(), e);
                Logger.saveLog();
                throw new AuraHandledException('Error stopping automation: ' + e.getMessage());
            }

            // Set automation to inactive
            automation.Is_Active__c = false;
            update automation;

            Logger.saveLog();
            return 'Automation stopped and removed from scheduler successfully';
        } catch (Exception e) {
            Logger.error('Error stopping automation: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error stopping automation: ' + e.getMessage());
        }
    }

    /**
     * @description Deletes an automation and all its related records
     * @param automationId The ID of the automation to delete
     * @return String Success message
     */
    public static String deleteAutomation(String automationId) {
        try {
            if (
                !Schema.sObjectType.Communication_Automation__c.isAccessible() &&
                !Schema.sObjectType.Communication_Automation__c.isDeletable()
            ) {
                return 'Automation is not accessible.';
            }
            try {
                RI_CommAutomationSchedulerUtils.removeAutomationSchedule(automationId);
            } catch (Exception e) {
                Logger.error('Error removing schedule during deletion: ' + e.getMessage(), e);
                // Continue with deletion even if schedule removal fails
            }

            deleteSkippedAutomationRecords(automationId);

            // Delete the automation (related records will be deleted via cascade)
            delete new Communication_Automation__c(Id = automationId);

            return 'Automation deleted successfully';
        } catch (Exception e) {
            Logger.error('Error deleting automation: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error deleting automation: ' + e.getMessage());
        }
    }

    /**
     * @description Deletes skipped automation records associated with a given automation
     * @param automationId The ID of the automation
     */
    public static void deleteSkippedAutomationRecords(String automationId) {
        // Delete Skipped_Automation__c records associated with this automation
        try {
            if (
                Schema.sObjectType.Skipped_Automation__c.isAccessible() &&
                Schema.sObjectType.Skipped_Automation__c.isDeletable()
            ) {
                List<Skipped_Automation__c> skippedRecords = [
                    SELECT Id
                    FROM Skipped_Automation__c
                    WHERE Communication_Automation__c = :automationId
                ];

                if (!skippedRecords.isEmpty()) {
                    delete skippedRecords;
                    Logger.info('Successfully deleted ' + skippedRecords.size() + ' skipped automation records');
                }
            }
        } catch (Exception e) {
            Logger.error('Error deleting skipped automation records: ' + e.getMessage(), e);
            // Continue with deletion even if skipped records deletion fails
        }
    }
}
