/**
 * @description Helper class for processing scheduler automation records
 *              Handles bulk processing of records with email, task, and other automation types
 * @author Renegade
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
     * @description Filters records for processing based on onboarding check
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
        List<sObject> recordsToProcess = RI_SkippedAutomationHandler.processAutomationWithOnboardingCheck(
            automation,
            scope,
            executionDate
        );

        Logger.info('After onboarding check: ' + recordsToProcess.size() + ' records remain for processing');
        return recordsToProcess;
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

        // Execute bulk operations
        executeBulkOperations(result.emailMessages, result.tasksToInsert, result.smsDetailWrappers, result);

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
        List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
        List<Task> tasksToInsert = new List<Task>();
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers = new List<RI_CommAutomationSMSHelper.SMSDetailWrapper>();
        Integer recordsProcessed = 0;
        Integer recordsFailed = 0;

        // Process each target record with pre-collected data
        for (sObject targetRecord : recordsToProcess) {
            try {
                String recordId = (String) targetRecord.get('Id');
                Logger.info('Processing record: ' + recordId);

                // Process email automation
                Messaging.SingleEmailMessage emailMessage = processEmailAutomation(targetRecord, automation, bulkData);
                if (emailMessage != null) {
                    emailMessages.add(emailMessage);
                }

                // Process task automation
                List<Task> recordTasks = processTaskAutomation(targetRecord, automation, bulkData);
                if (!recordTasks.isEmpty()) {
                    tasksToInsert.addAll(recordTasks);
                }

                // Process SMS automation (collect for bulk sending)
                List<TwilioSF.TwilioSendSMS.SmsDetail> recordSMSDetails = processSMSAutomation(
                    targetRecord,
                    automation,
                    bulkData
                );
                if (!recordSMSDetails.isEmpty()) {
                    // Create wrapper objects with target record ID
                    for (TwilioSF.TwilioSendSMS.SmsDetail smsDetail : recordSMSDetails) {
                        smsDetailWrappers.add(
                            new RI_CommAutomationSMSHelper.SMSDetailWrapper(smsDetail, (Id) recordId)
                        );
                    }
                }

                // Record processed successfully if we got this far
                recordsProcessed++;
                Logger.info('Successfully processed record: ' + recordId);
            } catch (Exception e) {
                String recordId = (String) targetRecord.get('Id');
                recordsFailed++;
                Logger.error('Exception processing record ' + recordId + ': ' + e.getMessage(), e);
            }
        }

        return new SchedulerProcessingResult(
            recordsProcessed,
            recordsFailed,
            emailMessages,
            tasksToInsert,
            smsDetailWrappers
        );
    }

    /**
     * @description Processes email automation for a single record
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param bulkData Pre-collected bulk data
     * @return Messaging.SingleEmailMessage Prepared email message or null
     */
    private static Messaging.SingleEmailMessage processEmailAutomation(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        return RI_CommAutomationProcessingHelper.prepareEmailMessageForRecord(targetRecord, automation, bulkData);
    }

    /**
     * @description Processes task automation for a single record
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param bulkData Pre-collected bulk data
     * @return List<Task> List of tasks to create
     */
    private static List<Task> processTaskAutomation(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        return RI_CommAutomationProcessingHelper.prepareTasksForRecord(targetRecord, automation, bulkData);
    }

    /**
     * @description Processes SMS automation for a single record
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param bulkData Pre-collected bulk data
     * @return List<TwilioSF.TwilioSendSMS.SmsDetail> List of SMS details for bulk sending
     */
    private static List<TwilioSF.TwilioSendSMS.SmsDetail> processSMSAutomation(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        return RI_CommAutomationSMSHelper.prepareSMSMessagesForRecord(targetRecord, automation, bulkData);
    }

    /**
     * @description Executes bulk operations for emails, tasks, and SMS messages
     * @param emailMessages List of email messages to send
     * @param tasksToInsert List of tasks to insert
     * @param smsDetailsToSend List of SMS details to send
     * @param result Processing result to update with failure counts
     */
    private static void executeBulkOperations(
        List<Messaging.SingleEmailMessage> emailMessages,
        List<Task> tasksToInsert,
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers,
        SchedulerProcessingResult result
    ) {
        // Send all emails in bulk
        if (!emailMessages.isEmpty()) {
            sendBulkEmails(emailMessages, result);
        }

        // Insert all tasks in bulk
        if (!tasksToInsert.isEmpty()) {
            insertBulkTasks(tasksToInsert, result);
        }

        // Send all SMS messages in bulk
        if (!smsDetailWrappers.isEmpty()) {
            sendBulkSMSMessages(smsDetailWrappers, result);
        }
    }

    /**
     * @description Sends bulk emails
     * @param emailMessages List of email messages to send
     * @param result Processing result to update with failure counts
     */
    private static void sendBulkEmails(
        List<Messaging.SingleEmailMessage> emailMessages,
        SchedulerProcessingResult result
    ) {
        try {
            Logger.info('Sending ' + emailMessages.size() + ' emails in bulk');
            Boolean emailSuccess = RI_CommAutomationEmailHelper.sendBulkEmails(emailMessages);
            if (emailSuccess) {
                Logger.info('Successfully sent ' + emailMessages.size() + ' emails in bulk');
            } else {
                Logger.error('Failed to send bulk emails');
                result.recordsFailed += emailMessages.size();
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
     */
    private static void insertBulkTasks(List<Task> tasksToInsert, SchedulerProcessingResult result) {
        try {
            Logger.info('Inserting ' + tasksToInsert.size() + ' tasks in bulk');
            Boolean taskSuccess = RI_CommAutomationTaskHelper.insertBulkTasks(tasksToInsert);
            if (taskSuccess) {
                Logger.info('Successfully inserted ' + tasksToInsert.size() + ' tasks in bulk');
            } else {
                Logger.error('Failed to insert bulk tasks');
                result.recordsFailed += tasksToInsert.size();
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
     */
    private static void sendBulkSMSMessages(
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers,
        SchedulerProcessingResult result
    ) {
        try {
            Logger.info('Sending ' + smsDetailWrappers.size() + ' SMS messages in bulk');

            // Use the SMS helper to send bulk SMS messages with Event creation
            Integer smsSent = RI_CommAutomationSMSHelper.sendBulkSMSMessages(smsDetailWrappers);

            if (smsSent > 0) {
                Logger.info('Successfully sent ' + smsSent + ' SMS messages in bulk');
            }
        } catch (Exception e) {
            Logger.error('Exception sending bulk SMS messages: ' + e.getMessage(), e);
            result.recordsFailed += smsDetailWrappers.size();
        }
    }

    /**
     * @description Inner class to hold scheduler processing results
     * @author Renegade
     */
    public class SchedulerProcessingResult {
        public Integer recordsProcessed;
        public Integer recordsFailed;
        public List<Messaging.SingleEmailMessage> emailMessages;
        public List<Task> tasksToInsert;
        public List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers;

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
        }

        /**
         * @description Constructor for SchedulerProcessingResult with full data
         * @param recordsProcessed Number of records processed successfully
         * @param recordsFailed Number of records that failed processing
         * @param emailMessages List of email messages to send
         * @param tasksToInsert List of tasks to insert
         * @param smsDetailWrappers List of SMS detail wrappers to send
         */
        public SchedulerProcessingResult(
            Integer recordsProcessed,
            Integer recordsFailed,
            List<Messaging.SingleEmailMessage> emailMessages,
            List<Task> tasksToInsert,
            List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers
        ) {
            this.recordsProcessed = recordsProcessed;
            this.recordsFailed = recordsFailed;
            this.emailMessages = emailMessages;
            this.tasksToInsert = tasksToInsert;
            this.smsDetailWrappers = smsDetailWrappers;
        }
    }
}
