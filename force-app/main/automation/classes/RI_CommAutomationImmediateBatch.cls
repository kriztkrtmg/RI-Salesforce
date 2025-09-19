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

            // Build the query for specific records (bypassing where clause)
            String targetQuery = RI_CommAutomationSchedulerHelper.buildTargetQuery(this.automation);

            // Replace the where clause with our specific record ID (always just 1 record)
            if (targetQuery.contains(' WHERE ')) {
                targetQuery =
                    targetQuery.substring(0, targetQuery.indexOf(' WHERE ')) +
                    ' WHERE Id = \'' +
                    this.recordId +
                    '\'';
            } else {
                targetQuery += ' WHERE Id = \'' + this.recordId + '\'';
            }

            Logger.info('Built immediate query: ' + targetQuery);

            return Database.getQueryLocator(targetQuery);
        } catch (Exception e) {
            Logger.error('Error in immediate batch start method: ' + e.getMessage(), e);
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
                return;
            }

            // Check if automation is active before processing
            if (!isAutomationActive()) {
                return;
            }

            // Process the records
            Set<String> successfullyProcessedRecordIds = processRecords(scope);

            // Create skipped automation records for successfully processed records
            createSkippedAutomationRecords(successfullyProcessedRecordIds);

            Logger.info(
                'Execute method completed - Processed: ' + this.recordsProcessed + ', Failed: ' + this.recordsFailed
            );
        } catch (Exception e) {
            Logger.error('Error in execute method: ' + e.getMessage(), e);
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
                // Update the automation's last execution time
                this.automation.Last_Execution_Time__c = DateTime.now();

                // For "Once" frequency, deactivate the automation after execution
                if (this.automation.Schedule_Frequency__c == 'Once') {
                    this.automation.Is_Active__c = false;
                    this.automation.Next_Execution_Time__c = null; // No next execution for "Once" automations
                    Logger.info('Deactivated "Once" frequency automation: ' + this.automation.Name);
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
        Set<String> successfullyProcessedRecordIds = new Set<String>();
        Logger.info('Processing ' + scope.size() + ' records for immediate execution');

        // Pre-collect all IDs and data needed for the entire scope
        Logger.info('Collecting bulk data for ' + scope.size() + ' records');
        Map<String, Object> bulkData = RI_CommAutomationSchedulerHelper.collectBulkData(scope, this.automation);

        // Collect email messages and tasks for bulk operations
        List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
        List<Task> tasksToInsert = new List<Task>();

        // Process each target record with pre-collected data
        Logger.info('Starting to process ' + scope.size() + ' records');

        for (sObject targetRecord : scope) {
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

            // Add record to successfully processed list
            successfullyProcessedRecordIds.add(recordId);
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
                }
            } catch (Exception e) {
                Logger.error('Exception sending bulk emails: ' + e.getMessage(), e);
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
                }
            } catch (Exception e) {
                Logger.error('Exception inserting bulk tasks: ' + e.getMessage(), e);
            }
        }

        return successfullyProcessedRecordIds;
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
