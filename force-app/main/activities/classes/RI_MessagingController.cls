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
        try {
            return getRecentMessagesInternal(recordId);
        } catch (RI_ServiceException e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        }
    }

    /**
     * @description REST-safe internal method for fetching recent messages
     */
    public static List<Event> getRecentMessagesInternal(Id recordId) {
        if (!Schema.sObjectType.Event.isAccessible()) {
            throw new RI_ServiceException('You do not have access to Event records');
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
     */
    @AuraEnabled
    public static void sendTwilioSMS(String toNumber, String messageBody, Id recordId) {
        try {
            RI_TwilioService.sendSMS(toNumber, messageBody, recordId);
        } catch (RI_ServiceException e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        }
    }

    /**
     * @description
     * Gets all contacts for a given record with their phone numbers
     * @param recordId - The ID of the record
     * @return List<Contact> - List of contacts with phone numbers
     */
    @AuraEnabled(cacheable=true)
    public static List<Contact> getContacts(Id recordId) {
        if (
            recordId.getSobjectType() == Schema.VRNA__Policy__c.SObjectType &&
            Schema.sObjectType.VRNA__Policy__c.isAccessible() &&
            Schema.sObjectType.Contact.isAccessible()
        ) {
            VRNA__Policy__c policy = [
                SELECT VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :recordId
                WITH USER_MODE
                LIMIT 1
            ];
            return [
                SELECT Id, Name, Phone, MobilePhone, Email
                FROM Contact
                WHERE AccountId = :policy.VRNA__Account__c AND (Phone != NULL OR MobilePhone != NULL)
            ];
        } else if (
            recordId.getSobjectType() == Schema.Account.SObjectType &&
            Schema.sObjectType.Account.isAccessible() &&
            Schema.sObjectType.Contact.isAccessible()
        ) {
            return [
                SELECT Id, Name, Phone, MobilePhone, Email
                FROM Contact
                WHERE AccountId = :recordId AND (Phone != NULL OR MobilePhone != NULL)
            ];
        } else if (
            recordId.getSobjectType() == Schema.Contact.SObjectType && Schema.sObjectType.Contact.isAccessible()
        ) {
            return [
                SELECT Id, Name, Phone, MobilePhone, Email
                FROM Contact
                WHERE Id = :recordId AND (Phone != NULL OR MobilePhone != NULL)
            ];
        } else {
            return new List<Contact>();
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
        return [
            SELECT Id, Name, Phone, MobilePhone, Email
            FROM Contact
            WHERE AccountId = :accountId AND (Phone != NULL OR MobilePhone != NULL)
        ];
    }

    /**
     * @description
     * Gets all active SMS templates for use in messaging
     * @return List<SMS_Template__c> - List of active SMS templates
     */
    @AuraEnabled(cacheable=true)
    public static List<SMS_Template__c> getSMSTemplates() {
        try {
            return getSMSTemplatesInternal();
        } catch (RI_ServiceException e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        }
    }

    /**
     * @description REST-safe internal method for fetching SMS templates
     */
    public static List<SMS_Template__c> getSMSTemplatesInternal() {
        if (!Schema.sObjectType.SMS_Template__c.isAccessible()) {
            throw new RI_ServiceException('You do not have access to SMS Template records');
        }
        return [
            SELECT Id, Name, Body__c, Category__c, Version__c, IsActive__c
            FROM SMS_Template__c
            WHERE IsActive__c = TRUE
            ORDER BY Name ASC
        ];
    }
}
