/**
 * @description Scheduler for Communication Automation
 *              Handles scheduling and batch processing of a single communication automation
 * @author Binod Mishra
 */
public with sharing class RI_CommAutomationScheduler implements Schedulable, Database.Batchable<sObject>, Database.Stateful {
    private Id automationId; // The automation to process
    private Communication_Automation__c automation; // The automation being processed
    private Integer recordsProcessed = 0;
    private Integer recordsFailed = 0;

    /**
     * @description Constructor for processing specific automation
     * @param automationId The ID of the automation to process
     */
    public RI_CommAutomationScheduler(Id automationId) {
        this.automationId = automationId;
    }

    /**
     * @description Schedulable execute method - called by Salesforce scheduler
     * @param context The schedulable context
     */
    public void execute(SchedulableContext context) {
        try {
            // Process the specific automation
            Database.executeBatch(new RI_CommAutomationScheduler(this.automationId), 10);
        } catch (Exception e) {
            return;
        }
    }

    /**
     * @description Batch start method - queries target records based on automation configuration
     * @param context The batchable context
     * @return Database.QueryLocator for target records
     */
    public Database.QueryLocator start(Database.BatchableContext context) {
        try {
            Logger.info('Starting batch execution for automation ID: ' + this.automationId);

            // Load the automation configuration
            loadAutomation();

            if (this.automation == null) {
                Logger.error('Failed to load automation configuration for ID: ' + this.automationId);
                return Database.getQueryLocator('SELECT Id FROM Account WHERE Id = null');
            }

            Logger.info('Loaded automation: ' + this.automation.Name + ' (ID: ' + this.automation.Id + ')');
            Logger.info(
                'Automation status - Is_Active__c: ' +
                    this.automation.Is_Active__c +
                    ', Schedule_Frequency__c: ' +
                    this.automation.Schedule_Frequency__c
            );

            // Build the query for target records
            String targetQuery = RI_CommAutomationSchedulerHelper.buildTargetQuery(this.automation);
            Logger.info('Built target query: ' + targetQuery);

            return Database.getQueryLocator(targetQuery);
        } catch (Exception e) {
            Logger.error('Error in batch start method: ' + e.getMessage(), e);
            return Database.getQueryLocator('SELECT Id FROM Account WHERE Id = null');
        }
    }

    /**
     * @description Batch execute method - processes target records
     * @param context The batchable context
     * @param scope The list of target records to process
     */
    public void execute(Database.BatchableContext context, List<sObject> scope) {
        try {
            Logger.info(
                'Execute method called with ' + scope.size() + ' records for automation: ' + this.automation.Name
            );

            if (scope.isEmpty()) {
                Logger.info('No records in scope to process');
                return;
            }

            // Check if automation is active before processing
            if (this.automation != null && !this.automation.Is_Active__c) {
                Logger.info(
                    'Automation is inactive, skipping processing. Automation: ' +
                        this.automation.Name +
                        ', Is_Active__c: ' +
                        this.automation.Is_Active__c
                );
                return;
            }

            // Check onboarding automation toggle and filter records
            Date executionDate = Date.today();

            List<sObject> recordsToProcess = RI_SkippedAutomationHandler.processAutomationWithOnboardingCheck(
                this.automation,
                scope,
                executionDate
            );

            Logger.info('After onboarding check: ' + recordsToProcess.size() + ' records remain for processing');

            if (recordsToProcess.isEmpty()) {
                Logger.info('No records to process after filtering');
                return;
            }

            // Pre-collect all IDs and data needed for the entire scope
            Map<String, Object> bulkData = RI_CommAutomationSchedulerHelper.collectBulkData(
                recordsToProcess,
                this.automation
            );

            // Collect email messages and tasks for bulk operations
            List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
            List<Task> tasksToInsert = new List<Task>();

            // Process each target record with pre-collected data
            for (sObject targetRecord : recordsToProcess) {
                try {
                    String recordId = (String) targetRecord.get('Id');
                    Logger.info('Processing record: ' + recordId);

                    // Prepare email message if email automation is configured
                    Messaging.SingleEmailMessage emailMessage = RI_CommAutomationProcessingHelper.prepareEmailMessageForRecord(
                        targetRecord,
                        this.automation,
                        bulkData
                    );

                    if (emailMessage != null) {
                        emailMessages.add(emailMessage);
                    }

                    // Prepare tasks if task automation is configured
                    List<Task> recordTasks = RI_CommAutomationProcessingHelper.prepareTasksForRecord(
                        targetRecord,
                        this.automation,
                        bulkData
                    );

                    if (!recordTasks.isEmpty()) {
                        tasksToInsert.addAll(recordTasks);
                    }

                    // Process other automations (SMS, etc.)
                    Boolean success = RI_CommAutomationProcessingHelper.processTargetRecord(
                        targetRecord,
                        this.automation,
                        bulkData
                    );
                    if (success) {
                        this.recordsProcessed++;
                        Logger.info('Successfully processed record: ' + recordId);
                    } else {
                        this.recordsFailed++;
                        Logger.error('Failed to process record: ' + recordId);
                    }
                } catch (Exception e) {
                    String recordId = (String) targetRecord.get('Id');
                    this.recordsFailed++;
                    Logger.error('Exception processing record ' + recordId + ': ' + e.getMessage(), e);
                }
            }

            // Send all emails in bulk
            if (!emailMessages.isEmpty()) {
                try {
                    Logger.info('Sending ' + emailMessages.size() + ' emails in bulk');
                    Boolean emailSuccess = RI_CommAutomationEmailHelper.sendBulkEmails(emailMessages);
                    if (emailSuccess) {
                        Logger.info('Successfully sent ' + emailMessages.size() + ' emails in bulk');
                    } else {
                        Logger.error('Failed to send bulk emails');
                        this.recordsFailed += emailMessages.size();
                    }
                } catch (Exception e) {
                    Logger.error('Exception sending bulk emails: ' + e.getMessage(), e);
                    this.recordsFailed += emailMessages.size();
                }
            }

            // Insert all tasks in bulk
            if (!tasksToInsert.isEmpty()) {
                try {
                    Logger.info('Inserting ' + tasksToInsert.size() + ' tasks in bulk');
                    Boolean taskSuccess = RI_CommAutomationTaskHelper.insertBulkTasks(tasksToInsert);
                    if (taskSuccess) {
                        Logger.info('Successfully inserted ' + tasksToInsert.size() + ' tasks in bulk');
                    } else {
                        Logger.error('Failed to insert bulk tasks');
                        this.recordsFailed += tasksToInsert.size();
                    }
                } catch (Exception e) {
                    Logger.error('Exception inserting bulk tasks: ' + e.getMessage(), e);
                    this.recordsFailed += tasksToInsert.size();
                }
            }

            Logger.info(
                'Execute method completed - Processed: ' + this.recordsProcessed + ', Failed: ' + this.recordsFailed
            );
        } catch (Exception e) {
            Logger.error('Error in execute method: ' + e.getMessage(), e);
            return;
        }
    }

    /**
     * @description Batch finish method - updates automation status and logs
     * @param context The batchable context
     */
    public void finish(Database.BatchableContext context) {
        try {
            if (this.automation != null) {
                // Update the automation's last execution time
                this.automation.Last_Execution_Time__c = DateTime.now();

                // Get the next execution time from the scheduled job
                this.automation.Next_Execution_Time__c = RI_CommAutomationProcessingHelper.getNextExecutionTimeFromJob(
                    this.automation
                );

                // For "Once" frequency, deactivate the automation after execution
                if (this.automation.Schedule_Frequency__c == 'Once') {
                    this.automation.Is_Active__c = false;
                    this.automation.Next_Execution_Time__c = null; // No next execution for "Once" automations

                    // Remove the scheduled job from the scheduler
                    try {
                        RI_CommAutomationSchedulerUtils.removeAutomationSchedule(this.automation.Id);
                    } catch (Exception e) {
                        Logger.error('Error removing automation schedule: ' + e.getMessage());
                    }
                }

                update this.automation;
            }

            // Log the batch execution
            Logger.info(
                'Batch completed for automation: ' + (this.automation != null ? this.automation.Name : 'Unknown')
            );
            Logger.info('Records processed: ' + this.recordsProcessed + ', Records failed: ' + this.recordsFailed);
        } catch (Exception e) {
            Logger.error('Error in finish method: ' + e.getMessage(), e);
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Loads the automation with all related records
     */
    private void loadAutomation() {
        this.automation = RI_CommAutomationSchedulerHelper.loadAutomation(this.automationId);
    }
}
