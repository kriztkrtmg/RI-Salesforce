/**
 * @description Helper class for processing batch automation records
 *              Handles bulk processing of records with email and task automation
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_CommAutomationBatchProcessor {
    /**
     * @description Processes a batch of records for immediate automation execution
     * @param scope List of records to process
     * @param automation The automation configuration
     * @return Set<String> Set of successfully processed record IDs
     */
    public static Set<String> processRecords(List<sObject> scope, Communication_Automation__c automation) {
        Set<String> successfullyProcessedRecordIds = new Set<String>();
        Logger.info('Processing ' + scope.size() + ' records for immediate execution');

        // Pre-collect all IDs and data needed for the entire scope
        Map<String, Object> bulkData = collectBulkData(scope, automation);

        // Process records and collect automation items
        BatchProcessingResult result = processRecordsWithAutomation(scope, automation, bulkData);

        // Create a map of target records for logging
        Map<String, sObject> targetRecordsMap = new Map<String, sObject>();
        for (sObject record : scope) {
            targetRecordsMap.put((String) record.get('Id'), record);
        }

        // Execute bulk operations with logging
        executeBulkOperations(
            result.emailMessages,
            result.tasksToInsert,
            result.smsDetailWrappers,
            automation,
            targetRecordsMap
        );

        // When no emails/tasks/SMS were sent, write per-record or single run-summary log so run history shows the execution
        Boolean noCommunications =
            result.emailMessages.isEmpty() &&
            result.tasksToInsert.isEmpty() &&
            result.smsDetailWrappers.isEmpty();
        if (noCommunications && !result.processedRecordIds.isEmpty()) {
            List<RI_CommAutomationProcessingHelper.RecordSkipInfo> reasonsToLog = result.recordSkipReasons != null &&
                !result.recordSkipReasons.isEmpty()
                ? result.recordSkipReasons
                : buildFallbackSkipReasons(result.processedRecordIds);
            if (!reasonsToLog.isEmpty()) {
                RI_CommAutomationLoggingHelper.logRunSummaryPerRecord(automation, reasonsToLog, targetRecordsMap);
            } else {
                RI_CommAutomationLoggingHelper.logRunSummaryWhenNoCommunications(
                    automation,
                    result.processedRecordIds.size(),
                    0
                );
            }
        }

        // Mark records as successfully processed
        successfullyProcessedRecordIds.addAll(result.processedRecordIds);

        return successfullyProcessedRecordIds;
    }

    /**
     * @description Collects bulk data for the entire scope
     * @param scope List of records to process
     * @param automation The automation configuration
     * @return Map<String, Object> Bulk data map
     */
    private static Map<String, Object> collectBulkData(List<sObject> scope, Communication_Automation__c automation) {
        Logger.info('Collecting bulk data for ' + scope.size() + ' records');
        return RI_CommAutomationSchedulerHelper.collectBulkData(scope, automation);
    }

    /**
     * @description Processes records and collects automation items
     * @param scope List of records to process
     * @param automation The automation configuration
     * @param bulkData Pre-collected bulk data
     * @return BatchProcessingResult Result containing email messages, tasks, and processed record IDs
     */
    private static BatchProcessingResult processRecordsWithAutomation(
        List<sObject> scope,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        Logger.info('Starting to process ' + scope.size() + ' records');

        // Use common processing method for all records
        RI_CommAutomationProcessingHelper.BatchRecordProcessingResult result = RI_CommAutomationProcessingHelper.processMultipleRecords(
            scope,
            automation,
            bulkData
        );

        return new BatchProcessingResult(
            result.emailMessages,
            result.tasks,
            result.smsDetailWrappers,
            result.processedRecordIds,
            result.recordSkipReasons != null
                ? result.recordSkipReasons
                : new List<RI_CommAutomationProcessingHelper.RecordSkipInfo>()
        );
    }

    /**
     * @description Fallback when recordSkipReasons was not populated: build one skip reason per processed record ID.
     */
    private static List<RI_CommAutomationProcessingHelper.RecordSkipInfo> buildFallbackSkipReasons(
        Set<String> processedRecordIds
    ) {
        List<RI_CommAutomationProcessingHelper.RecordSkipInfo> reasons = new List<RI_CommAutomationProcessingHelper.RecordSkipInfo>();
        if (processedRecordIds == null || processedRecordIds.isEmpty()) {
            return reasons;
        }
        for (String recordId : processedRecordIds) {
            reasons.add(new RI_CommAutomationProcessingHelper.RecordSkipInfo(recordId, 'No communication sent'));
        }
        return reasons;
    }

    /**
     * @description Executes bulk operations for emails, tasks, and SMS messages
     * @param emailMessages List of email messages to send
     * @param tasksToInsert List of tasks to insert
     * @param smsDetailWrappers List of SMS detail wrappers to send
     * @param automation The automation configuration for logging
     * @param targetRecordsMap Map of target record IDs to records for logging
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void executeBulkOperations(
        List<Messaging.SingleEmailMessage> emailMessages,
        List<Task> tasksToInsert,
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers,
        Communication_Automation__c automation,
        Map<String, sObject> targetRecordsMap
    ) {
        // Send all emails in bulk
        if (!emailMessages.isEmpty()) {
            sendBulkEmails(emailMessages, automation, targetRecordsMap);
        }

        // Insert all tasks in bulk
        if (!tasksToInsert.isEmpty()) {
            insertBulkTasks(tasksToInsert, automation);
        }

        // Send all SMS messages in bulk
        if (!smsDetailWrappers.isEmpty()) {
            sendBulkSMSMessages(smsDetailWrappers, automation);
        }
    }

    /**
     * @description Sends bulk emails
     * @param emailMessages List of email messages to send
     * @param automation The automation configuration for logging
     * @param targetRecordsMap Map of target record IDs to records for logging
     */
    private static void sendBulkEmails(
        List<Messaging.SingleEmailMessage> emailMessages,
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
        } catch (Exception e) {
            Logger.error('Exception sending bulk emails: ' + e.getMessage(), e);
        }
    }

    /**
     * @description Inserts bulk tasks
     * @param tasksToInsert List of tasks to insert
     * @param automation The automation configuration for logging
     */
    private static void insertBulkTasks(List<Task> tasksToInsert, Communication_Automation__c automation) {
        try {
            Logger.info('Inserting ' + tasksToInsert.size() + ' tasks in bulk');
            Database.SaveResult[] taskResults = RI_CommAutomationTaskHelper.insertBulkTasksWithResults(tasksToInsert);

            // Log task results to RI_Log__c
            RI_CommAutomationLoggingHelper.logTaskResults(tasksToInsert, taskResults, automation);
        } catch (Exception e) {
            Logger.error('Exception inserting bulk tasks: ' + e.getMessage(), e);
        }
    }

    /**
     * @description Sends bulk SMS messages using Twilio service
     * @param smsDetailWrappers List of SMS detail wrappers to send
     * @param automation The automation configuration for logging
     */
    private static void sendBulkSMSMessages(
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers,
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
            }
        } catch (Exception e) {
            Logger.error('Exception sending bulk SMS messages: ' + e.getMessage(), e);
        }
    }

    /**
     * @description Inner class to hold batch processing results
     * @author Renegade
     * @date 2025
     */
    public class BatchProcessingResult {
        public List<Messaging.SingleEmailMessage> emailMessages;
        public List<Task> tasksToInsert;
        public List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers;
        public Set<String> processedRecordIds;
        public List<RI_CommAutomationProcessingHelper.RecordSkipInfo> recordSkipReasons;

        /**
         * @description Constructor for BatchProcessingResult
         * @param emailMessages List of email messages to send
         * @param tasksToInsert List of tasks to insert
         * @param smsDetailWrappers List of SMS detail wrappers to send
         * @param processedRecordIds Set of successfully processed record IDs
         * @param recordSkipReasons Per-record reasons when no communication was sent (for RI_Log__c)
         */
        @SuppressWarnings('PMD.ExcessiveParameterList')
        public BatchProcessingResult(
            List<Messaging.SingleEmailMessage> emailMessages,
            List<Task> tasksToInsert,
            List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers,
            Set<String> processedRecordIds,
            List<RI_CommAutomationProcessingHelper.RecordSkipInfo> recordSkipReasons
        ) {
            this.emailMessages = emailMessages;
            this.tasksToInsert = tasksToInsert;
            this.smsDetailWrappers = smsDetailWrappers;
            this.processedRecordIds = processedRecordIds;
            this.recordSkipReasons = recordSkipReasons != null
                ? recordSkipReasons
                : new List<RI_CommAutomationProcessingHelper.RecordSkipInfo>();
        }
    }
}
