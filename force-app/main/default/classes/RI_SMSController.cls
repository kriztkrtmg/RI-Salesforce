/**
* @description
* RI_SMSController is a utility class to send SMS messages using the Twilio APP.
* This class handles SMS template retrieval and SMS sending functionality.
*
* It includes:
* - Retrieving active SMS templates
* - Sending SMS messages via Twilio
* - Creating event records for SMS tracking
*/
public with sharing class RI_SMSController {
    
    /**
    * @description
    * Retrieves all active SMS templates from the system.
    * This method is cacheable and can be used in Lightning components.
    *
    * @return List<SMS_Template__c> - List of active SMS templates with their details
    * @throws AuraHandledException - If there's an error during template retrieval
    */
    @AuraEnabled(cacheable=true)
    public static List<SMS_Template__c> getSMSTemplates() {
        try {
            // Query all active SMS templates from the database
            List<SMS_Template__c> templates = [SELECT Id, Name__c, Body__c, IsActive__c 
                                               FROM SMS_Template__c 
                                               WHERE IsActive__c = true];
            
            return templates;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching SMS templates: ' + e.getMessage());
        }
    }
    
    /**
    * @description
    * Sends an SMS message to a specified phone number using Twilio API.
    * Creates a record of the SMS in the system.
    *
    * @param toNumber - The recipient's phone number
    * @param messageBody - The content of the SMS message
    * @param accountId - The Salesforce Account ID associated with the SMS
    * @throws Exception - If there's an error during SMS sending
    */
    @AuraEnabled
    public static void sendSMS(String toNumber, String messageBody, Id accountId) {
        // Initialize list to hold SMS details
        List<TwilioSF.TwilioSendSMS.SmsDetail> smsMessagesToSend = new List<TwilioSF.TwilioSendSMS.SmsDetail>();
        // Create SMS detail object with recipient info and message
        smsMessagesToSend.add(new TwilioSF.TwilioSendSMS.SmsDetail(toNumber, messageBody, accountId));
        // Send SMS if there are messages to send
        if (!smsMessagesToSend.isEmpty()) {
            TwilioSF.TwilioSendSMS.sendSMSToNumber(smsMessagesToSend);
        }
    }
    
    /**
    * @description
    * Creates an Event record to track SMS communication history.
    * The event is linked to the related record

    * @param whatId - The ID of the related record
    * @param messageBody - The content of the SMS message
    * @return Event - The created Event record
    */
    @AuraEnabled
    public static Event createEvent(Id whatId, String messageBody) {
        // Create new Event record
        Event event = new Event();
        // Set event properties
        event.WhatId = whatId;              // Link to related record
        event.Subject = 'SMS Sent';         // Set event subject
        event.StartDateTime = System.now(); // Set start time to current time
        event.EndDateTime = System.now();   // Set end time to current time
        event.Description = messageBody;    // Store SMS content
        event.Type = 'SMS';                // Set event type
        // Insert the event record
        insert event;
        return event;
    }
}