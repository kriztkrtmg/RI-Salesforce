/**
 * @description Helper class for processing SMS automations in communication automation system.
 * This class handles the creation and sending of SMS messages based on automation configurations,
 * including support for dynamic recipient type selection (Contact Phone vs Contact Mobile).
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationSMSHelper {
    /**
     * @description Wrapper class to hold SMS detail and target record ID
     */
    public class SMSDetailWrapper {
        /** @description The SMS detail object containing message details */
        public TwilioSF.TwilioSendSMS.SmsDetail smsDetail;
        /** @description The ID of the target record for Event linking */
        public Id targetRecordId;

        /**
         * @description Constructor for SMSDetailWrapper
         * @param smsDetail The SMS detail object containing message details
         * @param targetRecordId The ID of the target record for Event linking
         */
        public SMSDetailWrapper(TwilioSF.TwilioSendSMS.SmsDetail smsDetail, Id targetRecordId) {
            this.smsDetail = smsDetail;
            this.targetRecordId = targetRecordId;
        }
    }

    /**
     * @description Prepares SMS messages for a target record for bulk sending
     * @param targetRecord The target record (Policy, Account, etc.)
     * @param automation The communication automation record
     * @param bulkData Pre-queried data to avoid queries in loops
     * @return List<TwilioSF.TwilioSendSMS.SmsDetail> List of SMS details for bulk sending
     */
    public static List<TwilioSF.TwilioSendSMS.SmsDetail> prepareSMSMessagesForRecord(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        try {
            // Check if SMS automation is configured
            if (automation.SMS_Automations__r == null || automation.SMS_Automations__r.isEmpty()) {
                return new List<TwilioSF.TwilioSendSMS.SmsDetail>(); // No SMS automation, return empty list
            }

            List<TwilioSF.TwilioSendSMS.SmsDetail> smsDetails = new List<TwilioSF.TwilioSendSMS.SmsDetail>();

            for (SMS_Automation__c smsAuto : automation.SMS_Automations__r) {
                TwilioSF.TwilioSendSMS.SmsDetail smsDetail = createSMSDetailFromAutomation(
                    targetRecord,
                    smsAuto,
                    bulkData
                );
                if (smsDetail != null) {
                    smsDetails.add(smsDetail);
                }
            }

            return smsDetails;
        } catch (Exception e) {
            Logger.error('Error preparing SMS messages for record: ' + e.getMessage());
            return new List<TwilioSF.TwilioSendSMS.SmsDetail>();
        }
    }

    /**
     * @description Creates an SMS detail object from automation configuration for bulk sending
     * @param targetRecord The target record
     * @param smsAuto The SMS automation configuration
     * @param bulkData Pre-queried data
     * @return TwilioSF.TwilioSendSMS.SmsDetail SMS detail object, or null if creation failed
     */
    private static TwilioSF.TwilioSendSMS.SmsDetail createSMSDetailFromAutomation(
        sObject targetRecord,
        SMS_Automation__c smsAuto,
        Map<String, Object> bulkData
    ) {
        try {
            // Get the phone number based on recipient type
            String phoneNumber = RI_SMSPhoneNumberResolver.getPhoneNumberForRecord(
                targetRecord,
                smsAuto.Recipient_Type__c,
                bulkData
            );

            if (String.isBlank(phoneNumber)) {
                Logger.warn('No valid phone number found for record: ' + targetRecord.Id);
                return null;
            }

            // Get the SMS template and resolve merge fields
            String messageBody = RI_SMSMessageResolver.getResolvedSMSMessage(targetRecord, smsAuto, bulkData);

            if (String.isBlank(messageBody)) {
                Logger.warn('No message body resolved for SMS automation: ' + smsAuto.Id);
                return null;
            }

            // Get account ID for the SMS detail
            Id accountId = RI_SMSMessageResolver.getAccountIdForRecord(targetRecord, bulkData);
            if (accountId == null) {
                Logger.warn('No account ID found for record: ' + targetRecord.Id);
                return null;
            }

            // Create SMS detail object for bulk sending
            TwilioSF.TwilioSendSMS.SmsDetail smsDetail = new TwilioSF.TwilioSendSMS.SmsDetail(
                phoneNumber,
                messageBody,
                accountId
            );

            Logger.info('SMS detail created for ' + phoneNumber + ' for record: ' + targetRecord.Id);
            return smsDetail;
        } catch (Exception e) {
            Logger.error('Error creating SMS detail from automation: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Sends bulk SMS messages using Twilio service and creates Event records
     * @param smsDetailWrappers List of SMS detail wrappers to send
     * @return Integer Number of SMS messages sent successfully
     */
    public static Integer sendBulkSMSMessages(List<SMSDetailWrapper> smsDetailWrappers) {
        try {
            if (smsDetailWrappers == null || smsDetailWrappers.isEmpty()) {
                Logger.info('No SMS messages to send');
                return 0;
            }

            Logger.info('Sending ' + smsDetailWrappers.size() + ' SMS messages in bulk');

            // Extract SMS details for sending
            List<TwilioSF.TwilioSendSMS.SmsDetail> smsDetails = new List<TwilioSF.TwilioSendSMS.SmsDetail>();
            for (SMSDetailWrapper wrapper : smsDetailWrappers) {
                smsDetails.add(wrapper.smsDetail);
            }

            // Send all SMS messages in bulk using Twilio service
            TwilioSF.TwilioSendSMS.sendSMSToNumber(smsDetails);

            // Create Event records for each SMS sent
            RI_SMSEventCreator.createSMSEventRecords(smsDetailWrappers);

            Logger.info('Successfully sent ' + smsDetailWrappers.size() + ' SMS messages in bulk');
            return smsDetailWrappers.size();
        } catch (Exception e) {
            Logger.error('Error sending bulk SMS messages: ' + e.getMessage());
            return 0;
        }
    }

    /**
     * @description Sends bulk SMS messages using Twilio service and creates Event records (backward compatibility)
     * @param smsDetails List of SMS details to send
     * @return Integer Number of SMS messages sent successfully
     */
    public static Integer sendBulkSMSMessages(List<TwilioSF.TwilioSendSMS.SmsDetail> smsDetails) {
        // Convert to wrapper objects without target record IDs
        List<SMSDetailWrapper> wrappers = new List<SMSDetailWrapper>();
        for (TwilioSF.TwilioSendSMS.SmsDetail smsDetail : smsDetails) {
            wrappers.add(new SMSDetailWrapper(smsDetail, null));
        }
        return sendBulkSMSMessages(wrappers);
    }
}
