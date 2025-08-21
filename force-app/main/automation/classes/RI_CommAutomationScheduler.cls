/**
 * @description Scheduler for Communication Automation
 *              Handles scheduling and batch processing of a single communication automation
 * @author AI Assistant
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
            // Load the automation configuration
            loadAutomation();

            if (this.automation == null) {
                return Database.getQueryLocator('SELECT Id FROM Account WHERE Id = null');
            }

            // Build the query for target records
            String targetQuery = RI_CommAutomationSchedulerHelper.buildTargetQuery(this.automation);

            return Database.getQueryLocator(targetQuery);
        } catch (Exception e) {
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
            // Check onboarding automation toggle and filter records
            Date executionDate = Date.today();
            List<sObject> recordsToProcess = RI_SkippedAutomationHandler.processAutomationWithOnboardingCheck(
                this.automation,
                scope,
                executionDate
            );

            if (recordsToProcess.isEmpty()) {
                return;
            }

            // Pre-collect all IDs and data needed for the entire scope
            Map<String, Object> bulkData = RI_CommAutomationSchedulerHelper.collectBulkData(
                recordsToProcess,
                this.automation
            );

            // Process each target record with pre-collected data
            for (sObject targetRecord : recordsToProcess) {
                try {
                    Boolean success = RI_CommAutomationProcessingHelper.processTargetRecord(
                        targetRecord,
                        this.automation,
                        bulkData
                    );
                    if (success) {
                        this.recordsProcessed++;
                    } else {
                        this.recordsFailed++;
                    }
                } catch (Exception e) {
                    this.recordsFailed++;
                }
            }
        } catch (Exception e) {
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
            Logger.saveLog();
        } catch (Exception e) {
            return;
        }
    }

    /**
     * @description Loads the automation with all related records
     */
    private void loadAutomation() {
        this.automation = RI_CommAutomationSchedulerHelper.loadAutomation(this.automationId);
    }
}
