/**
 * @description Scheduler for Communication Automation
 *              Handles scheduling and batch processing of a single communication automation
 * @author Binod Mishra
 * @date 2025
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
            Logger.saveLog();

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
            List<sObject> recordsToProcess = scope;
            // Policy Change: query returns endorsements; resolve to policies and run same policy automation
            if (this.automation != null && this.automation.Target_Object__c == 'VRNA__Change_Request_Endorsement__c') {
                List<VRNA__Policy__c> policies = RI_CommAutomationSchedulerHelper.resolvePolicyChangeEndorsementsToPolicies(
                    scope
                );
                recordsToProcess = new List<sObject>();
                for (VRNA__Policy__c p : policies) {
                    recordsToProcess.add(p);
                }
            }

            RI_CommAutomationSchedulerProcessor.SchedulerProcessingResult result = RI_CommAutomationSchedulerProcessor.processRecords(
                recordsToProcess,
                this.automation,
                Date.today()
            );

            this.recordsProcessed += result.recordsProcessed;
            this.recordsFailed += result.recordsFailed;
        } catch (Exception e) {
            Logger.error('Error in execute method: ' + e.getMessage(), e);
        } finally {
            // Persist detailed processing logs for this batch execution
            Logger.saveLog();
        }
    }

    /**
     * @description Batch finish method - updates automation status and logs
     * @param context The batchable context
     */
    public void finish(Database.BatchableContext context) {
        try {
            if (this.automation != null) {
                // Deactivate skipped automation records that match today's execution date
                // This ensures records are not blocked for the next scheduled run
                try {
                    RI_SkippedAutomationHelper.deactivateSkippedRecordsForExecutionDate(
                        this.automation.Id,
                        Date.today()
                    );
                } catch (Exception e) {
                    Logger.error('Error deactivating skipped records: ' + e.getMessage(), e);
                }

                // Update the automation's last execution time
                this.automation.Last_Execution_Time__c = DateTime.now();
                // Anchor the catch-up window baseline — the next run computes its biz-day lookback from this timestamp.
                // Mirror touch-points: RI_CommAutomationSaveHelper (on create) and RI_CommAutomationLifecycleHelper.startAutomation (on restart).
                this.automation.Catchup_Baseline_Time__c = DateTime.now();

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
