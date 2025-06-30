/**
 * @description       : Controller for fetching recent SMS messages related to a Policy or Account.
 * @author            : Arijeet
 * @group             : Messaging
 * @last modified on  : 06-21-2025
 * @last modified by  : Arijeet
 **/
public with sharing class RI_MessagingController {
    /**
     * @description : Fetches recent SMS messages for a given record (Policy or Account).
     * @param recordId The Id of the Policy or Account.
     * @return List<Event> - List of recent SMS Event records.
     * @throws AuraHandledException if the user does not have access to Event records.
     */
    @AuraEnabled(cacheable=true)
    public static List<Event> getRecentMessages(Id recordId) {
        if (!Schema.sObjectType.Event.isAccessible()) {
            throw new AuraHandledException('You do not have access to Event records');
        }
        return [
            SELECT Id, Subject, Description, Policy__c, Policy__r.VRNA__Account__c, AccountId, CreatedDate, Type
            FROM Event
            WHERE
                Type = 'SMS'
                AND (Policy__c = :recordId
                OR AccountId = :recordId
                OR Policy__r.VRNA__Account__c = :recordId)
            ORDER BY CreatedDate DESC
            LIMIT 5
        ];
    }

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
    @AuraEnabled
    public static void sendTwilioSMS(String toNumber, String messageBody, Id recordId) {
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
    @AuraEnabled
    public static Event createTwilioEvent(Id whatId, String messageBody, String subject) {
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
        event.Policy__c = whatId; // Link to policy
        // Insert the event record
        insert event;
        return event;
    }

    /**
     * @description
     * Gets all contacts for a given record with their phone numbers
     * @param recordId - The ID of the record
     * @return List<Contact> - List of contacts with phone numbers
     */
    @AuraEnabled(cacheable=true)
    public static List<Contact> getContacts(Id recordId) {
        if (!Schema.sObjectType.Contact.isAccessible()) {
            throw new AuraHandledException('You do not have access to Contact records');
        }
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
            return [SELECT Id, Name, Phone, MobilePhone, Email FROM Contact WHERE AccountId = :policy.VRNA__Account__c];
        } else if (
            recordId.getSobjectType() == Schema.Account.SObjectType && Schema.sObjectType.Account.isAccessible()
        ) {
            return [SELECT Id, Name, Phone, MobilePhone, Email FROM Contact WHERE AccountId = :recordId];
        } else {
            throw new AuraHandledException('Invalid record type');
        }
    }

    /**
     * @description
     * Gets all contacts for a given record with their phone numbers
     * @param accountId - The ID of the account
     * @return List<Contact> - List of contacts with phone numbers
     */
    @AuraEnabled(cacheable=true)
    public static List<Contact> getContactsForAccount(Id accountId) {
        if (!Schema.sObjectType.Contact.isAccessible()) {
            throw new AuraHandledException('You do not have access to Contact records');
        }
        return [SELECT Id, Name, Phone, MobilePhone, Email FROM Contact WHERE AccountId = :accountId];
    }

    /**
     * @description
     * Gets all active SMS templates for use in messaging
     * @return List<SMS_Template__c> - List of active SMS templates
     */
    @AuraEnabled(cacheable=true)
    public static List<SMS_Template__c> getSMSTemplates() {
        if (!Schema.sObjectType.SMS_Template__c.isAccessible()) {
            throw new AuraHandledException('You do not have access to SMS Template records');
        }
        return [
            SELECT Id, Name, Body__c, Category__c, Version__c, IsActive__c
            FROM SMS_Template__c
            WHERE IsActive__c = TRUE
            ORDER BY Name ASC
        ];
    }
}
