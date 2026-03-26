/**
 * @description Batch class for immediate automation execution
 *              Uses existing automation configuration but bypasses where clause for specific records
 * @author Binod Mishra
 * @date 2025-01-27
 */
public with sharing class RI_CommAutomationImmediateBatch implements Database.Batchable<sObject>, Database.Stateful {
    private Id automationId; // The automation to process
    private Communication_Automation__c automation; // The automation being processed
    private Id recordId; // Specific record to process immediately
    private Integer recordsProcessed = 0;
    private Integer recordsFailed = 0;

    /**
     * @description Constructor for immediate processing of specific record
     * @param automationId The ID of the automation to use
     * @param recordId The record ID to process immediately
     */
    public RI_CommAutomationImmediateBatch(Id automationId, Id recordId) {
        this.automationId = automationId;
        this.recordId = recordId;
    }

    /**
     * @description Batch start method - creates a query for the specific records
     * @param context The batchable context
     * @return Database.QueryLocator for target records
     */
    public Database.QueryLocator start(Database.BatchableContext context) {
        try {
            Logger.info(
                'Starting immediate batch execution for automation ID: ' +
                    this.automationId +
                    ' with ' +
                    this.recordId +
                    ' record'
            );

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

            // Build the query for specific record(s). For Policy Change, recordId is the Policy Id
            // (triggered from Policy page); we query policies so we process that one policy.
            String targetQuery;
            if (this.automation.Target_Object__c == 'VRNA__Change_Request_Endorsement__c') {
                String policyFieldList = RI_CommAutomationDataBuilder.buildDynamicFieldList('VRNA__Policy__c');
                targetQuery =
                    'SELECT ' +
                    policyFieldList +
                    ' FROM VRNA__Policy__c WHERE Id = \'' +
                    String.escapeSingleQuotes(String.valueOf(this.recordId)) +
                    '\'';
                Logger.info('Policy Change immediate: recordId is Policy Id, querying policy: ' + targetQuery);
            } else {
                targetQuery = RI_CommAutomationSchedulerHelper.buildTargetQuery(this.automation);
                if (targetQuery.contains(' WHERE ')) {
                    targetQuery =
                        targetQuery.substring(0, targetQuery.indexOf(' WHERE ')) +
                        ' WHERE Id = \'' +
                        String.escapeSingleQuotes(String.valueOf(this.recordId)) +
                        '\'';
                } else {
                    targetQuery += ' WHERE Id = \'' + String.escapeSingleQuotes(String.valueOf(this.recordId)) + '\'';
                }
            }

            Logger.info('Built immediate query: ' + targetQuery);
            Logger.saveLog();
            return Database.getQueryLocator(targetQuery);
        } catch (Exception e) {
            Logger.error('Error in immediate batch start method: ' + e.getMessage(), e);
            Logger.saveLog();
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
                'Execute method called with ' +
                    scope.size() +
                    ' records for immediate automation: ' +
                    (this.automation != null ? this.automation.Name : 'Unknown')
            );

            if (!validateScope(scope)) {
                Logger.info('No records in scope to process');
                Logger.saveLog();
                return;
            }

            // Check if automation is active before processing
            if (!isAutomationActive()) {
                Logger.info('Automation is inactive, skipping processing');
                Logger.saveLog();
                return;
            }

            // Apply producer eligibility filtering (same as scheduler)
            List<sObject> filteredScope = RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility(
                scope,
                this.automation.Target_Object__c
            );

            Logger.info(
                'After producer eligibility check: ' +
                    filteredScope.size() +
                    ' records remain (from ' +
                    scope.size() +
                    ' original records)'
            );

            if (filteredScope.isEmpty()) {
                Logger.info('No eligible records to process after producer filtering');
                Logger.saveLog();
                return;
            }

            // For immediate automations, bypass user activation filtering so that a user
            // who explicitly triggers "Run Now" does not depend on subscriber records.
            // The user-activation filter remains enforced for scheduled runs.
            Logger.info('Skipping user activation filtering for immediate automation: ' + this.automation.Id);

            // Process the records
            Set<String> successfullyProcessedRecordIds = processRecords(filteredScope);
            this.recordsProcessed += successfullyProcessedRecordIds.size();
            this.recordsFailed += (filteredScope.size() - successfullyProcessedRecordIds.size());

            // Create skipped automation records for successfully processed records
            createSkippedAutomationRecords(successfullyProcessedRecordIds);

            Logger.info(
                'Execute method completed - Processed: ' + this.recordsProcessed + ', Failed: ' + this.recordsFailed
            );
            Logger.saveLog();
        } catch (Exception e) {
            Logger.error('Error in execute method: ' + e.getMessage(), e);
            Logger.saveLog();
            return;
        }
    }

    private Boolean validateScope(List<sObject> scope) {
        if (scope == null || scope.isEmpty()) {
            Logger.info('No records in scope to process');
            return false;
        }
        return true;
    }

    /**
     * @description Batch finish method - updates automation status and logs completion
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

                // For "Once" frequency, deactivate the automation after execution
                if (
                    this.automation.Schedule_Frequency__c == 'Once' ||
                    this.automation.Schedule_Frequency__c == 'Immediate'
                ) {
                    this.automation.Is_Active__c = false;
                    this.automation.Next_Execution_Time__c = null; // No next execution for "Once" automations
                    Logger.info(
                        'Deactivated ' +
                            this.automation.Schedule_Frequency__c +
                            ' automation after immediate execution: ' +
                            this.automation.Name
                    );
                }

                update this.automation;
            }

            // Log the batch execution
            Logger.info(
                'Immediate batch completed for automation: ' +
                (this.automation != null ? this.automation.Name : 'Unknown')
            );
            Logger.info('Records processed: ' + this.recordsProcessed + ', Records failed: ' + this.recordsFailed);
            Logger.saveLog();
        } catch (Exception e) {
            Logger.error('Error in finish method: ' + e.getMessage(), e);
        }
    }

    /**
     * @description Loads the automation with all related records
     */
    private void loadAutomation() {
        this.automation = RI_CommAutomationSchedulerHelper.loadAutomation(this.automationId);
    }

    private Boolean isAutomationActive() {
        if (this.automation == null) {
            Logger.error('Automation is null, cannot check activity.');
            return false;
        }
        if (!this.automation.Is_Active__c) {
            Logger.info(
                'Automation is inactive, skipping processing. Automation: ' +
                    this.automation.Name +
                    ', Is_Active__c: ' +
                    this.automation.Is_Active__c
            );
            return false;
        }
        return true;
    }

    private Set<String> processRecords(List<sObject> scope) {
        return RI_CommAutomationBatchProcessor.processRecords(scope, this.automation);
    }

    private void createSkippedAutomationRecords(Set<String> successfullyProcessedRecordIds) {
        if (!successfullyProcessedRecordIds.isEmpty()) {
            Logger.info(
                'Creating skipped automation records for ' +
                    successfullyProcessedRecordIds.size() +
                    ' processed records'
            );

            // Use bulk processing instead of individual calls
            Date originalNextExecutionDate = RI_SkippedAutomationHandler.getNextExecutionDate(this.automation.Id);
            RI_SkippedAutomationHandler.bulkToggleSkippedAutomation(
                this.automation.Id,
                successfullyProcessedRecordIds,
                this.automation.Target_Object__c,
                originalNextExecutionDate,
                true // Set as active to skip this record
            );

            Logger.info(
                'Successfully created skipped automation records for ' +
                    successfullyProcessedRecordIds.size() +
                    ' processed records'
            );
        }
    }
}
