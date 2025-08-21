/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for scheduling and utility functions
 * @author Binod Mishra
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

            // Special handling for "Once" automations with past execution times
            if (automation.Schedule_Frequency__c == 'Once') {
                DateTime now = DateTime.now();
                if (automation.Execution_Time__c <= now) {
                    throw new AuraHandledException(
                        'Cannot schedule "Once" automation for past time. Please set a future execution time.'
                    );
                }
            }

            // Remove any existing schedule for this automation
            removeAutomationSchedule(automation.Id);

            // Create the cron expression based on frequency and execution time
            String cronExpression = buildCronExpression(automation);

            if (String.isBlank(cronExpression)) {
                if (automation.Schedule_Frequency__c == 'Once') {
                    throw new AuraHandledException(
                        'Could not schedule "Once" automation. Please check the execution time.'
                    );
                }
                return null;
            }

            // Schedule the job
            String jobName = 'Communication Automation - ' + automation.Name + ' (' + automation.Id + ')';

            String jobId = System.schedule(jobName, cronExpression, new RI_CommAutomationScheduler(automation.Id));

            // Set the initial next execution time from the scheduled job
            if (
                automation.Schedule_Frequency__c != 'Once' &&
                automation.Schedule_Frequency__c != 'On Demand' &&
                Schema.sObjectType.Communication_Automation__c.isUpdateable()
            ) {
                automation.Next_Execution_Time__c = RI_CommAutomationSchedulerHelper.getNextExecutionTimeFromJob(
                    automation.Id
                );
                update automation;
            }

            return jobId;
        } catch (Exception e) {
            if (e instanceof AuraHandledException) {
                throw e;
            }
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
     * @description Force cleanup of all "Once" automation jobs that have been executed
     * This method can be called to clean up any stuck jobs
     */
    public static void cleanupExecutedOnceAutomations() {
        try {
            // Get all "Once" automations that have been executed
            List<Communication_Automation__c> executedOnceAutomations = [
                SELECT Id, Name, Last_Execution_Time__c
                FROM Communication_Automation__c
                WHERE Schedule_Frequency__c = 'Once' AND Last_Execution_Time__c != NULL AND Is_Active__c = FALSE
            ];

            for (Communication_Automation__c automation : executedOnceAutomations) {
                removeAutomationSchedule(automation.Id);
            }
        } catch (Exception e) {
            Logger.error('Error cleaning up executed once automations: ' + e.getMessage());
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

        Integer hour = automation.Execution_Time__c.hour();
        Integer minute = automation.Execution_Time__c.minute();

        if (automation.Schedule_Frequency__c == 'Once') {
            // For "Once" frequency, we need to schedule it for the specific date and time
            Integer year = automation.Execution_Time__c.year();
            Integer month = automation.Execution_Time__c.month();
            Integer day = automation.Execution_Time__c.day();

            // Check if the execution time is in the future
            DateTime now = DateTime.now();
            if (automation.Execution_Time__c <= now) {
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
            Integer day = automation.Execution_Time__c.day();
            String cronExpression = '0 ' + minute + ' ' + hour + ' ' + day + ' * ?';
            return cronExpression;
        } else if (automation.Schedule_Frequency__c == 'On Demand') {
            // On demand automations are not scheduled
            return null;
        }

        return null;
    }

    /**
     * @description Retrieves and formats status information for all scheduled jobs
     * @return List<String> List of formatted status messages
     */
    @AuraEnabled
    public static List<String> getScheduleStatus() {
        List<String> statusList = new List<String>();

        try {
            // Get all active automations to check their status
            Map<Id, Communication_Automation__c> automationMap = new Map<Id, Communication_Automation__c>(
                [
                    SELECT Id, Name, Schedule_Frequency__c, Last_Execution_Time__c, Is_Active__c
                    FROM Communication_Automation__c
                ]
            );

            List<CronTrigger> triggers = [
                SELECT Id, CronJobDetail.Name, CronJobDetail.JobType, State, NextFireTime, PreviousFireTime
                FROM CronTrigger
                WHERE
                    CronJobDetail.Name LIKE '%Communication Automation%'
                    AND State NOT IN ('DELETED', 'COMPLETE', 'ERROR')
                ORDER BY NextFireTime ASC
            ];

            if (triggers.isEmpty()) {
                statusList.add('No active schedules found');
            } else {
                for (CronTrigger ct : triggers) {
                    // Extract automation ID from job name
                    String jobName = ct.CronJobDetail.Name;
                    Id automationId = RI_CommAutomationSchedulerHelper.extractAutomationIdFromJobName(jobName);

                    // Skip if we can't find the automation or if it's a "Once" automation that has been executed
                    if (automationId != null && automationMap.containsKey(automationId)) {
                        Communication_Automation__c automation = automationMap.get(automationId);

                        // Skip "Once" automations that have already been executed
                        if (automation.Schedule_Frequency__c == 'Once' && automation.Last_Execution_Time__c != null) {
                            continue;
                        }

                        // Skip inactive automations
                        if (!automation.Is_Active__c) {
                            continue;
                        }
                    }

                    String status = String.format(
                        'Job: {0} | State: {1} | Next Run: {2}',
                        new List<String>{
                            ct.CronJobDetail.Name,
                            ct.State,
                            ct.NextFireTime != null ? ct.NextFireTime.format() : 'N/A'
                        }
                    );
                    statusList.add(status);
                }
            }

            // If no valid schedules found after filtering
            if (statusList.isEmpty()) {
                statusList.add('No active schedules found');
            }
        } catch (Exception e) {
            statusList.add('Error retrieving schedule status: ' + e.getMessage());
        }

        return statusList;
    }

    /**
     * @description Reschedules all active automations
     * This is useful for bulk updates or system maintenance
     */
    public static void rescheduleAllAutomations() {
        try {
            List<Communication_Automation__c> activeAutomations = [
                SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Is_Active__c
                FROM Communication_Automation__c
                WHERE
                    Is_Active__c = TRUE
                    AND Execution_Time__c != NULL
                    AND Schedule_Frequency__c NOT IN ('On Demand', 'Once')
            ];

            for (Communication_Automation__c automation : activeAutomations) {
                scheduleAutomation(automation);
            }
        } catch (Exception e) {
            // Error handling
            Logger.error('Error rescheduling all automations: ' + e.getMessage());
            Logger.saveLog();
        }
    }
}
