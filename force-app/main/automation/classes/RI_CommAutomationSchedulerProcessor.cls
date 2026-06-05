/**
 * @description Helper class for processing scheduler automation records
 *              Handles bulk processing of records with email, task, and other automation types
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_CommAutomationSchedulerProcessor {
    /**
     * @description Processes a batch of records for scheduler automation execution
     * @param scope List of records to process
     * @param automation The automation configuration
     * @param executionDate The execution date
     * @return SchedulerProcessingResult Result containing processing statistics
     */
    public static SchedulerProcessingResult processRecords(
        List<sObject> scope,
        Communication_Automation__c automation,
        Date executionDate
    ) {
        Logger.info('Execute method called with ' + scope.size() + ' records for automation: ' + automation.Name);

        if (scope.isEmpty()) {
            Logger.info('No records in scope to process');
            return new SchedulerProcessingResult(0, 0);
        }

        // Check if automation is active before processing
        if (!isAutomationActive(automation)) {
            return new SchedulerProcessingResult(0, 0);
        }

        // Check onboarding automation toggle and filter records
        List<sObject> recordsToProcess = filterRecordsForProcessing(scope, automation, executionDate);

        if (recordsToProcess.isEmpty()) {
            Logger.info('No records to process after filtering');
            return new SchedulerProcessingResult(0, 0);
        }

        // Process records with bulk data collection
        return processRecordsWithBulkData(recordsToProcess, automation);
    }

    /**
     * @description Checks if automation is active
     * @param automation The automation configuration
     * @return Boolean True if active
     */
    private static Boolean isAutomationActive(Communication_Automation__c automation) {
        if (automation != null && !automation.Is_Active__c) {
            Logger.info(
                'Automation is inactive, skipping processing. Automation: ' +
                    automation.Name +
                    ', Is_Active__c: ' +
                    automation.Is_Active__c
            );
            return false;
        }
        return true;
    }

    /**
     * @description Filters records for processing based on onboarding check, producer eligibility, and user activations
     * @param scope List of records to filter
     * @param automation The automation configuration
     * @param executionDate The execution date
     * @return List<sObject> Filtered records
     */
    private static List<sObject> filterRecordsForProcessing(
        List<sObject> scope,
        Communication_Automation__c automation,
        Date executionDate
    ) {
        // First filter by skipped automation and onboarding check
        List<sObject> recordsToProcess = RI_SkippedAutomationHandler.processAutomationWithOnboardingCheck(
            automation,
            scope,
            executionDate
        );

        Logger.info('After onboarding check: ' + recordsToProcess.size() + ' records remain for processing');

        // Idempotency guard: drop records already successfully processed in current period
        // (Daily=today, Weekly=this week, Monthly=this month). Prevents repeat sends if the
        // batch fires more than once within the same period.
        recordsToProcess = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(automation, recordsToProcess);
        Logger.info('After already-processed filter: ' + recordsToProcess.size() + ' records remain for processing');

        // Apply producer-level communication eligibility check based on target object
        if (recordsToProcess.isEmpty()) {
            Logger.info('No records to process after already-processed filter');
            return recordsToProcess;
        }

        // Reuse the public filterRecordsByProducerEligibility method
        recordsToProcess = filterRecordsByProducerEligibility(recordsToProcess, automation.Target_Object__c);
        Logger.info('After producer eligibility check: ' + recordsToProcess.size() + ' records remain');

        // Apply user activation filtering
        if (recordsToProcess.isEmpty()) {
            Logger.info('No records to process after producer eligibility check');
            return recordsToProcess;
        }

        recordsToProcess = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
            recordsToProcess,
            automation
        );
        Logger.info('After user activation filtering: ' + recordsToProcess.size() + ' records remain');

        return recordsToProcess;
    }

    /**
     * @description Filters records by producer eligibility only (for validation purposes)
     * @param records List of records to filter
     * @param targetObject The target object type
     * @return List<sObject> Filtered records
     */
    public static List<sObject> filterRecordsByProducerEligibility(List<sObject> records, String targetObject) {
        if (records == null || records.isEmpty()) {
            return new List<sObject>();
        }

        switch on targetObject {
            when 'VRNA__Policy__c' {
                List<VRNA__Policy__c> eligiblePolicies = RI_CommAutomationEligibilityHelper.filterPoliciesByProducerEligibility(
                    (List<VRNA__Policy__c>) records
                );
                return (List<sObject>) eligiblePolicies;
            }
            when 'VRNA__Change_Request_Endorsement__c' {
                // Policy Change automation: records are already resolved to policies
                List<VRNA__Policy__c> eligiblePolicies = RI_CommAutomationEligibilityHelper.filterPoliciesByProducerEligibility(
                    (List<VRNA__Policy__c>) records
                );
                return (List<sObject>) eligiblePolicies;
            }
            when 'Account' {
                List<Account> eligibleAccounts = RI_CommAutomationEligibilityHelper.filterAccountsByProducerEligibility(
                    (List<Account>) records
                );
                return (List<sObject>) eligibleAccounts;
            }
            when else {
                return records;
            }
        }
    }

    /**
     * @description Processes records with bulk data collection
     * @param recordsToProcess List of records to process
     * @param automation The automation configuration
     * @return SchedulerProcessingResult Result containing processing statistics
     */
    private static SchedulerProcessingResult processRecordsWithBulkData(
        List<sObject> recordsToProcess,
        Communication_Automation__c automation
    ) {
        // Pre-collect all IDs and data needed for the entire scope
        Map<String, Object> bulkData = RI_CommAutomationSchedulerHelper.collectBulkData(recordsToProcess, automation);

        // Process records and collect automation items
        SchedulerProcessingResult result = processRecordsWithAutomation(recordsToProcess, automation, bulkData);

        // Create a map of target records for logging
        Map<String, sObject> targetRecordsMap = new Map<String, sObject>();
        for (sObject record : recordsToProcess) {
            targetRecordsMap.put((String) record.get('Id'), record);
        }

        // Execute bulk operations with logging
        executeBulkOperations(
            result.emailMessages,
            result.tasksToInsert,
            result.smsDetailWrappers,
            result,
            automation,
            targetRecordsMap
        );

        // When no emails/tasks/SMS were sent, write per-record or single run-summary log so run history shows the execution
        Boolean noCommunications =
            result.emailMessages.isEmpty() &&
            result.tasksToInsert.isEmpty() &&
            result.smsDetailWrappers.isEmpty();
        if (noCommunications && (result.recordsProcessed > 0 || result.recordsFailed > 0)) {
            List<RI_CommAutomationProcessingHelper.RecordSkipInfo> reasonsToLog = result.recordSkipReasons != null &&
                !result.recordSkipReasons.isEmpty()
                ? result.recordSkipReasons
                : buildFallbackSkipReasons(targetRecordsMap);
            if (!reasonsToLog.isEmpty()) {
                RI_CommAutomationLoggingHelper.logRunSummaryPerRecord(automation, reasonsToLog, targetRecordsMap);
            } else {
                RI_CommAutomationLoggingHelper.logRunSummaryWhenNoCommunications(
                    automation,
                    result.recordsProcessed,
                    result.recordsFailed
                );
            }
        }

        Logger.info(
            'Execute method completed - Processed: ' + result.recordsProcessed + ', Failed: ' + result.recordsFailed
        );

        return result;
    }

    /**
     * @description Processes records and collects automation items
     * @param recordsToProcess List of records to process
     * @param automation The automation configuration
     * @param bulkData Pre-collected bulk data
     * @return SchedulerProcessingResult Result containing email messages, tasks, and processing statistics
     */
    private static SchedulerProcessingResult processRecordsWithAutomation(
        List<sObject> recordsToProcess,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        // Process each target record with pre-collected data
        RI_CommAutomationProcessingHelper.BatchRecordProcessingResult result = RI_CommAutomationProcessingHelper.processMultipleRecords(
            recordsToProcess,
            automation,
            bulkData
        );

        return new SchedulerProcessingResult(
            result.recordsProcessed,
            result.recordsFailed,
            result.emailMessages,
            result.tasks,
            result.smsDetailWrappers,
            result.recordSkipReasons != null
                ? result.recordSkipReasons
                : new List<RI_CommAutomationProcessingHelper.RecordSkipInfo>()
        );
    }

    /**
     * @description Fallback when recordSkipReasons was not populated: build one skip reason per processed record
     *              so run history still shows per-record entries (e.g. "No communication sent").
     */
    private static List<RI_CommAutomationProcessingHelper.RecordSkipInfo> buildFallbackSkipReasons(
        Map<String, sObject> targetRecordsMap
    ) {
        List<RI_CommAutomationProcessingHelper.RecordSkipInfo> reasons = new List<RI_CommAutomationProcessingHelper.RecordSkipInfo>();
        if (targetRecordsMap == null || targetRecordsMap.isEmpty()) {
            return reasons;
        }
        for (String recordId : targetRecordsMap.keySet()) {
            reasons.add(new RI_CommAutomationProcessingHelper.RecordSkipInfo(recordId, 'No communication sent'));
        }
        return reasons;
    }

    /**
     * @description Executes bulk operations for emails, tasks, and SMS messages
     * @param emailMessages List of email messages to send
     * @param tasksToInsert List of tasks to insert
     * @param smsDetailWrappers List of SMS detail wrappers to send
     * @param result Processing result to update with failure counts
     * @param automation The automation configuration for logging
     * @param targetRecordsMap Map of target record IDs to records for logging
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void executeBulkOperations(
        List<Messaging.SingleEmailMessage> emailMessages,
        List<Task> tasksToInsert,
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers,
        SchedulerProcessingResult result,
        Communication_Automation__c automation,
        Map<String, sObject> targetRecordsMap
    ) {
        // Send all emails in bulk
        if (!emailMessages.isEmpty()) {
            sendBulkEmails(emailMessages, result, automation, targetRecordsMap);
        }

        // Insert all tasks in bulk
        if (!tasksToInsert.isEmpty()) {
            insertBulkTasks(tasksToInsert, result, automation);
        }

        // Send all SMS messages in bulk
        if (!smsDetailWrappers.isEmpty()) {
            sendBulkSMSMessages(smsDetailWrappers, result, automation);
        }
    }

    /**
     * @description Sends bulk emails
     * @param emailMessages List of email messages to send
     * @param result Processing result to update with failure counts
     * @param automation The automation configuration for logging
     * @param targetRecordsMap Map of target record IDs to records for logging
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void sendBulkEmails(
        List<Messaging.SingleEmailMessage> emailMessages,
        SchedulerProcessingResult result,
        Communication_Automation__c automation,
        Map<String, sObject> targetRecordsMap
    ) {
        try {
            Logger.info('Sending ' + emailMessages.size() + ' emails in bulk');
            Messaging.SendEmailResult[] emailResults = RI_CommAutomationEmailProcessor.sendBulkEmailsWithResults(
                emailMessages
            );

            // Log email results to RI_Log__c
            RI_CommAutomationLoggingHelper.logEmailResults(emailResults, automation, targetRecordsMap);

            // Check for failures
            Boolean anyFailed = false;
            for (Messaging.SendEmailResult emailResult : emailResults) {
                if (!emailResult.isSuccess()) {
                    anyFailed = true;
                    result.recordsFailed++;
                }
            }

            if (!anyFailed) {
                Logger.info('Successfully sent ' + emailMessages.size() + ' emails in bulk');
            } else {
                Logger.error('Some emails failed to send');
            }
        } catch (Exception e) {
            Logger.error('Exception sending bulk emails: ' + e.getMessage(), e);
            result.recordsFailed += emailMessages.size();
        }
    }

    /**
     * @description Inserts bulk tasks
     * @param tasksToInsert List of tasks to insert
     * @param result Processing result to update with failure counts
     * @param automation The automation configuration for logging
     */
    private static void insertBulkTasks(
        List<Task> tasksToInsert,
        SchedulerProcessingResult result,
        Communication_Automation__c automation
    ) {
        try {
            Logger.info('Inserting ' + tasksToInsert.size() + ' tasks in bulk');
            Database.SaveResult[] taskResults = RI_CommAutomationTaskHelper.insertBulkTasksWithResults(tasksToInsert);

            // Log task results to RI_Log__c
            RI_CommAutomationLoggingHelper.logTaskResults(tasksToInsert, taskResults, automation);

            // Check for failures
            Boolean anyFailed = false;
            for (Database.SaveResult taskResult : taskResults) {
                if (!taskResult.isSuccess()) {
                    anyFailed = true;
                    result.recordsFailed++;
                }
            }

            if (!anyFailed) {
                Logger.info('Successfully inserted ' + tasksToInsert.size() + ' tasks in bulk');
            } else {
                Logger.error('Some tasks failed to insert');
            }
        } catch (Exception e) {
            Logger.error('Exception inserting bulk tasks: ' + e.getMessage(), e);
            result.recordsFailed += tasksToInsert.size();
        }
    }

    /**
     * @description Sends bulk SMS messages using Twilio service
     * @param smsDetailWrappers List of SMS detail wrappers to send
     * @param result Processing result to update with failure counts
     * @param automation The automation configuration for logging
     */
    private static void sendBulkSMSMessages(
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers,
        SchedulerProcessingResult result,
        Communication_Automation__c automation
    ) {
        try {
            Logger.info('Sending ' + smsDetailWrappers.size() + ' SMS messages in bulk');

            // Use the SMS helper to send bulk SMS messages with Event creation
            Integer smsSent = RI_CommAutomationSMSHelper.sendBulkSMSMessages(smsDetailWrappers);

            // Log SMS results to RI_Log__c
            RI_CommAutomationLoggingHelper.logSMSResults(smsDetailWrappers, automation, smsSent);

            if (smsSent > 0) {
                Logger.info('Successfully sent ' + smsSent + ' SMS messages in bulk');
            } else {
                Logger.error('Failed to send SMS messages');
                result.recordsFailed += smsDetailWrappers.size();
            }
        } catch (Exception e) {
            Logger.error('Exception sending bulk SMS messages: ' + e.getMessage(), e);
            result.recordsFailed += smsDetailWrappers.size();
        }
    }

    /**
     * @description Inner class to hold scheduler processing results
     * @author Renegade
     * @date 2025
     */
    public class SchedulerProcessingResult {
        public Integer recordsProcessed;
        public Integer recordsFailed;
        public List<Messaging.SingleEmailMessage> emailMessages;
        public List<Task> tasksToInsert;
        public List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers;
        /** @description TODO */
        public List<RI_CommAutomationProcessingHelper.RecordSkipInfo> recordSkipReasons;

        /**
         * @description Constructor for SchedulerProcessingResult with basic stats
         * @param recordsProcessed Number of records processed successfully
         * @param recordsFailed Number of records that failed processing
         */
        public SchedulerProcessingResult(Integer recordsProcessed, Integer recordsFailed) {
            this.recordsProcessed = recordsProcessed;
            this.recordsFailed = recordsFailed;
            this.emailMessages = new List<Messaging.SingleEmailMessage>();
            this.tasksToInsert = new List<Task>();
            this.smsDetailWrappers = new List<RI_CommAutomationSMSHelper.SMSDetailWrapper>();
            this.recordSkipReasons = new List<RI_CommAutomationProcessingHelper.RecordSkipInfo>();
        }

        /**
         * @description Constructor for SchedulerProcessingResult with full data
         * @param recordsProcessed Number of records processed successfully
         * @param recordsFailed Number of records that failed processing
         * @param emailMessages List of email messages to send
         * @param tasksToInsert List of tasks to insert
         * @param smsDetailWrappers List of SMS detail wrappers to send
         * @param recordSkipReasons Per-record reasons when no communication was sent (for RI_Log__c)
         */
        @SuppressWarnings('PMD.ExcessiveParameterList')
        public SchedulerProcessingResult(
            Integer recordsProcessed,
            Integer recordsFailed,
            List<Messaging.SingleEmailMessage> emailMessages,
            List<Task> tasksToInsert,
            List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers,
            List<RI_CommAutomationProcessingHelper.RecordSkipInfo> recordSkipReasons
        ) {
            this.recordsProcessed = recordsProcessed;
            this.recordsFailed = recordsFailed;
            this.emailMessages = emailMessages;
            this.tasksToInsert = tasksToInsert;
            this.smsDetailWrappers = smsDetailWrappers;
            this.recordSkipReasons = recordSkipReasons != null
                ? recordSkipReasons
                : new List<RI_CommAutomationProcessingHelper.RecordSkipInfo>();
        }
    }
}
