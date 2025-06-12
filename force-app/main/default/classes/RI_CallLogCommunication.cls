/**
 * @description This class handles sending both email and SMS communications
 *              to customers when a Call_Log__c record is created or updated.
 *              It uses email templates, OrgWideEmailAddress, and Twilio for SMS.
 *              It also creates related Event records for SMS tracking.
 *
 * @author Ranjan
 */
public with sharing class RI_CallLogCommunication {
    // Pre-fetch the required Email Template and Org Wide Email
    private static final EmailTemplate EMAIL_TEMPLATE = getEmailTemplate();
    private static final OrgWideEmailAddress ORG_WIDE_EMAIL = getOrgWideEmail();

    /**
     * @description Main entry point to trigger communication logic.
     *              It filters valid call logs, maps them to Accounts & Contacts,
     *              sends emails and SMS, logs events, and updates the trigger flag.
     *
     * @param callLogs List of Call_Log__c records to evaluate for communication.
     */
    public static void sendCommunication(List<Call_Log__c> callLogs) {
        // Map Call_Log Ids to Account and Contact for communication
        Map<Id, Id> callLogToAccountMap = getCallLogToAccountMap(callLogs);
        Map<Id, Id> callLogToContactMap = getCallLogToContactMap(callLogToAccountMap);

        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        List<TwilioSF.TwilioSendSMS.SmsDetail> smsMessagesToSend = new List<TwilioSF.TwilioSendSMS.SmsDetail>();
        List<RI_SMSEventBody> smsEventsBody = new List<RI_SMSEventBody>();
        List<Call_Log__c> callLogsToUpdate = new List<Call_Log__c>();

        // Ensure necessary settings are loaded before processing
        if (EMAIL_TEMPLATE != null && ORG_WIDE_EMAIL != null) {
            for (Call_Log__c record : callLogs) {
                if (callLogToAccountMap.containsKey(record.Id) && callLogToContactMap.containsKey(record.Id)) {
                    Id accountId = callLogToAccountMap.get(record.Id);
                    Id contactId = callLogToContactMap.get(record.Id);

                    // Build email, SMS, and SMS event payloads
                    emailsToSend.add(getEmailToSend(record, accountId, contactId));
                    smsMessagesToSend.add(getSMStoSendWithEventBody(record, accountId, contactId));
                    smsEventsBody.add(getEventBody(record, accountId, contactId));

                    // Mark as communication triggered
                    callLogsToUpdate.add(new Call_Log__c(Id = record.Id, Is_Communication_Triggered__c = true));
                }
            }
        }

        // Bulk send email and SMS
        bulkSendEmailsAndSMS(emailsToSend, smsMessagesToSend);

        // Create corresponding Event records for SMS communications
        if (!smsEventsBody.isEmpty()) {
            createSMSEvent(smsEventsBody);
        }

        // Update the call logs to indicate communication has been sent
        if (!callLogsToUpdate.isEmpty() && Schema.sObjectType.Call_Log__c.isUpdateable()) {
            Database.update(callLogsToUpdate, false);
        }
    }

    /**
     * @description Fetches the predefined EmailTemplate used for customer communication.
     * @return EmailTemplate record or null if not accessible or not found.
     */
    private static EmailTemplate getEmailTemplate() {
        if (Schema.sObjectType.EmailTemplate.isAccessible()) {
            return [
                SELECT Id
                FROM EmailTemplate
                WHERE DeveloperName = 'Call_Outcome_Communication_Template'
                LIMIT 1
            ];
        }
        return null;
    }

    /**
     * @description Retrieves the OrgWideEmailAddress used for sending system emails.
     * @return OrgWideEmailAddress record or null if not accessible or not found.
     */
    private static OrgWideEmailAddress getOrgWideEmail() {
        if (Schema.sObjectType.OrgWideEmailAddress.isAccessible()) {
            return [
                SELECT Id
                FROM OrgWideEmailAddress
                WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = TRUE
                LIMIT 1
            ];
        }
        return null;
    }

    /**
     * @description Maps each Call_Log__c record to its related Account__c using a junction object.
     * @param records List of Call_Log__c records to map.
     * @return Map of Call_Log__c.Id → Account__c.Id
     */
    private static Map<Id, Id> getCallLogToAccountMap(List<Call_Log__c> records) {
        Map<Id, Id> callLogToAccountMap = new Map<Id, Id>();
        Set<Id> callLogIds = new Set<Id>();

        for (Call_Log__c record : records) {
            callLogIds.add(record.Id);
        }

        if (Schema.sObjectType.Call_Log_Junction__c.isAccessible()) {
            for (Call_Log_Junction__c junction : [
                SELECT Call_Log__c, Account__c
                FROM Call_Log_Junction__c
                WHERE Call_Log__c IN :callLogIds
            ]) {
                callLogToAccountMap.put(junction.Call_Log__c, junction.Account__c);
            }
        }
        return callLogToAccountMap;
    }

    /**
     * @description Maps each Call_Log__c (via its Account) to a primary Contact with a valid email.
     * @param callLogToAccountMap Map of Call_Log__c.Id → Account__c.Id
     * @return Map of Call_Log__c.Id → Contact.Id
     */
    private static Map<Id, Id> getCallLogToContactMap(Map<Id, Id> callLogToAccountMap) {
        Map<Id, Id> callLogToContactMap = new Map<Id, Id>();

        if (Schema.sObjectType.Contact.isAccessible()) {
            for (Contact contact : [
                SELECT Id, AccountId, Email
                FROM Contact
                WHERE AccountId IN :callLogToAccountMap.values() AND Email != NULL
            ]) {
                if (!callLogToContactMap.containsKey(contact.AccountId)) {
                    callLogToContactMap.put(contact.AccountId, contact.Id);
                }
            }
        }
        return callLogToContactMap;
    }

    /**
     * @description Creates a SingleEmailMessage using the provided call log and contact info.
     * @param record Call_Log__c record to use for context.
     * @param accountId Related Account Id.
     * @param contactId Related Contact Id.
     * @return Configured SingleEmailMessage object.
     */
    private static Messaging.SingleEmailMessage getEmailToSend(Call_Log__c record, Id accountId, Id contactId) {
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setTemplateId(EMAIL_TEMPLATE.Id);
        email.setTargetObjectId(contactId);
        email.setWhatId(record.Policy__c != null ? record.Policy__c : accountId);
        email.setOrgWideEmailAddressId(ORG_WIDE_EMAIL.Id);
        email.setSaveAsActivity(true);
        return email;
    }

    /**
     * @description Creates the SMS detail payload to send via Twilio.
     * @param record Call_Log__c record to use for SMS content.
     * @param accountId Related Account Id.
     * @param contactId Related Contact Id.
     * @return SmsDetail object used by Twilio.
     */
    private static TwilioSF.TwilioSendSMS.SmsDetail getSMStoSendWithEventBody(
        Call_Log__c record,
        Id accountId,
        Id contactId
    ) {
        return new TwilioSF.TwilioSendSMS.SmsDetail(record.Customer_Number__c, record.SMS_Body__c, contactId);
    }

    /**
     * @description Builds the Event body object used to log SMS communication.
     * @param record Call_Log__c record used to derive subject and description.
     * @param accountId Related Account Id.
     * @param contactId Related Contact Id.
     * @return RI_SMSEventBody object for event logging.
     */
    private static RI_SMSEventBody getEventBody(Call_Log__c record, Id accountId, Id contactId) {
        return new RI_SMSEventBody(
            record.SMS_Body__c,
            record.Policy__c != null ? record.Policy__c : accountId,
            record.Email_Subject__c + ' - ' + record.Customer_Number__c
        );
    }

    /**
     * @description Sends all prepared emails and SMS messages in bulk.
     * @param emailsToSend List of email messages.
     * @param smsMessagesToSend List of SMS messages.
     */
    private static void bulkSendEmailsAndSMS(
        List<Messaging.SingleEmailMessage> emailsToSend,
        List<TwilioSF.TwilioSendSMS.SmsDetail> smsMessagesToSend
    ) {
        if (!emailsToSend.isEmpty()) {
            Messaging.sendEmail(emailsToSend);
        }
        if (!smsMessagesToSend.isEmpty()) {
            TwilioSF.TwilioSendSMS.sendSMSToNumber(smsMessagesToSend);
        }
    }

    /**
     * @description Creates Event records for SMS messages for tracking and reporting purposes.
     * @param eventsBody List of RI_SMSEventBody payloads.
     */
    private static void createSMSEvent(List<RI_SMSEventBody> eventsBody) {
        List<Event> events = new List<Event>();
        for (RI_SMSEventBody eventBody : eventsBody) {
            Event event = new Event();
            event.WhatId = eventBody.whatId;
            event.Subject = eventBody.subject;
            event.StartDateTime = System.now();
            event.EndDateTime = System.now();
            event.Description = eventBody.description;
            event.Type = 'SMS';
            events.add(event);
        }
        if (!events.isEmpty()) {
            if (Schema.sObjectType.Event.isCreateable()) {
                Database.insert(events, false);
            }
        }
    }
}
