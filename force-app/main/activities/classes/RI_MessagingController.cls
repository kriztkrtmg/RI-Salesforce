/**
 * @description       : Controller for fetching recent SMS messages related to a Policy or Account.
 * @author            : Arijeet
 * @group             : Messaging
 * @last modified on  : 06-17-2025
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
        if (!Event.SObjectType.getDescribe().isAccessible()) {
            throw new AuraHandledException('You do not have access to Event records');
        }
        return [
            SELECT Id, Subject, Description, Policy__c, AccountId, CreatedDate
            FROM Event
            WHERE Type = 'SMS' 
            AND (Policy__c = :recordId OR AccountId = :recordId)
            ORDER BY CreatedDate DESC
            LIMIT 5
        ];
    }
} 