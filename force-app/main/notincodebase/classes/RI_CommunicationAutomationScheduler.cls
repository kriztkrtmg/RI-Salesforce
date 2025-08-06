/**
 * @description Scheduler and Batch class for the communication automation engine.
 * This class runs the automation engine at scheduled times throughout the day.
 * Implements both Schedulable and Batchable for efficient processing.
 * 
 * @author Binod Mishra
 * @date 2025-01-27
 */
public with sharing class RI_CommunicationAutomationScheduler implements Schedulable, Database.Batchable<sObject>, Database.Stateful {
    
    private Id automationId;
    private DateTime executionTime;
    private Integer recordsProcessed = 0;
    private Integer recordsFailed = 0;
    private Communication_Automation__c automation;
    
    /**
     * @description Default constructor for general scheduling
     */
    public RI_CommunicationAutomationScheduler() {}
    
    /**
     * @description Constructor for scheduling a specific automation
     * @param automationId The ID of the automation to process
     */
    public RI_CommunicationAutomationScheduler(Id automationId) {
        this.automationId = automationId;
    }
    
    /**
     * @description Constructor for batch processing with specific execution time
     * @param executionTime The time to check for automations
     */
    public RI_CommunicationAutomationScheduler(DateTime executionTime) {
        this.executionTime = executionTime;
    }
    
    /**
     * @description Execute method called by the scheduler
     * @param context The scheduler context
     */
    public void execute(SchedulableContext context) {
        try {
            DateTime now = DateTime.now();
            Logger.info('Communication Automation Scheduler started at: ' + now);
            
            if (automationId != null) {
                // Process a specific automation
                processSpecificAutomation(automationId);
            } else {
                // Start batch processing for all automations
                Database.executeBatch(new RI_CommunicationAutomationScheduler(now), 10);
            }
            
            Logger.info('Communication Automation Scheduler completed at: ' + DateTime.now());
            
        } catch (Exception e) {
            Logger.error('Error in Communication Automation Scheduler: ' + e.getMessage(), e);
        } finally {
            Logger.saveLog();
        }
    }
    
        /**
     * @description Batch start method - queries target records for the specific automation
     * @param context The batchable context
     * @return Database.QueryLocator The query locator for target records
     */
    public Database.QueryLocator start(Database.BatchableContext context) {
        Logger.info('Communication Automation Batch started for automation: ' + automationId);
        
        // Load the automation with all related records
        loadAutomation();
        
        if (automation == null) {
            Logger.error('Automation not found or not active: ' + automationId);
            return Database.getQueryLocator('SELECT Id FROM Communication_Automation__c WHERE Id = null');
        }
        
        // Build dynamic query based on automation's target object and where clause
        String targetQuery = buildTargetQuery();
        Logger.info('Target query: ' + targetQuery);
        
        return Database.getQueryLocator(targetQuery);
    }
    
    /**
     * @description Batch execute method - processes each target record
     * @param context The batchable context
     * @param scope The list of target records to process
     */
    public void execute(Database.BatchableContext context, List<sObject> scope) {
        try {
            if (automation == null) {
                Logger.error('Automation not loaded in batch execute');
                return;
            }
            
            Logger.info('Processing ' + scope.size() + ' target records for automation: ' + automation.Name);
            
            // Process each target record
            for (sObject targetRecord : scope) {
                try {
                    // Process the target record with the automation
                    processTargetRecord(targetRecord);
                    recordsProcessed++;
                } catch (Exception e) {
                    Logger.error('Error processing target record ' + targetRecord.Id + ' for automation ' + automation.Name + ': ' + e.getMessage(), e);
                    recordsFailed++;
                }
            }
            
        } catch (Exception e) {
            Logger.error('Error in batch execute: ' + e.getMessage(), e);
        }
    }
    
    /**
     * @description Batch finish method - logs completion statistics and updates automation
     * @param context The batchable context
     */
    public void finish(Database.BatchableContext context) {
        Logger.info('Communication Automation Batch completed for automation: ' + automationId);
        Logger.info('Records processed: ' + recordsProcessed);
        Logger.info('Records failed: ' + recordsFailed);
        
        // Update automation's last execution time
        if (automation != null && recordsProcessed > 0) {
            try {
                automation.Last_Execution_Time__c = DateTime.now();
                
                // For "Once" frequency, deactivate the automation after execution
                if (automation.Schedule_Frequency__c == 'Once') {
                    automation.Is_Active__c = false;
                    Logger.info('Deactivating "Once" automation after execution: ' + automation.Name);
                    
                    // Remove the scheduled job from the scheduler
                    try {
                        RI_CommAutomationScheduler.removeAutomationSchedule(automation.Id);
                        Logger.info('Successfully removed "Once" automation from scheduler: ' + automation.Name);
                    } catch (Exception e) {
                        Logger.error('Error removing "Once" automation from scheduler: ' + e.getMessage(), e);
                    }
                }
                
                update automation;
                
            } catch (Exception e) {
                Logger.error('Error updating automation after batch completion: ' + e.getMessage(), e);
            }
        }
        
        Logger.saveLog();
    }
    
    /**
     * @description Determines if an automation should be processed at the current time
     * @param automation The automation to check
     * @param currentTime The current time
     * @return True if the automation should be processed
     */
    private Boolean shouldProcessAutomation(Communication_Automation__c automation, DateTime currentTime) {
        if (automation.Execution_Time__c == null) {
            return false;
        }
        
        // Extract hour and minute from execution time
        Integer executionHour = automation.Execution_Time__c.hour();
        Integer executionMinute = automation.Execution_Time__c.minute();
        
        // Check if current time matches execution time
        Boolean timeMatches = (currentTime.hour() == executionHour && currentTime.minute() == executionMinute);
        
        if (!timeMatches) {
            return false;
        }
        
        // Check frequency constraints
        if (automation.Schedule_Frequency__c == 'Once') {
            // For "Once" frequency, check if it's the exact date and time
            // Also ensure it hasn't been executed before (Last_Execution_Time__c should be null)
            Boolean dateTimeMatches = currentTime.year() == automation.Execution_Time__c.year() &&
                   currentTime.month() == automation.Execution_Time__c.month() &&
                   currentTime.day() == automation.Execution_Time__c.day() &&
                   currentTime.hour() == executionHour &&
                   currentTime.minute() == executionMinute;
            
            // Only process if it's the exact time AND hasn't been executed before
            return dateTimeMatches && automation.Last_Execution_Time__c == null;
        } else if (automation.Schedule_Frequency__c == 'Daily') {
            return true; // Run every day at the specified time
        } else if (automation.Schedule_Frequency__c == 'Weekly') {
            // Run once per week on the same day of week
            return true; // For now, run every day. Can be enhanced to check specific day
        } else if (automation.Schedule_Frequency__c == 'Monthly') {
            // Run once per month on the same day
            return currentTime.day() == automation.Execution_Time__c.day();
        } else if (automation.Schedule_Frequency__c == 'On Demand') {
            return false; // On demand automations are triggered manually
        }
        
        return false;
    }
    
    /**
     * @description Processes a specific automation by ID
     * @param automationId The ID of the automation to process
     */
    private void processSpecificAutomation(Id automationId) {
        try {
            // Query the specific automation with all related records
            List<Communication_Automation__c> automations = [
                SELECT Id, Name, Target_Object__c, Lifecycle_Stage__c, Schedule_Frequency__c,
                       Execution_Time__c, Is_Active__c, Description__c, Where_Clause__c, Last_Execution_Time__c,
                       (SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c FROM Email_Automations__r),
                       (SELECT Id, SMS_Template__c, Recipient_Type__c, Phone_Field__c, Custom_Message__c FROM SMS_Automations__r),
                       (SELECT Id, Task_Subject__c, Task_Description__c, Task_Type__c, Task_Priority__c, Assignee_Type__c, Assignee_Field__c FROM Task_Automations__r)
                FROM Communication_Automation__c
                WHERE Id = :automationId
                AND Is_Active__c = true
                LIMIT 1
            ];
            
            if (automations.isEmpty()) {
                Logger.info('Automation not found or not active: ' + automationId);
                return;
            }
            
            Communication_Automation__c automation = automations[0];
            Logger.info('Processing specific automation: ' + automation.Name);
            
            // Process the automation
            RI_CommunicationAutomationEngine.processAutomation(automation);
            
        } catch (Exception e) {
            Logger.error('Error processing specific automation ' + automationId + ': ' + e.getMessage(), e);
        }
    }
    
    /**
     * @description Loads the automation with all related records
     */
    private void loadAutomation() {
        try {
            List<Communication_Automation__c> automations = [
                SELECT Id, Name, Target_Object__c, Lifecycle_Stage__c, Schedule_Frequency__c,
                       Execution_Time__c, Is_Active__c, Description__c, Where_Clause__c, Last_Execution_Time__c,
                       (SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c FROM Email_Automations__r),
                       (SELECT Id, SMS_Template__c, Recipient_Type__c, Phone_Field__c, Custom_Message__c FROM SMS_Automations__r),
                       (SELECT Id, Task_Subject__c, Task_Description__c, Task_Type__c, Task_Priority__c, Assignee_Type__c, Assignee_Field__c FROM Task_Automations__r)
                FROM Communication_Automation__c
                WHERE Id = :automationId
                AND Is_Active__c = true
                LIMIT 1
            ];
            
            if (!automations.isEmpty()) {
                this.automation = automations[0];
                Logger.info('Loaded automation: ' + automation.Name);
            }
            
        } catch (Exception e) {
            Logger.error('Error loading automation: ' + e.getMessage(), e);
        }
    }
    
    /**
     * @description Builds dynamic query for target records based on automation configuration
     * @return String The SOQL query for target records
     */
    private String buildTargetQuery() {
        if (automation == null || String.isBlank(automation.Target_Object__c)) {
            return 'SELECT Id FROM Communication_Automation__c WHERE Id = null';
        }
        
        String targetObject = automation.Target_Object__c;
        String whereClause = automation.Where_Clause__c;
        
        // Build the base query
        String query = 'SELECT Id, Name';
        
        // Add fields based on automation type
        if (!automation.Email_Automations__r.isEmpty()) {
            Email_Automation__c emailAuto = automation.Email_Automations__r[0];
            if (String.isNotBlank(emailAuto.Contact_Field__c)) {
                query += ', ' + emailAuto.Contact_Field__c;
            }
        }
        
        if (!automation.SMS_Automations__r.isEmpty()) {
            SMS_Automation__c smsAuto = automation.SMS_Automations__r[0];
            if (String.isNotBlank(smsAuto.Phone_Field__c)) {
                query += ', ' + smsAuto.Phone_Field__c;
            }
        }
        
        if (!automation.Task_Automations__r.isEmpty()) {
            Task_Automation__c taskAuto = automation.Task_Automations__r[0];
            if (String.isNotBlank(taskAuto.Assignee_Field__c)) {
                query += ', ' + taskAuto.Assignee_Field__c;
            }
        }
        
        query += ' FROM ' + targetObject;
        
        // Add where clause if specified
        if (String.isNotBlank(whereClause)) {
            query += ' WHERE ' + whereClause;
        }
        
        return query;
    }
    
    /**
     * @description Processes a single target record with the automation
     * @param targetRecord The target record to process
     */
    private void processTargetRecord(sObject targetRecord) {
        try {
            // Process email automation if configured
            if (!automation.Email_Automations__r.isEmpty()) {
                processEmailAutomation(targetRecord);
            }
            
            // Process SMS automation if configured
            if (!automation.SMS_Automations__r.isEmpty()) {
                processSMSAutomation(targetRecord);
            }
            
            // Process task automation if configured
            if (!automation.Task_Automations__r.isEmpty()) {
                processTaskAutomation(targetRecord);
            }
            
        } catch (Exception e) {
            Logger.error('Error processing target record ' + targetRecord.Id + ': ' + e.getMessage(), e);
            throw e;
        }
    }
    
    /**
     * @description Processes email automation for a target record
     * @param targetRecord The target record
     */
    private void processEmailAutomation(sObject targetRecord) {
        // TODO: Implement email sending logic
        Logger.info('Processing email automation for record: ' + targetRecord.Id);
    }
    
    /**
     * @description Processes SMS automation for a target record
     * @param targetRecord The target record
     */
    private void processSMSAutomation(sObject targetRecord) {
        // TODO: Implement SMS sending logic
        Logger.info('Processing SMS automation for record: ' + targetRecord.Id);
    }
    
    /**
     * @description Processes task automation for a target record
     * @param targetRecord The target record
     */
    private void processTaskAutomation(sObject targetRecord) {
        // TODO: Implement task creation logic
        Logger.info('Processing task automation for record: ' + targetRecord.Id);
    }
    
    /**
     * @description Gets automations that should be processed at the current time
     * @param currentTime The current time to check against
     * @return List of automations to process
     */
    private List<Communication_Automation__c> getAutomationsToProcess(DateTime currentTime) {
        // Get all active automations
        List<Communication_Automation__c> automations = [
            SELECT Id, Name, Target_Object__c, Lifecycle_Stage__c, Schedule_Frequency__c,
                   Execution_Time__c, Is_Active__c, Description__c, Where_Clause__c, Last_Execution_Time__c
            FROM Communication_Automation__c
            WHERE Is_Active__c = true
        ];
        
        List<Communication_Automation__c> automationsToProcess = new List<Communication_Automation__c>();
        
        for (Communication_Automation__c automation : automations) {
            // For "Once" frequency, include if it hasn't been executed yet and matches the time
            if (automation.Schedule_Frequency__c == 'Once') {
                if (automation.Last_Execution_Time__c == null && shouldProcessAutomation(automation, currentTime)) {
                    automationsToProcess.add(automation);
                }
            } else if (shouldProcessAutomation(automation, currentTime)) {
                automationsToProcess.add(automation);
            }
        }
        
        return automationsToProcess;
    }
    
    /**
     * @description Schedules the automation engine to run every hour
     * This method should be called once to set up the hourly schedule
     */
    public static void scheduleHourlyExecution() {
        try {
            // Schedule to run every hour at the top of the hour
            String cronExpression = '0 0 * * * ?'; // Every hour at minute 0
            
            // Check if already scheduled
            List<CronTrigger> existingJobs = [
                SELECT Id, CronExpression, State 
                FROM CronTrigger 
                WHERE CronJobDetail.Name LIKE 'Communication Automation Scheduler%'
                AND State IN ('WAITING', 'ACQUIRED', 'EXECUTING')
            ];
            
            if (existingJobs.isEmpty()) {
                // Schedule the job
                String jobId = System.schedule('Communication Automation Scheduler', cronExpression, new RI_CommunicationAutomationScheduler());
                Logger.info('Communication Automation Scheduler scheduled with job ID: ' + jobId);
        } else {
                Logger.info('Communication Automation Scheduler already scheduled');
            }
            
        } catch (Exception e) {
            Logger.error('Error scheduling Communication Automation Scheduler: ' + e.getMessage(), e);
        } finally {
            Logger.saveLog();
        }
    }
    
    /**
     * @description Schedules the automation engine to run at specific times
     * This method allows for more granular control over execution times
     */
    public static void scheduleSpecificTimes() {
        try {
            // Schedule for common business hours
            List<String> executionTimes = new List<String>{
                '06:00', '07:00', '08:00', '10:00', '11:00', 
                '12:00', '13:00', '14:00', '15:00', '16:00', '17:00', '18:00'
            };
            
            for (String timeStr : executionTimes) {
                scheduleForSpecificTime(timeStr);
            }
            
        } catch (Exception e) {
            System.debug('Error scheduling specific times: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }
    
    /**
     * @description Schedules the automation engine to run at a specific time
     * @param timeString Time in HH:mm format
     */
    private static void scheduleForSpecificTime(String timeString) {
        try {
            String[] timeParts = timeString.split(':');
            Integer hour = Integer.valueOf(timeParts[0]);
            Integer minute = Integer.valueOf(timeParts[1]);
            
            // Create cron expression for specific time
            String cronExpression = '0 ' + minute + ' ' + hour + ' * * ?';
            
            // Check if already scheduled for this time
            String jobName = 'Communication Automation Scheduler - ' + timeString;
            List<CronTrigger> existingJobs = [
                SELECT Id, CronExpression, State 
                FROM CronTrigger 
                WHERE CronJobDetail.Name = :jobName
                AND State IN ('WAITING', 'ACQUIRED', 'EXECUTING')
            ];
            
            if (existingJobs.isEmpty()) {
                // Schedule the job
                String jobId = System.schedule(jobName, cronExpression, new RI_CommunicationAutomationScheduler());
                System.debug('Scheduled ' + jobName + ' with job ID: ' + jobId);
            } else {
                System.debug(jobName + ' already scheduled');
            }
            
        } catch (Exception e) {
            System.debug('Error scheduling for time ' + timeString + ': ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }
    
    /**
     * @description Removes all scheduled jobs for the communication automation
     */
    public static void removeAllSchedules() {
        try {
            List<CronTrigger> jobs = [
                SELECT Id, CronJobDetail.Name 
                FROM CronTrigger 
                WHERE CronJobDetail.Name LIKE 'Communication Automation Scheduler%'
                AND State IN ('WAITING', 'ACQUIRED', 'EXECUTING')
            ];
            
            for (CronTrigger job : jobs) {
                System.abortJob(job.Id);
                System.debug('Aborted job: ' + job.CronJobDetail.Name);
            }
            
            System.debug('Removed ' + jobs.size() + ' scheduled jobs');
            
        } catch (Exception e) {
            System.debug('Error removing schedules: ' + e.getMessage());
            System.debug('Exception: ' + e.getStackTraceString());
        }
    }
    
    /**
     * @description Gets the status of all scheduled jobs
     * @return List of job status information
     */
    public static List<String> getScheduleStatus() {
        List<String> status = new List<String>();
        
        try {
            List<CronTrigger> jobs = [
                SELECT Id, CronJobDetail.Name, CronExpression, State, NextFireTime, PreviousFireTime
                FROM CronTrigger 
                WHERE CronJobDetail.Name LIKE 'Communication Automation Scheduler%'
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
                status.add('No scheduled jobs found');
            }
            
        } catch (Exception e) {
            status.add('Error getting schedule status: ' + e.getMessage());
        }
        
        return status;
    }
}