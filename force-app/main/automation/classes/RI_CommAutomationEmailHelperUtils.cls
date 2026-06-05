/**
 * @description Utility class for RI_CommAutomationEmailHelper
 *              Contains utility methods for email recipient and sender handling
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.ExcessiveParameterList,PMD.CognitiveComplexity,PMD.CyclomaticComplexity')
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
                    // House policies have no Primary Producer; the Account Manager is the responsible recipient.
                    if (isHousePolicy(targetRecord, targetObject)) {
                        return getAccountManagerRecipient(targetRecord, targetObject);
                    }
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
                if (contacts != null && !contacts.isEmpty() && contacts[0].Email != null) {
                    return contacts[0].Id;
                }
            }
            when 'Contact' {
                Contact contact = (Contact) targetRecord;
                if (String.isNotBlank(contact.Email)) {
                    return contact.Id;
                }
            }
            when 'VRNA__Policy__c', 'VRNA__Change_Request_Endorsement__c' {
                // Policy Change: targetRecord is the resolved Policy, so use Policy account for Primary Contact
                Id accountId = (Id) targetRecord.get('VRNA__Account__c');
                if (
                    accountId != null &&
                    accountContactsMap != null &&
                    accountContactsMap.containsKey(accountId) &&
                    accountContactsMap.get(accountId) != null &&
                    accountContactsMap.get(accountId).size() > 0 &&
                    String.isNotBlank(accountContactsMap.get(accountId)[0].Email)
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

        // Policy Change: targetRecord is the resolved Policy, so use Policy primary producer
        if (
            targetObject == 'VRNA__Policy__c' ||
            targetObject == 'VRNA__Change_Request_Endorsement__c' ||
            targetObject == 'Account'
        ) {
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
        // Policy Change: targetRecord is the resolved Policy, so use Policy account manager
        if (
            targetObject == 'VRNA__Policy__c' ||
            targetObject == 'VRNA__Change_Request_Endorsement__c' ||
            targetObject == 'Account'
        ) {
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
                    // House policies have no Primary Producer; fall back to the Account Manager as sender.
                    if (isHousePolicy(targetRecord, targetObject)) {
                        return getAccountManagerSender(
                            email,
                            targetRecord,
                            targetObject,
                            orgWideEmailMap,
                            accountManagerUserMap
                        );
                    }
                    return getPrimaryProducerSender(
                        email,
                        targetRecord,
                        targetObject,
                        orgWideEmailMap,
                        producerUserMap
                    );
                }
                when 'AccountManager' {
                    return getAccountManagerSender(
                        email,
                        targetRecord,
                        targetObject,
                        orgWideEmailMap,
                        accountManagerUserMap
                    );
                }
                when 'Owner' {
                    return getOwnerSender(email, targetRecord, orgWideEmailMap);
                }
                when else {
                    return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
                }
            }
        } catch (Exception e) {
            Logger.warn('Error setting email sender: ' + e.getMessage());
            return orgWideEmailMap != null ? orgWideEmailMap.get('donotreply@renegadeinsurance.com') : null;
        }
    }

    /**
     * @description Gets primary producer sender
     * @param email The email message to configure
     * @param targetRecord The target record
     * @param targetObject The target object type
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @return Id The org-wide email address ID for the producer
     */
    private static Id getPrimaryProducerSender(
        Messaging.SingleEmailMessage email,
        sObject targetRecord,
        String targetObject,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap
    ) {
        Id producerId = null;

        // Policy Change: targetRecord is the resolved Policy
        switch on targetObject {
            when 'VRNA__Policy__c', 'VRNA__Change_Request_Endorsement__c' {
                producerId = (Id) targetRecord.get('VRNA__Primary_Producer__c');
            }
            when 'Account' {
                producerId = (Id) targetRecord.get('VRNA__Primary_Producer__c');
            }
        }

        return getProducerSender(email, producerId, orgWideEmailMap, producerUserMap);
    }

    /**
     * @description Gets producer sender
     * @param email The email message to configure
     * @param producerId The producer ID
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @return Id The org-wide email address ID for the producer
     */
    private static Id getProducerSender(
        Messaging.SingleEmailMessage email,
        Id producerId,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap
    ) {
        if (producerId != null && producerUserMap != null && producerUserMap.containsKey(producerId)) {
            User producer = producerUserMap.get(producerId);
            if (producer != null && String.isNotBlank(producer.Email) && orgWideEmailMap.containsKey(producer.Email)) {
                email.setReplyTo(producer.Email);
                return orgWideEmailMap.get(producer.Email);
            } else if (String.isNotBlank(producer.Email)) {
                email.setReplyTo(producer.Email);
            }
        }
        return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
    }
    /**
     * @description Gets account manager sender
     * @param email The email message to configure
     * @param targetRecord The target record
     * @param targetObject The target object type
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param accountManagerUserMap Map of account manager users
     * @return Id The org-wide email address ID for the account manager
     */
    private static Id getAccountManagerSender(
        Messaging.SingleEmailMessage email,
        sObject targetRecord,
        String targetObject,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> accountManagerUserMap
    ) {
        Id accountManagerId = null;
        // Policy Change: targetRecord is the resolved Policy
        switch on targetObject {
            when 'VRNA__Policy__c', 'VRNA__Change_Request_Endorsement__c' {
                accountManagerId = (Id) targetRecord.get('VRNA__Account_Manager__c');
            }
            when 'Account' {
                accountManagerId = (Id) targetRecord.get('VRNA__Account_Manager__c');
            }
        }

        return getAccountManagerSender(email, accountManagerId, orgWideEmailMap, accountManagerUserMap);
    }

    /**
     * @description Gets account manager sender
     * @param email The email message to configure
     * @param accountManagerId The account manager ID
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param accountManagerUserMap Map of account manager users
     * @return Id The org-wide email address ID for the account manager
     */
    private static Id getAccountManagerSender(
        Messaging.SingleEmailMessage email,
        Id accountManagerId,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> accountManagerUserMap
    ) {
        if (
            accountManagerId != null &&
            accountManagerUserMap != null &&
            accountManagerUserMap.containsKey(accountManagerId)
        ) {
            User accountManager = accountManagerUserMap.get(accountManagerId);
            if (
                accountManager != null &&
                String.isNotBlank(accountManager.Email) &&
                orgWideEmailMap.containsKey(accountManager.Email)
            ) {
                email.setReplyTo(accountManager.Email);
                return orgWideEmailMap.get(accountManager.Email);
            } else if (String.isNotBlank(accountManager.Email)) {
                email.setReplyTo(accountManager.Email);
            }
        }
        return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
    }

    /**
     * @description True when the target is a House policy (or a House policy resolved from a
     *              Change Request Endorsement). House policies have no Primary Producer, so the
     *              Account Manager is used as the responsible sender/recipient.
     * @param targetRecord The target record (a Policy at processing time, even for CRE automations)
     * @param targetObject The automation's target object API name
     * @return Boolean True if this is a House policy
     */
    private static Boolean isHousePolicy(sObject targetRecord, String targetObject) {
        // Only Policy / Change Request Endorsement targets have the House concept; Account
        // targets intentionally have no House → Account Manager fallback.
        if (targetObject != 'VRNA__Policy__c' && targetObject != 'VRNA__Change_Request_Endorsement__c') {
            return false;
        }
        if (targetRecord == null) {
            return false;
        }
        // Use getPopulatedFieldsAsMap so a caller that did not query VRNA__House__c yields
        // false instead of throwing SObjectException (the scheduler query always selects it).
        return targetRecord.getPopulatedFieldsAsMap().get('VRNA__House__c') == true;
    }

    /**
     * @description Gets owner sender
     * @param email The email message to configure
     * @param targetRecord The target record
     * @param orgWideEmailMap Map of org-wide email addresses
     * @return Id The org-wide email address ID for the owner
     */
    private static Id getOwnerSender(
        Messaging.SingleEmailMessage email,
        sObject targetRecord,
        Map<String, Id> orgWideEmailMap
    ) {
        Id ownerId = (Id) targetRecord.get('OwnerId');
        if (ownerId != null && Schema.sObjectType.User.isAccessible()) {
            User owner = [SELECT Id, Email FROM User WHERE Id = :ownerId LIMIT 1];
            if (owner != null && String.isNotBlank(owner.Email) && orgWideEmailMap.containsKey(owner.Email)) {
                email.setReplyTo(owner.Email);
                return orgWideEmailMap.get(owner.Email);
            } else if (String.isNotBlank(owner.Email)) {
                email.setReplyTo(owner.Email);
            }
        }
        return orgWideEmailMap.get('donotreply@renegadeinsurance.com');
    }
}
