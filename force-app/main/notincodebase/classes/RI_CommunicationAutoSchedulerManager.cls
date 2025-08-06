/**
 * @description Manager class for scheduling individual communication automations
 * This class handles setting up and managing schedules for each automation based on their frequency and execution time
 * 
 * @author AI Assistant
 * @date 2025-01-27
 */
public with sharing class RI_CommunicationAutoSchedulerManager {
    
    /**
     * @description Schedules an automation based on its configuration
     * @param automation The automation to schedule
     * @return String The job ID of the scheduled job
     */
    public static String scheduleAutomation(Communication_Automation__c automation) {
        try {
            if (automation == null || automation.Execution_Time__c == null) {
                System.debug('Cannot schedule automation: missing execution time');
                return null;
            }
            
            // Remove any existing schedule for this automation
            removeAutomationSchedule(automation.Id);
            
            // Create the cron expression based on frequency and execution time
            String cronExpression = buildCronExpression(automation);
            
            if (String.isBlank(cronExpression)) {
                System.debug('Could not build cron expression for automation: ' + automation.Name);
                return null;
            }
            
            // Schedule the job
            String jobName = 'Communication Automation - ' + automation.Name + ' (' + automation.Id + ')';
            String jobId = System.schedule(jobName, cronExpression, new RI_CommunicationAutomationScheduler(automation.Id));
            
            System.debug('Scheduled automation: ' + automation.Name + ' with job ID: ' + jobId);
            return jobId;
            
        } catch (Exception e) {
            System.debug('Error scheduling automation ' + automation.Id + ': ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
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
            
            List<CronTrigger> existingJobs = [
                SELECT Id, CronJobDetail.Name 
                FROM CronTrigger 
                WHERE CronJobDetail.Name LIKE :jobNamePattern
                AND State IN ('WAITING', 'ACQUIRED', 'EXECUTING')
            ];
            
            for (CronTrigger job : existingJobs) {
                System.abortJob(job.Id);
                System.debug('Removed schedule for automation: ' + automationId);
            }
            
        } catch (Exception e) {
            System.debug('Error removing schedule for automation ' + automationId + ': ' + e.getMessage());
        }
    }
    
    /**
     * @description Builds a cron expression based on automation frequency and execution time
     * @param automation The automation configuration
     * @return String The cron expression
     */
    private static String buildCronExpression(Communication_Automation__c automation) {
        if (automation.Execution_Time__c == null) {
            return null;
        }
        
        Integer hour = automation.Execution_Time__c.hour();
        Integer minute = automation.Execution_Time__c.minute();
        
        if (automation.Schedule_Frequency__c == 'Daily') {
            // Run every day at the specified time
            return '0 ' + minute + ' ' + hour + ' * * ?';
        } else if (automation.Schedule_Frequency__c == 'Weekly') {
            // Run once per week on the same day of week
            // For now, run every day. Can be enhanced to check specific day
            return '0 ' + minute + ' ' + hour + ' * * ?';
        } else if (automation.Schedule_Frequency__c == 'Monthly') {
            // Run once per month on the same day
            Integer day = automation.Execution_Time__c.day();
            return '0 ' + minute + ' ' + hour + ' ' + day + ' * ?';
        } else if (automation.Schedule_Frequency__c == 'On Demand') {
            // On demand automations are not scheduled
            return null;
        }
        
        System.debug('Unknown frequency: ' + automation.Schedule_Frequency__c);
        return null;
    }
    
    /**
     * @description Gets the schedule status for all automations
     * @return List of schedule status information
     */
    public static List<String> getScheduleStatus() {
        List<String> status = new List<String>();
        
        try {
            List<CronTrigger> jobs = [
                SELECT Id, CronJobDetail.Name, CronExpression, State, NextFireTime, PreviousFireTime
                FROM CronTrigger 
                WHERE CronJobDetail.Name LIKE 'Communication Automation - %'
                ORDER BY CronJobDetail.Name
            ];
            
            for (CronTrigger job : jobs) {
                String jobStatus = 'Job: ' + job.CronJobDetail.Name + 
                                 ' | State: ' + job.State + 
                                 ' | Next Fire: ' + job.NextFireTime +
                                 ' | Previous Fire: ' + job.PreviousFireTime;
                status.add(jobStatus);
            }
            
            if (jobs.isEmpty()) {
                status.add('No scheduled automation jobs found');
            }
            
        } catch (Exception e) {
            status.add('Error getting schedule status: ' + e.getMessage());
        }
        
        return status;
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
                WHERE Is_Active__c = true
                AND Execution_Time__c != null
                AND Schedule_Frequency__c != 'On Demand'
            ];
            
            System.debug('Rescheduling ' + activeAutomations.size() + ' automations');
            
            for (Communication_Automation__c automation : activeAutomations) {
                scheduleAutomation(automation);
            }
            
        } catch (Exception e) {
            System.debug('Error rescheduling automations: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }
}