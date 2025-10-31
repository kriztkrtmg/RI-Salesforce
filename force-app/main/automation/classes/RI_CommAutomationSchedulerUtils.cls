/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for scheduling and utility functions
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationSchedulerUtils {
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

            // Special handling for "Once" automations with past execution times
            if (automation.Schedule_Frequency__c == 'Once' && automation.Execution_Time__c <= DateTime.now()) {
                return null;
            }

            // Remove any existing schedule for this automation
            removeAutomationSchedule(automation.Id);

            // Create the cron expression based on frequency and execution time
            String cronExpression = buildCronExpression(automation);

            if (String.isBlank(cronExpression) && automation.Schedule_Frequency__c == 'Once') {
                Logger.error('scheduleAutomation - Could not generate cron expression for "Once" automation');
                throw new AuraHandledException(
                    'Could not schedule "Once" automation. Please check the execution time.'
                );
            }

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
    public static void removeAutomationSchedule(Id automationId) {
        try {
            String jobNamePattern = 'Communication Automation - % (' + automationId + ')';

            // Get all jobs for this automation regardless of state
            if (!Schema.sObjectType.CronTrigger.isAccessible()) {
                return;
            }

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

            // Check if the execution time is in the future
            DateTime now = DateTime.now();
            if (executionTime <= now) {
                return null;
            }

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
                automation.Next_Execution_Time__c = nextExecution;
                update automation;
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
