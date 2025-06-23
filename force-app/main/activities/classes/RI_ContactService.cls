/**
 * @description       : Service class for contact operations. Handles contact retrieval for different record types.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-23-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_ContactService {

    /**
     * @description : Fetches contacts associated with a given record.
     * @param recordId The Id of the record (e.g., Policy) to fetch contacts for.
     * @return List<Contact> - List of contacts associated with the record.
     */
    @AuraEnabled(cacheable=true)
    public static List<Contact> getContactsForRecord(Id recordId) {
        if (recordId == null) {
            return new List<Contact>();
        }

        if (!hasRequiredPermissions()) {
            throw new AuraHandledException('You do not have access to Contact, Account, Policy, or Task records');
        }

        String recordType = recordId.getSObjectType().getDescribe().getName();
        return getContactsByRecordType(recordId, recordType);
    }

    /**
     * @description : Fetches mortgage contacts.
     * @return List<Contact> - List of mortgage contacts.
     */
    @AuraEnabled
    public static List<Contact> getMortgageContacts() {
        if (!hasRequiredPermissions()) {
            throw new AuraHandledException('You do not have access to Contact or Account records');
        }

        return [
            SELECT Id, Name, Email
            FROM Contact
            WHERE Email != null
            AND Account.VRNA__Vendor_Type__c = 'Mortgage Company'
            ORDER BY Name
        ];
    }

    /**
     * @description : Fetches the email address of the current user.
     * @return String - The email address of the current user.
     */
    @AuraEnabled(cacheable=true)
    public static String getCurrentUserEmail() {
        if (!Schema.sObjectType.User.isAccessible()) {
            throw new AuraHandledException('You do not have access to User records');
        }
        return [SELECT Email FROM User WHERE Id = :UserInfo.getUserId()].Email;
    }

    /**
     * @description : Checks if user has required permissions for contact operations.
     * @return Boolean True if user has required permissions.
     */
    private static Boolean hasRequiredPermissions() {
        return Schema.sObjectType.Contact.isAccessible() &&
               Schema.sObjectType.Account.isAccessible() &&
               Schema.sObjectType.VRNA__Policy__c.isAccessible() &&
               Schema.sObjectType.Task.isAccessible();
    }

    /**
     * @description : Gets contacts based on record type.
     * @param recordId The record ID to get contacts for.
     * @param recordType The record type to determine contact retrieval logic.
     * @return List<Contact> List of contacts for the record.
     */
    private static List<Contact> getContactsByRecordType(Id recordId, String recordType) {
        switch on recordType {
            when 'VRNA__Policy__c' {
                return getContactsForPolicy(recordId);
            }
            when 'Account' {
                return getContactsForAccount(recordId);
            }
            when 'Contact' {
                return getContactsForContact(recordId);
            }
            when 'VRNA__Change_Request_Endorsement__c' {
                return getContactsForPolicyChangeEndorsement(recordId);
            }
            when 'Task' {
                return getContactsForTask(recordId);
            }
            when else {
                return new List<Contact>();
            }
        }
    }

    /**
     * @description : Gets contacts for a policy record.
     * @param recordId The policy record ID.
     * @return List<Contact> List of contacts associated with the policy's account.
     */
    private static List<Contact> getContactsForPolicy(Id recordId) {
        return [
            SELECT Id, Name, Email
            FROM Contact
            WHERE Email != null
            AND AccountId IN (
                SELECT VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :recordId AND VRNA__Account__c != NULL
            )
        ];
    }

    /**
     * @description : Gets contacts for an account record.
     * @param recordId The account record ID.
     * @return List<Contact> List of contacts associated with the account.
     */
    private static List<Contact> getContactsForAccount(Id recordId) {
        return [
            SELECT Id, Name, Email
            FROM Contact
            WHERE AccountId = :recordId AND Email != null
        ];
    }

    /**
     * @description : Gets contacts for a contact record.
     * @param recordId The contact record ID.
     * @return List<Contact> List containing the single contact record.
     */
    private static List<Contact> getContactsForContact(Id recordId) {
        return [
            SELECT Id, Name, Email
            FROM Contact
            WHERE Id = :recordId AND Email != null
        ];
    }

    /**
     * @description : Gets contacts for a task record.
     * @param recordId The task record ID.
     * @return List<Contact> List of contacts associated with the task's related record.
     */
    private static List<Contact> getContactsForTask(Id recordId) {
        List<Task> tasks = [
            SELECT WhatId
            FROM Task
            WHERE Id = :recordId AND WhatId != NULL
            LIMIT 1
        ];

        if (!tasks.isEmpty() && tasks[0].WhatId != null) {
            return getContactsForRecord(tasks[0].WhatId);
        }
        return new List<Contact>();
    }

    /**
     * @description : Helper method to fetch contacts associated with a policy change endorsement.
     * @param recordId The Id of the policy change endorsement record.
     * @return List<Contact> - List of contacts associated with the policy change endorsement's account.
     * @throws AuraHandledException if the user does not have access to required records.
     */
    private static List<Contact> getContactsForPolicyChangeEndorsement(Id recordId) {
        if (!Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible() ||
            !Schema.sObjectType.Contact.isAccessible()) {
            throw new AuraHandledException('You do not have access to Change Request Endorsement or Contact records');
        }

        VRNA__Change_Request_Endorsement__c policyChange = [
            SELECT VRNA__Policy__r.VRNA__Account__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE Id = :recordId AND VRNA__Policy__r.VRNA__Account__c != NULL
        ];

        if (policyChange != null) {
            return [
                SELECT Id, Name, Email
                FROM Contact
                WHERE AccountId = :policyChange.VRNA__Policy__r.VRNA__Account__c AND Email != null
            ];
        }
        return new List<Contact>();
    }
}