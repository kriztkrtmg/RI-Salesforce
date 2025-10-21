/**
 * @description Helper class for processing SMS automations in communication automation system.
 * This class handles the creation and sending of SMS messages based on automation configurations,
 * including support for dynamic recipient type selection (Contact Phone vs Contact Mobile).
 * @author Renegade
 */
public with sharing class RI_CommAutomationSMSHelper {
    /**
     * @description Wrapper class to hold SMS detail and target record ID
     */
    public class SMSDetailWrapper {
        public TwilioSF.TwilioSendSMS.SmsDetail smsDetail;
        public Id targetRecordId;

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
            String phoneNumber = getPhoneNumberForRecord(targetRecord, smsAuto.Recipient_Type__c, bulkData);

            if (String.isBlank(phoneNumber)) {
                Logger.warn('No valid phone number found for record: ' + targetRecord.Id);
                return null;
            }

            // Get the SMS template and resolve merge fields
            String messageBody = getResolvedSMSMessage(targetRecord, smsAuto, bulkData);

            if (String.isBlank(messageBody)) {
                Logger.warn('No message body resolved for SMS automation: ' + smsAuto.Id);
                return null;
            }

            // Get account ID for the SMS detail
            Id accountId = getAccountIdForRecord(targetRecord, bulkData);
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
            createSMSEventRecords(smsDetailWrappers);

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

    /**
     * @description Gets the account ID for a target record
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Id The account ID, or null if not found
     */
    private static Id getAccountIdForRecord(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            String recordId = (String) targetRecord.get('Id');
            String objectType = targetRecord.getSObjectType().getDescribe().getName();

            if (objectType == 'Account') {
                return (Id) targetRecord.get('Id');
            } else if (objectType == 'VRNA__Policy__c') {
                return (Id) targetRecord.get('VRNA__Account__c');
            } else {
                Logger.warn('Unsupported object type for SMS: ' + objectType);
                return null;
            }
        } catch (Exception e) {
            Logger.error('Error getting account ID for record: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Gets the appropriate phone number for a record based on recipient type
     * @param targetRecord The target record
     * @param recipientType The recipient type (Account Phone or Contact Mobile)
     * @param bulkData Pre-queried data
     * @return String The phone number, or null if not found
     */
    private static String getPhoneNumberForRecord(
        sObject targetRecord,
        String recipientType,
        Map<String, Object> bulkData
    ) {
        try {
            // Get the account ID from the target record
            Id accountId = getAccountIdForRecord(targetRecord, bulkData);
            if (accountId == null) {
                Logger.warn('No account ID found for record: ' + targetRecord.Id);
                return null;
            }

            // Get contacts for the account from bulk data
            Map<Id, List<Contact>> accountContactsMap = (Map<Id, List<Contact>>) bulkData.get('accountContactsMap');
            if (accountContactsMap == null || !accountContactsMap.containsKey(accountId)) {
                Logger.warn('No contacts found in bulk data for account ID: ' + accountId);
                return null;
            }

            List<Contact> contacts = accountContactsMap.get(accountId);
            if (contacts == null || contacts.isEmpty()) {
                Logger.warn('No contacts available for account: ' + accountId);
                return null;
            }

            // Use the first contact found
            Contact contact = contacts[0];
            String phoneNumber = null;

            // Get recipient type values from field metadata
            Map<String, String> recipientTypeMap = getSMSRecipientTypeValues();

            if (recipientType == recipientTypeMap.get('Contact Phone')) {
                // Try Contact Phone first, then fall back to Mobile
                phoneNumber = contact.Phone;
                if (String.isBlank(phoneNumber)) {
                    phoneNumber = contact.MobilePhone;
                }
            } else if (recipientType == recipientTypeMap.get('Contact Mobile')) {
                // Try Contact Mobile first, then fall back to Phone
                phoneNumber = contact.MobilePhone;
                if (String.isBlank(phoneNumber)) {
                    phoneNumber = contact.Phone;
                }
            }

            // Clean and validate phone number
            if (String.isNotBlank(phoneNumber)) {
                phoneNumber = cleanPhoneNumber(phoneNumber);
                if (isValidPhoneNumber(phoneNumber)) {
                    return phoneNumber;
                }
            }

            Logger.warn(
                'No valid phone number found for contact: ' + contact.Id + ' with recipient type: ' + recipientType
            );
            return null;
        } catch (Exception e) {
            Logger.error('Error getting phone number for record: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Gets the account ID from a target record
     * @param targetRecord The target record
     * @return Id The account ID, or null if not found
     */
    private static Id getAccountIdFromRecord(sObject targetRecord) {
        try {
            // Handle different object types
            String objectType = targetRecord.getSObjectType().getDescribe().getName();

            if (objectType == 'Account') {
                return (Id) targetRecord.get('Id');
            } else if (objectType == 'VRNA__Policy__c') {
                return (Id) targetRecord.get('VRNA__Account__c');
            } else if (objectType == 'Contact') {
                return (Id) targetRecord.get('AccountId');
            }
            // Add more object types as needed

            return null;
        } catch (Exception e) {
            Logger.error('Error getting account ID from record: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Gets the resolved SMS message with merge fields
     * @param targetRecord The target record
     * @param smsAuto The SMS automation configuration
     * @param bulkData Pre-queried data
     * @return String The resolved message body
     */
    private static String getResolvedSMSMessage(
        sObject targetRecord,
        SMS_Automation__c smsAuto,
        Map<String, Object> bulkData
    ) {
        try {
            // Get SMS template from bulk data
            Map<Id, SMS_Template__c> smsTemplateMap = (Map<Id, SMS_Template__c>) bulkData.get('smsTemplateMap');

            if (smsTemplateMap == null || !smsTemplateMap.containsKey(smsAuto.SMS_Template__c)) {
                Logger.warn('SMS template not found in bulk data for ID: ' + smsAuto.SMS_Template__c);
                return null;
            }

            SMS_Template__c template = smsTemplateMap.get(smsAuto.SMS_Template__c);
            String messageBody = template.Body__c;

            if (String.isBlank(messageBody)) {
                Logger.warn('SMS template body is blank for template: ' + template.Name);
                return null;
            }

            // Prepare recipient records for field merger (same as email)
            Map<String, Object> recipientRecordsMap = prepareRecipientRecordsForMerger(targetRecord, bulkData);

            // Apply field merger to resolve merge fields
            String mergedMessage = applyFieldMerger(messageBody, recipientRecordsMap, targetRecord);

            return mergedMessage;
        } catch (Exception e) {
            Logger.error('Error resolving SMS message: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Prepares recipient records for field merger
     * @param targetRecord The target record
     * @param bulkData Pre-queried bulk data
     * @return Map<String, Object> Map of recipient records for field merging
     */
    private static Map<String, Object> prepareRecipientRecordsForMerger(
        sObject targetRecord,
        Map<String, Object> bulkData
    ) {
        Map<String, Object> recipientRecords = new Map<String, Object>();

        // Add target record
        String targetObjectType = targetRecord.getSObjectType().getDescribe().getName();
        recipientRecords.put(targetObjectType, targetRecord);

        // Add account if available in bulk data
        Map<Id, Account> accountMap = (Map<Id, Account>) bulkData.get('accountMap');
        if (accountMap != null) {
            Id accountId = getAccountIdForRecord(targetRecord, bulkData);
            if (accountId != null && accountMap.containsKey(accountId)) {
                recipientRecords.put('Account', accountMap.get(accountId));
            }
        }

        // Add contact if available in bulk data
        Map<String, Object> recipientRecordsMapFromBulk = (Map<String, Object>) bulkData.get('recipientRecordsMap');
        if (recipientRecordsMapFromBulk != null) {
            // Copy Contact if present
            if (recipientRecordsMapFromBulk.containsKey('Contact')) {
                recipientRecords.put('Contact', recipientRecordsMapFromBulk.get('Contact'));
            }
            // Copy User if present
            if (recipientRecordsMapFromBulk.containsKey('User')) {
                recipientRecords.put('User', recipientRecordsMapFromBulk.get('User'));
            }
        }

        return recipientRecords;
    }

    /**
     * @description Applies field merger to SMS content
     * @param content The SMS content to merge
     * @param recipientRecordsMap Map of recipient records
     * @param targetRecord The target record
     * @return String The merged content
     */
    private static String applyFieldMerger(
        String content,
        Map<String, Object> recipientRecordsMap,
        sObject targetRecord
    ) {
        if (String.isBlank(content)) {
            return content;
        }

        try {
            // Convert Map<String, Object> to Map<String, SObject> for RI_FieldMerger
            Map<String, SObject> sObjectMap = new Map<String, SObject>();
            for (String key : recipientRecordsMap.keySet()) {
                Object value = recipientRecordsMap.get(key);
                if (value instanceof SObject) {
                    sObjectMap.put(key, (SObject) value);
                }
            }

            // Use RI_FieldMerger to resolve merge fields
            String mergedContent = RI_FieldMerger.mergeTemplate(content, sObjectMap);

            return mergedContent;
        } catch (Exception e) {
            Logger.error('Error applying field merger to SMS: ' + e.getMessage());
            return content; // Return original content if merge fails
        }
    }

    /**
     * @description Cleans a phone number by removing non-numeric characters
     * @param phoneNumber The raw phone number
     * @return String The cleaned phone number
     */
    private static String cleanPhoneNumber(String phoneNumber) {
        if (String.isBlank(phoneNumber)) {
            return null;
        }

        // Remove all non-numeric characters
        return phoneNumber.replaceAll('[^0-9]', '');
    }

    /**
     * @description Validates if a phone number is valid (basic validation)
     * @param phoneNumber The phone number to validate
     * @return Boolean True if valid, false otherwise
     */
    private static Boolean isValidPhoneNumber(String phoneNumber) {
        if (String.isBlank(phoneNumber)) {
            return false;
        }

        // Basic validation: should be 10-15 digits
        return phoneNumber.length() >= 10 && phoneNumber.length() <= 15;
    }

    /**
     * @description Gets SMS recipient type values from field metadata
     * @return Map<String, String> Map of recipient type constants to their API values
     */
    private static Map<String, String> getSMSRecipientTypeValues() {
        Map<String, String> recipientTypeMap = new Map<String, String>();

        try {
            // Get the SMS_Automation__c.Recipient_Type__c field describe
            Schema.DescribeFieldResult fieldDescribe = SMS_Automation__c.Recipient_Type__c.getDescribe();
            List<Schema.PicklistEntry> picklistValues = fieldDescribe.getPicklistValues();

            for (Schema.PicklistEntry entry : picklistValues) {
                if (entry.isActive()) {
                    String value = entry.getValue();
                    if (value == 'Contact Phone') {
                        recipientTypeMap.put('Contact Phone', value);
                    } else if (value == 'Contact Mobile') {
                        recipientTypeMap.put('Contact Mobile', value);
                    }
                }
            }
        } catch (Exception e) {
            Logger.error('Error getting SMS recipient type values: ' + e.getMessage());
            // Fallback to hardcoded values if metadata access fails
            recipientTypeMap.put('Contact Phone', 'Contact Phone');
            recipientTypeMap.put('Contact Mobile', 'Contact Mobile');
        }

        return recipientTypeMap;
    }

    /**
     * @description Creates Event records for SMS messages sent
     * @param smsDetailWrappers List of SMS detail wrappers that were sent
     */
    private static void createSMSEventRecords(List<SMSDetailWrapper> smsDetailWrappers) {
        try {
            if (smsDetailWrappers == null || smsDetailWrappers.isEmpty()) {
                return;
            }

            List<Event> eventsToCreate = new List<Event>();

            for (SMSDetailWrapper wrapper : smsDetailWrappers) {
                try {
                    // Use the target record ID from the wrapper if available
                    Id whatId = wrapper.targetRecordId;
                    if (whatId == null) {
                        // Fall back to trying to get from account ID (this won't work without property access)
                        Logger.warn('No target record ID available for SMS event creation');
                        continue;
                    }

                    if (whatId != null) {
                        // Create a basic event since we can't access SMS detail properties
                        Event event = createSMSEvent(whatId, 'SMS sent via automation', 'SMS Sent via Automation');
                        eventsToCreate.add(event);
                    }
                } catch (Exception e) {
                    Logger.error('Error creating SMS event: ' + e.getMessage());
                }
            }

            if (!eventsToCreate.isEmpty()) {
                insert eventsToCreate;
                Logger.info('Created ' + eventsToCreate.size() + ' SMS event records');
            }
        } catch (Exception e) {
            Logger.error('Error creating SMS event records: ' + e.getMessage());
        }
    }

    /**
     * @description Gets the target record ID from account ID
     * @param accountId The account ID
     * @return Id The target record ID (Account or Policy)
     */
    private static Id getTargetRecordIdFromAccountId(Id accountId) {
        try {
            // For now, return the account ID directly
            // In the future, this could be enhanced to find related Policy records
            return accountId;
        } catch (Exception e) {
            Logger.error('Error getting target record ID from account ID: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Creates an Event record to track SMS communication history
     * @param whatId The ID of the target record (Account, Policy, etc.)
     * @param messageBody The content of the SMS message
     * @param subject The subject of the SMS message
     * @return Event The created Event record
     */
    private static Event createSMSEvent(Id whatId, String messageBody, String subject) {
        if (!Schema.sObjectType.Event.isCreateable()) {
            Logger.warn('User does not have access to create Event records');
            return null;
        }

        if (!Schema.sObjectType.Event.isAccessible()) {
            Logger.warn('User does not have access to Event records');
            return null;
        }

        // Create new Event record
        Event event = new Event();
        event.WhatId = whatId; // Link to target record
        event.Subject = subject; // Set event subject
        event.StartDateTime = System.now(); // Set start time to current time
        event.EndDateTime = System.now(); // Set end time to current time
        event.Description = messageBody; // Store SMS content
        event.Type = 'SMS'; // Set event type

        // Link to policy if the target record is a policy
        if (whatId.getSobjectType() == Schema.VRNA__Policy__c.SObjectType) {
            event.Policy__c = whatId; // Link to policy
        }

        return event;
    }
}
