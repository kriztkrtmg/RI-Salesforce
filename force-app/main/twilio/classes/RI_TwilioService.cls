/**
 * @description
 * Service class for sending SMS messages using Twilio API.
 */
public with sharing class RI_TwilioService {
    /**
     * @description
     * Sends an SMS message to a specified phone number using Twilio API.
     * Creates a record of the SMS in the system.
     *
     * @param toNumber - The recipient's phone number
     * @param messageBody - The content of the SMS message
     * @param recordId - The Salesforce Record ID associated with the SMS
     * @throws Exception - If there's an error during SMS sending
     */
    public static void sendSMS(String toNumber, String messageBody, Id recordId) {
        Id accountId;
        if (
            recordId.getSobjectType() == Schema.VRNA__Policy__c.SObjectType &&
            Schema.sObjectType.VRNA__Policy__c.isAccessible()
        ) {
            VRNA__Policy__c policy = [
                SELECT VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :recordId
                WITH USER_MODE
                LIMIT 1
            ];
            accountId = policy.VRNA__Account__c;
        } else if (
            recordId.getSobjectType() == Schema.Account.SObjectType && Schema.sObjectType.Account.isAccessible()
        ) {
            accountId = recordId;
        } else {
            throw new AuraHandledException('Invalid record type');
        }
        // Initialize list to hold SMS details
        List<TwilioSF.TwilioSendSMS.SmsDetail> smsMessagesToSend = new List<TwilioSF.TwilioSendSMS.SmsDetail>();
        // Create SMS detail object with recipient info and message
        smsMessagesToSend.add(new TwilioSF.TwilioSendSMS.SmsDetail(toNumber, messageBody, accountId));
        // Send SMS if there are messages to send
        if (!smsMessagesToSend.isEmpty()) {
            try {
                TwilioSF.TwilioSendSMS.sendSMSToNumber(smsMessagesToSend);
                createTwilioEvent(recordId, messageBody, 'SMS Sent to Phone: ' + toNumber);
            } catch (Exception e) {
                createTwilioEvent(recordId, messageBody, 'SMS Failed to send to Phone: ' + toNumber);
                throw new AuraHandledException('Failed to send SMS: ' + e.getMessage());
            }
        }
    }

    /**
     * @description
     * Creates an Event record to track SMS communication history.
     * The event is linked to the policy record
     * @param whatId - The ID of the policy record
     * @param messageBody - The content of the SMS message
     * @param subject - The subject of the SMS message
     * @return Event - The created Event record
     */
    @TestVisible
    private static Event createTwilioEvent(Id whatId, String messageBody, String subject) {
        if (!Schema.sObjectType.Event.isCreateable()) {
            throw new AuraHandledException('You do not have access to Event records');
        }
        // Create new Event record
        Event event = new Event();
        // Set event properties
        event.WhatId = whatId; // Link to policy record
        event.Subject = subject; // Set event subject
        event.StartDateTime = System.now(); // Set start time to current time
        event.EndDateTime = System.now(); // Set end time to current time
        event.Description = messageBody; // Store SMS content
        event.Type = 'SMS'; // Set event type
        if (whatId.getSobjectType() == Schema.VRNA__Policy__c.SObjectType) {
            event.Policy__c = whatId; // Link to policy
        }
        // Insert the event record
        insert event;
        return event;
    }
}
