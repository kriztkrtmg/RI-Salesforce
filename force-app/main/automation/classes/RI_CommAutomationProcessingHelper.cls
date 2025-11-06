/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for SMS and Task automation processing
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationProcessingHelper {
    /**
     * @description Result class for record processing
     */
    public class RecordProcessingResult {
        public Messaging.SingleEmailMessage emailMessage;
        public List<Task> tasks;
        public List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers;
        public Boolean success;
        public String errorMessage;

        /**
         * @description Constructor for RecordProcessingResult
         */
        public RecordProcessingResult() {
            this.emailMessage = null;
            this.tasks = new List<Task>();
            this.smsDetailWrappers = new List<RI_CommAutomationSMSHelper.SMSDetailWrapper>();
            this.success = true;
            this.errorMessage = null;
        }
    }

    /**
     * @description Batch result class for processing multiple records
     */
    public class BatchRecordProcessingResult {
        public List<Messaging.SingleEmailMessage> emailMessages;
        public List<Task> tasks;
        public List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers;
        public Set<String> processedRecordIds;
        public Integer recordsProcessed;
        public Integer recordsFailed;

        /**
         * @description Constructor for BatchRecordProcessingResult
         */
        public BatchRecordProcessingResult() {
            this.emailMessages = new List<Messaging.SingleEmailMessage>();
            this.tasks = new List<Task>();
            this.smsDetailWrappers = new List<RI_CommAutomationSMSHelper.SMSDetailWrapper>();
            this.processedRecordIds = new Set<String>();
            this.recordsProcessed = 0;
            this.recordsFailed = 0;
        }
    }

    /**
     * @description Processes multiple records for all automation types
     * @param scope List of records to process
     * @param automation The automation configuration
     * @param bulkData Pre-collected bulk data
     * @return BatchRecordProcessingResult The processing result for all records
     */
    public static BatchRecordProcessingResult processMultipleRecords(
        List<sObject> scope,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        BatchRecordProcessingResult batchResult = new BatchRecordProcessingResult();

        for (sObject targetRecord : scope) {
            String recordId = (String) targetRecord.get('Id');

            // Use common processing method
            RecordProcessingResult result = processRecordAutomations(targetRecord, automation, bulkData);

            if (result.success) {
                // Add results to bulk lists
                if (result.emailMessage != null) {
                    batchResult.emailMessages.add(result.emailMessage);
                }
                if (!result.tasks.isEmpty()) {
                    batchResult.tasks.addAll(result.tasks);
                }
                if (!result.smsDetailWrappers.isEmpty()) {
                    batchResult.smsDetailWrappers.addAll(result.smsDetailWrappers);
                }

                batchResult.processedRecordIds.add(recordId);
                batchResult.recordsProcessed++;
            } else {
                batchResult.recordsFailed++;
                Logger.error('Failed to process record ' + recordId + ': ' + result.errorMessage);
            }
        }

        return batchResult;
    }

    /**
     * @description Processes a single record for all automation types
     * @param targetRecord The target record to process
     * @param automation The automation configuration
     * @param bulkData Pre-collected bulk data
     * @return RecordProcessingResult The processing result
     */
    public static RecordProcessingResult processRecordAutomations(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        RecordProcessingResult result = new RecordProcessingResult();

        try {
            String recordId = (String) targetRecord.get('Id');
            Logger.info('Processing record: ' + recordId);

            // Process email automation
            result.emailMessage = prepareEmailMessageForRecord(targetRecord, automation, bulkData);

            // Process task automation
            result.tasks = prepareTasksForRecord(targetRecord, automation, bulkData);

            // Process SMS automation
            List<TwilioSF.TwilioSendSMS.SmsDetail> smsDetails = RI_CommAutomationSMSHelper.prepareSMSMessagesForRecord(
                targetRecord,
                automation,
                bulkData
            );
            // Convert to wrappers with target record ID
            for (TwilioSF.TwilioSendSMS.SmsDetail smsDetail : smsDetails) {
                result.smsDetailWrappers.add(
                    new RI_CommAutomationSMSHelper.SMSDetailWrapper(smsDetail, targetRecord.Id)
                );
            }

            Logger.info('Successfully processed record: ' + recordId);
        } catch (Exception e) {
            result.success = false;
            result.errorMessage = e.getMessage();
            Logger.error('Error processing record ' + targetRecord.Id + ': ' + e.getMessage(), e);
        }

        return result;
    }
    /**
     * @description Prepares email message for a single target record (without sending)
     * @param targetRecord The target record to process
     * @param automation The automation configuration
     * @param bulkData Map containing pre-queried data
     * @return Messaging.SingleEmailMessage The prepared email message, or null if no email automation or preparation failed
     */
    public static Messaging.SingleEmailMessage prepareEmailMessageForRecord(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        try {
            Logger.info('prepareEmailMessageForRecord called for record: ' + targetRecord.Id);
            Logger.info(
                'Automation Email_Automations__r: ' +
                (automation.Email_Automations__r != null
                    ? 'Found ' + automation.Email_Automations__r.size() + ' items'
                    : 'null')
            );

            // Process email automation if configured
            if (automation.Email_Automations__r != null && !automation.Email_Automations__r.isEmpty()) {
                // Get pre-queried email data from bulkData
                Map<String, Id> orgWideEmailMap = (Map<String, Id>) bulkData.get('orgWideEmailMap');
                Map<Id, User> producerUserMap = (Map<Id, User>) bulkData.get('producerUserMap');
                Map<Id, User> accountManagerUserMap = (Map<Id, User>) bulkData.get('accountManagerUserMap');
                Map<Id, List<Contact>> accountContactsMap = (Map<Id, List<Contact>>) bulkData.get('accountContactsMap');

                // Prepare email message using dual merge process
                return RI_CommAutomationEmailHelper.prepareEmailMessageWithDualMerge(
                    targetRecord,
                    automation,
                    orgWideEmailMap,
                    producerUserMap,
                    accountManagerUserMap,
                    accountContactsMap,
                    bulkData
                );
            }

            Logger.info('No email automation configured, returning null');
            return null; // No email automation configured
        } catch (Exception e) {
            Logger.Error('Error in prepareEmailMessageForRecord: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Prepares tasks for a single target record (without inserting)
     * @param targetRecord The target record to process
     * @param automation The automation configuration
     * @param bulkData Map containing pre-queried data
     * @return List of Task objects to be inserted later
     */
    public static List<Task> prepareTasksForRecord(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        try {
            // Process task automation if configured
            if (automation.Task_Automations__r != null && !automation.Task_Automations__r.isEmpty()) {
                return RI_CommAutomationTaskHelper.prepareTasksForRecord(targetRecord, automation, bulkData);
            }

            return new List<Task>(); // No task automation configured
        } catch (Exception e) {
            Logger.Error('Error in prepareTasksForRecord: ' + e.getMessage());
            return new List<Task>();
        }
    }

    /**
     * @description Gets the next execution time from the scheduled job (instance method)
     * @param automation The automation configuration
     * @return DateTime The next execution time from the job, or null if not found
     */
    public static DateTime getNextExecutionTimeFromJob(Communication_Automation__c automation) {
        try {
            if (automation == null) {
                return null;
            }

            // For "Once" and "On Demand" automations, there's no next execution
            if (automation.Schedule_Frequency__c == 'Once' || automation.Schedule_Frequency__c == 'On Demand') {
                return null;
            }

            return RI_CommAutomationSchedulerHelper.getNextExecutionTimeFromJob(automation.Id);
        } catch (Exception e) {
            return null;
        }
    }
}
