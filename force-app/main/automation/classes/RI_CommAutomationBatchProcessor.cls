/**
 * @description Helper class for processing batch automation records
 *              Handles bulk processing of records with email and task automation
 * @author Renegade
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

        // Execute bulk operations
        executeBulkOperations(result.emailMessages, result.tasksToInsert, result.smsDetailWrappers);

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
        List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
        List<Task> tasksToInsert = new List<Task>();
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers = new List<RI_CommAutomationSMSHelper.SMSDetailWrapper>();
        Set<String> processedRecordIds = new Set<String>();

        Logger.info('Starting to process ' + scope.size() + ' records');

        for (sObject targetRecord : scope) {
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
                    smsDetailWrappers.add(new RI_CommAutomationSMSHelper.SMSDetailWrapper(smsDetail, (Id) recordId));
                }
            }

            // Add record to successfully processed list
            processedRecordIds.add(recordId);
        }

        return new BatchProcessingResult(emailMessages, tasksToInsert, smsDetailWrappers, processedRecordIds);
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
     * @param targetRecordIds Map of account IDs to target record IDs
     */
    private static void executeBulkOperations(
        List<Messaging.SingleEmailMessage> emailMessages,
        List<Task> tasksToInsert,
        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers
    ) {
        // Send all emails in bulk
        if (!emailMessages.isEmpty()) {
            sendBulkEmails(emailMessages);
        }

        // Insert all tasks in bulk
        if (!tasksToInsert.isEmpty()) {
            insertBulkTasks(tasksToInsert);
        }

        // Send all SMS messages in bulk
        if (!smsDetailWrappers.isEmpty()) {
            sendBulkSMSMessages(smsDetailWrappers);
        }
    }

    /**
     * @description Sends bulk emails
     * @param emailMessages List of email messages to send
     */
    private static void sendBulkEmails(List<Messaging.SingleEmailMessage> emailMessages) {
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

    /**
     * @description Inserts bulk tasks
     * @param tasksToInsert List of tasks to insert
     */
    private static void insertBulkTasks(List<Task> tasksToInsert) {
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

    /**
     * @description Sends bulk SMS messages using Twilio service
     * @param smsDetailsToSend List of SMS details to send
     * @param targetRecordIds Map of account IDs to target record IDs
     */
    private static void sendBulkSMSMessages(List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers) {
        try {
            Logger.info('Sending ' + smsDetailWrappers.size() + ' SMS messages in bulk');

            // Use the SMS helper to send bulk SMS messages with Event creation
            Integer smsSent = RI_CommAutomationSMSHelper.sendBulkSMSMessages(smsDetailWrappers);

            if (smsSent > 0) {
                Logger.info('Successfully sent ' + smsSent + ' SMS messages in bulk');
            }
        } catch (Exception e) {
            Logger.error('Exception sending bulk SMS messages: ' + e.getMessage(), e);
        }
    }

    /**
     * @description Inner class to hold batch processing results
     * @author Renegade
     */
    public class BatchProcessingResult {
        public List<Messaging.SingleEmailMessage> emailMessages;
        public List<Task> tasksToInsert;
        public List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers;
        public Set<String> processedRecordIds;

        /**
         * @description Constructor for BatchProcessingResult
         * @param emailMessages List of email messages to send
         * @param tasksToInsert List of tasks to insert
         * @param smsDetailWrappers List of SMS detail wrappers to send
         * @param processedRecordIds Set of successfully processed record IDs
         */
        public BatchProcessingResult(
            List<Messaging.SingleEmailMessage> emailMessages,
            List<Task> tasksToInsert,
            List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers,
            Set<String> processedRecordIds
        ) {
            this.emailMessages = emailMessages;
            this.tasksToInsert = tasksToInsert;
            this.smsDetailWrappers = smsDetailWrappers;
            this.processedRecordIds = processedRecordIds;
        }
    }
}
