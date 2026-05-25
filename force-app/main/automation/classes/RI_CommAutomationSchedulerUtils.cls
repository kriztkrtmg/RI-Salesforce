/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for scheduling and utility functions
 * @author Binod Mishra
 * @date 2025
 */
public without sharing class RI_CommAutomationSchedulerUtils {
    /**
     * @description Schedules an automation based on its frequency and execution time
     * @param automation The automation to schedule
     * @return String The job ID if successful, null otherwise
     */
    public static String scheduleAutomation(Communication_Automation__c automation) {
        try {
            if (automation == null || automation.Execution_Time__c == null) {
                return null;
            }

            Logger.info(
                'scheduleAutomation - Scheduling: ' +
                    automation.Name +
                    ' (ID: ' +
                    automation.Id +
                    ', Frequency: ' +
                    automation.Schedule_Frequency__c +
                    ', Execution Time: ' +
                    automation.Execution_Time__c +
                    ')'
            );

            // Build cron expression FIRST, before tearing down the existing schedule.
            // If we can't construct a valid cron, leaving the old job in place is strictly
            // better than aborting it and ending up with no schedule at all (which is what
            // happened previously when System.schedule threw after removeAutomationSchedule
            // had already aborted the existing job).
            String cronExpression = buildCronExpression(automation);

            if (String.isBlank(cronExpression)) {
                if (automation.Schedule_Frequency__c == 'Once') {
                    Logger.error('scheduleAutomation - Could not generate cron expression for "Once" automation');
                    throw new AuraHandledException(
                        'Could not schedule "Once" automation. Please check the execution time.'
                    );
                }
                // Unsupported frequency (e.g., "On Demand") — leave existing cron untouched
                // and let the caller decide whether to surface this as an error.
                Logger.warn(
                    'scheduleAutomation - Empty cron expression for frequency=' +
                        automation.Schedule_Frequency__c +
                        '; leaving existing schedule unchanged.'
                );
                return null;
            }

            // Now safe to swap: cron is valid, attempt the abort + re-schedule.
            removeAutomationSchedule(automation.Id);

            String jobId = scheduleJobAndUpdateAutomation(automation, cronExpression);
            return jobId;
        } catch (Exception e) {
            Logger.error('scheduleAutomation - Exception: ' + e.getMessage() + ' | ' + e.getStackTraceString());
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Removes the schedule for a specific automation
     * @param automationId The ID of the automation
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static void removeAutomationSchedule(Id automationId) {
        try {
            String jobNamePattern = 'Communication Automation - % (' + automationId + ')';

            List<CronTrigger> existingJobs = [
                SELECT Id, CronJobDetail.Name, State, CronJobDetailId
                FROM CronTrigger
                WHERE CronJobDetail.Name LIKE :jobNamePattern
            ];

            for (CronTrigger job : existingJobs) {
                try {
                    // Abort the job (this will hard delete it)
                    System.abortJob(job.Id);
                } catch (Exception abortException) {
                    // Error handling
                    Logger.error('Error aborting job: ' + abortException.getMessage());
                    Logger.saveLog();
                }
            }

            // Note: CronJobDetail records are automatically cleaned up by Salesforce
            // when all associated CronTrigger records are removed
        } catch (Exception e) {
            // Error handling
            Logger.error('Error removing automation schedule: ' + e.getMessage());
            Logger.saveLog();
        }
    }

    /**
     * @description Builds a cron expression based on automation frequency and execution time
     * @param automation The automation configuration
     * @return String The cron expression
     */
    public static String buildCronExpression(Communication_Automation__c automation) {
        if (automation.Execution_Time__c == null) {
            return null;
        }

        // Use Next_Execution_Time__c if set, otherwise fall back to Execution_Time__c
        DateTime executionTime = automation.Next_Execution_Time__c != null
            ? automation.Next_Execution_Time__c
            : automation.Execution_Time__c;

        Integer hour = executionTime.hour();
        Integer minute = executionTime.minute();

        if (automation.Schedule_Frequency__c == 'Once') {
            // For "Once" frequency, we need to schedule it for the specific date and time
            Integer year = executionTime.year();
            Integer month = executionTime.month();
            Integer day = executionTime.day();

            String cronExpression = '0 ' + minute + ' ' + hour + ' ' + day + ' ' + month + ' ? ' + year;
            return cronExpression;
        } else if (automation.Schedule_Frequency__c == 'Daily') {
            // Run every day at the specified time
            String cronExpression = '0 ' + minute + ' ' + hour + ' * * ?';
            return cronExpression;
        } else if (automation.Schedule_Frequency__c == 'Weekly') {
            // Run once per week on the same day of week
            // For now, run every day. Can be enhanced to check specific day
            String cronExpression = '0 ' + minute + ' ' + hour + ' * * ?';
            return cronExpression;
        } else if (automation.Schedule_Frequency__c == 'Monthly') {
            // Run once per month on the same day
            Integer day = executionTime.day();
            String cronExpression = '0 ' + minute + ' ' + hour + ' ' + day + ' * ?';
            return cronExpression;
        } else if (automation.Schedule_Frequency__c == 'On Demand') {
            // On demand automations are not scheduled
            return null;
        }

        return null;
    }

    /**
     * @description Schedules the job and updates the automation with next execution time
     * @param automation The automation to schedule
     * @param cronExpression The cron expression for scheduling
     * @return String The job ID if successful, null otherwise
     */
    private static String scheduleJobAndUpdateAutomation(
        Communication_Automation__c automation,
        String cronExpression
    ) {
        Logger.info(
            'scheduleJobAndUpdateAutomation - Job: ' +
                automation.Name +
                ' (ID: ' +
                automation.Id +
                ', Cron: ' +
                cronExpression +
                ', Frequency: ' +
                automation.Schedule_Frequency__c +
                ')'
        );

        try {
            // Schedule the job
            String jobName = 'Communication Automation - ' + automation.Name + ' (' + automation.Id + ')';
            String jobId = System.schedule(jobName, cronExpression, new RI_CommAutomationScheduler(automation.Id));

            // Set the initial next execution time from the scheduled job
            if (
                automation.Schedule_Frequency__c != 'Once' &&
                Schema.sObjectType.Communication_Automation__c.isUpdateable()
            ) {
                DateTime nextExecution = RI_CommAutomationSchedulerHelper.getNextExecutionTimeFromJob(automation.Id);
                if (nextExecution != null) {
                    automation.Next_Execution_Time__c = nextExecution;
                    update automation;
                } else {
                    Logger.info(
                        'scheduleJobAndUpdateAutomation - No next execution time returned for automation: ' +
                        automation.Id
                    );
                }
            }

            return jobId;
        } catch (Exception e) {
            Logger.error(
                'scheduleJobAndUpdateAutomation - Exception: ' +
                    e.getTypeName() +
                    ' | ' +
                    e.getMessage() +
                    ' | ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }
}
