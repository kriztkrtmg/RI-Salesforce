/**
 * @description Utility class for RI_CommAutomationEmailHelper
 *              Contains utility methods for email recipient and sender handling
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CommAutomationEmailHelperUtils {
    /**
     * @description Determines the email recipient based on automation configuration
     * @param targetRecord The target record
     * @param emailAuto The email automation configuration
     * @param automation The automation configuration
     * @param accountContactsMap Map of account IDs to their contacts (optional)
     * @return Id The recipient ID (Contact or User)
     */
    public static Id getEmailRecipient(
        sObject targetRecord,
        Email_Automation__c emailAuto,
        Communication_Automation__c automation,
        Map<Id, List<Contact>> accountContactsMap
    ) {
        try {
            String recipientType = emailAuto.Recipient_Type__c;
            String targetObject = automation.Target_Object__c;

            switch on recipientType {
                when 'Primary Contact' {
                    return getPrimaryContactRecipient(targetRecord, targetObject, accountContactsMap);
                }
                when 'Primary Producer' {
                    return getPrimaryProducerRecipient(targetRecord, targetObject);
                }
                when 'Account Manager' {
                    return getAccountManagerRecipient(targetRecord, targetObject);
                }
                when 'Owner' {
                    return (Id) targetRecord.get('OwnerId');
                }
                when 'Custom Field' {
                    return getCustomFieldRecipient(targetRecord, emailAuto);
                }
                when else {
                    return null;
                }
            }
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Gets primary contact recipient based on target object
     * @param targetRecord The target record
     * @param targetObject The target object type
     * @param accountContactsMap Map of account IDs to their contacts
     * @return Id The contact ID if found, null otherwise
     */
    private static Id getPrimaryContactRecipient(
        sObject targetRecord,
        String targetObject,
        Map<Id, List<Contact>> accountContactsMap
    ) {
        switch on targetObject {
            when 'Account' {
                List<Contact> contacts = accountContactsMap.get(targetRecord.Id);
                if (contacts != null && !contacts.isEmpty()) {
                    return contacts[0].Id;
                }
            }
            when 'Contact' {
                return (Id) targetRecord.get('Id');
            }
            when 'VRNA__Policy__c' {
                Id accountId = (Id) targetRecord.get('VRNA__Account__c');
                if (
                    accountId != null &&
                    accountContactsMap.containsKey(accountId) &&
                    accountContactsMap.get(accountId) != null
                ) {
                    return accountContactsMap.get(accountId)[0].Id;
                }
            }
        }
        return null;
    }

    /**
     * @description Gets primary producer recipient
     * @param targetRecord The target record
     * @param targetObject The target object type
     * @return Id The producer user ID if found, null otherwise
     */
    private static Id getPrimaryProducerRecipient(sObject targetRecord, String targetObject) {
        if (targetRecord == null) {
            Logger.warn('targetRecord is null in getPrimaryProducerRecipient');
            return null;
        }

        if (targetObject == 'VRNA__Policy__c' || targetObject == 'Account') {
            Id producerId = (Id) targetRecord.get('VRNA__Primary_Producer__c');
            Logger.info('Primary Producer ID from record: ' + producerId);
            if (producerId != null) {
                return producerId; // Return User ID
            } else {
                Logger.warn('VRNA__Primary_Producer__c is null on the record');
            }
        }
        return null;
    }

    /**
     * @description Gets account manager recipient
     * @param targetRecord The target record
     * @param targetObject The target object type
     * @return Id The account manager user ID if found, null otherwise
     */
    private static Id getAccountManagerRecipient(sObject targetRecord, String targetObject) {
        if (targetObject == 'VRNA__Policy__c' || targetObject == 'Account') {
            Id accountManagerId = (Id) targetRecord.get('VRNA__Account_Manager__c');
            if (accountManagerId != null) {
                return accountManagerId; // Return User ID
            }
        }
        return null;
    }

    /**
     * @description Gets custom field recipient
     * @param targetRecord The target record
     * @param emailAuto The email automation configuration
     * @return Id The contact ID from custom field if found, null otherwise
     */
    private static Id getCustomFieldRecipient(sObject targetRecord, Email_Automation__c emailAuto) {
        if (String.isNotBlank(emailAuto.Contact_Field__c)) {
            Object contactValue = targetRecord.get(emailAuto.Contact_Field__c);
            if (contactValue != null) {
                return (Id) contactValue;
            }
        }
        return null;
    }

    /**
     * @description Sets the email sender based on automation configuration
     * @param email The email message to configure
     * @param emailAuto The email automation configuration
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     * @return Id The org-wide email address ID if set
     */
    public static Id setEmailSender(
        Messaging.SingleEmailMessage email,
        Email_Automation__c emailAuto,
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap
    ) {
        try {
            // Check for null orgWideEmailMap
            if (orgWideEmailMap == null) {
                Logger.warn('orgWideEmailMap is null, cannot set email sender');
                return null;
            }

            String senderType = emailAuto.Sender_Type__c;
            String targetObject = automation.Target_Object__c;

            switch on senderType {
                when 'DoNotReply' {
                    return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
                }
                when 'PrimaryProducer' {
                    return getPrimaryProducerSender(targetRecord, targetObject, orgWideEmailMap, producerUserMap);
                }
                when 'AccountManager' {
                    return getAccountManagerSender(targetRecord, targetObject, orgWideEmailMap, accountManagerUserMap);
                }
                when 'Owner' {
                    return getOwnerSender(targetRecord, orgWideEmailMap);
                }
                when else {
                    return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
                }
            }
        } catch (Exception e) {
            Logger.warn('Error setting email sender: ' + e.getMessage());
            // Return null instead of trying to access potentially null orgWideEmailMap
            return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
        }
    }

    /**
     * @description Gets primary producer sender
     * @param targetRecord The target record
     * @param targetObject The target object type
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @return Id The org-wide email address ID for the producer
     */
    private static Id getPrimaryProducerSender(
        sObject targetRecord,
        String targetObject,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap
    ) {
        Id producerId = null;

        switch on targetObject {
            when 'VRNA__Policy__c' {
                producerId = (Id) targetRecord.get('VRNA__Primary_Producer__c');
            }
            when 'Account' {
                producerId = (Id) targetRecord.get('VRNA__Primary_Producer__c');
            }
        }

        if (producerId != null && producerUserMap != null && producerUserMap.containsKey(producerId)) {
            User producer = producerUserMap.get(producerId);
            return orgWideEmailMap.get(producer.Email);
        }

        return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
    }

    /**
     * @description Gets account manager sender
     * @param targetRecord The target record
     * @param targetObject The target object type
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param accountManagerUserMap Map of account manager users
     * @return Id The org-wide email address ID for the account manager
     */
    private static Id getAccountManagerSender(
        sObject targetRecord,
        String targetObject,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> accountManagerUserMap
    ) {
        Id accountManagerId = null;
        switch on targetObject {
            when 'VRNA__Policy__c' {
                accountManagerId = (Id) targetRecord.get('VRNA__Account_Manager__c');
            }
            when 'Account' {
                accountManagerId = (Id) targetRecord.get('VRNA__Account_Manager__c');
            }
        }

        if (
            accountManagerId != null &&
            accountManagerUserMap != null &&
            accountManagerUserMap.containsKey(accountManagerId)
        ) {
            User accountManager = accountManagerUserMap.get(accountManagerId);
            return orgWideEmailMap.get(accountManager.Email);
        }

        return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
    }

    /**
     * @description Gets owner sender
     * @param targetRecord The target record
     * @param orgWideEmailMap Map of org-wide email addresses
     * @return Id The org-wide email address ID for the owner
     */
    private static Id getOwnerSender(sObject targetRecord, Map<String, Id> orgWideEmailMap) {
        Id ownerId = (Id) targetRecord.get('OwnerId');
        if (ownerId != null && Schema.sObjectType.User.isAccessible()) {
            User owner = [SELECT Id, Email FROM User WHERE Id = :ownerId LIMIT 1];
            if (owner != null && String.isNotBlank(owner.Email)) {
                return orgWideEmailMap.get(owner.Email);
            }
        }
        return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
    }
}
