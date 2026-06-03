/**
 * @description Helper class for email preview operations
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_EmailPreviewHelper {
    /**
     * @description Gets the appropriate recipient for email template rendering using existing utility methods
     * @param recordId The ID of the record (Policy, Account, etc.)
     * @param recipientType The type of recipient (Primary Contact, Primary Producer, etc.)
     * @return Id The recipient ID (Contact or User) to use for email template rendering
     */
    public static Id getRecipientForEmailTemplate(String recordId, String recipientType) {
        try {
            if (String.isBlank(recordId)) {
                return null;
            }

            // Get the target record with necessary fields for recipient resolution
            Id recordIdTyped = Id.valueOf(recordId);
            String objectType = recordIdTyped.getSObjectType().getDescribe().getName();
            sObject targetRecord = getRecordWithFields(recordId, objectType);

            if (targetRecord == null) {
                return null;
            }

            // Create a mock email automation object with the recipient type
            Email_Automation__c mockEmailAuto = new Email_Automation__c();
            mockEmailAuto.Recipient_Type__c = recipientType;

            // Create a mock automation object with the target object type
            Communication_Automation__c mockAutomation = new Communication_Automation__c();
            mockAutomation.Target_Object__c = objectType;

            // Get account ID based on record type and build account contacts map using existing method
            Id accountId = getAccountIdFromRecord(targetRecord, objectType);
            Set<Id> accountIds = new Set<Id>();
            if (accountId != null) {
                accountIds.add(accountId);
            }
            Map<Id, List<Contact>> accountContactsMap = RI_CommAutomationDataBuilder.buildAccountContactsMap(
                accountIds
            );

            // Use the existing utility method to get the recipient
            return RI_CommAutomationEmailHelperUtils.getEmailRecipient(
                targetRecord,
                mockEmailAuto,
                mockAutomation,
                accountContactsMap
            );
        } catch (Exception e) {
            Logger.error('Error getting recipient for email template: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Gets the sender ID for email template rendering using existing utility methods
     * @param recordId The ID of the record (Policy, Account, etc.)
     * @param senderType The type of sender (DoNotReply, PrimaryProducer, AccountManager, Owner)
     * @return Id The sender user ID
     */
    public static Id getSenderForEmailTemplate(String recordId, String senderType) {
        try {
            if (String.isBlank(recordId) || String.isBlank(senderType)) {
                return null;
            }

            // DoNotReply doesn't have a user ID
            if (senderType == 'DoNotReply') {
                return null;
            }

            // Get the target record with necessary fields for sender resolution
            Id recordIdTyped = Id.valueOf(recordId);
            String objectType = recordIdTyped.getSObjectType().getDescribe().getName();
            sObject targetRecord = getRecordWithFields(recordId, objectType);

            if (targetRecord == null) {
                return null;
            }

            // Create a mock email automation object with sender type mapped to recipient type
            // The sender types map directly to recipient resolution logic
            Email_Automation__c mockEmailAuto = new Email_Automation__c();

            // Map sender types to recipient types for reusing the existing logic
            String mappedRecipientType = senderType;
            if (senderType == 'PrimaryProducer') {
                mappedRecipientType = 'Primary Producer';
            } else if (senderType == 'AccountManager') {
                mappedRecipientType = 'Account Manager';
            }
            mockEmailAuto.Recipient_Type__c = mappedRecipientType;

            // Create a mock automation object with the target object type
            Communication_Automation__c mockAutomation = new Communication_Automation__c();
            mockAutomation.Target_Object__c = objectType;

            // Reuse the existing recipient resolution logic for sender
            return RI_CommAutomationEmailHelperUtils.getEmailRecipient(
                targetRecord,
                mockEmailAuto,
                mockAutomation,
                new Map<Id, List<Contact>>()
            ); // Empty map since senders are always users
        } catch (Exception e) {
            Logger.error('Error getting sender for email template: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Gets the name and email of a recipient (Contact or User)
     * @param recipientId The recipient ID
     * @param recipientType The recipient type to display as fallback
     * @return Map<String, String> Map with 'name' and 'email' keys
     */
    public static Map<String, String> getRecipientDetails(Id recipientId, String recipientType) {
        Map<String, String> details = RI_EmailPreviewDetailsUtil.createDefaultDetailsMap(recipientType);

        if (recipientId == null) {
            return details;
        }

        try {
            String objectType = recipientId.getSObjectType().getDescribe().getName();

            if (objectType == 'Contact') {
                return RI_EmailPreviewDetailsUtil.getContactDetails(recipientId, details);
            } else if (objectType == 'User') {
                return RI_EmailPreviewDetailsUtil.getUserDetails(recipientId, details);
            }

            return details;
        } catch (Exception e) {
            return details;
        }
    }

    /**
     * @description Gets the name and email of a sender
     * @param senderId The sender user ID
     * @param senderType The sender type
     * @return Map<String, String> Map with 'name' and 'email' keys
     */
    public static Map<String, String> getSenderDetails(Id senderId, String senderType) {
        Map<String, String> details = new Map<String, String>();

        try {
            if (senderType == 'DoNotReply') {
                details.put('name', 'Renegade Insurance');
                details.put('email', 'donotreply@renegadeinsurance.com');
                return details;
            }

            // Map sender type to display name
            String senderDisplayName = RI_EmailPreviewDetailsUtil.getSenderDisplayName(senderType);

            if (senderId == null) {
                details.put('name', senderDisplayName);
                details.put('email', '');
                return details;
            }

            details = RI_EmailPreviewDetailsUtil.createDefaultDetailsMap(senderDisplayName);
            return RI_EmailPreviewDetailsUtil.getUserDetails(senderId, details);
        } catch (Exception e) {
            details.put(
                'name',
                senderType != null ? RI_EmailPreviewDetailsUtil.getSenderDisplayName(senderType) : 'Unknown'
            );
            details.put('email', '');
            return details;
        }
    }

    /**
     * @description Gets a record with all necessary fields for email preview
     * @param recordId The record ID
     * @param objectType The object type
     * @return sObject The record with necessary fields
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static sObject getRecordWithFields(String recordId, String objectType) {
        try {
            if (objectType == 'VRNA__Policy__c') {
                List<VRNA__Policy__c> policies = [
                    SELECT
                        Id,
                        OwnerId,
                        VRNA__House__c,
                        VRNA__Primary_Producer__c,
                        VRNA__Account_Manager__c,
                        VRNA__Account__c
                    FROM VRNA__Policy__c
                    WHERE Id = :recordId
                    LIMIT 1
                ];
                return policies.isEmpty() ? null : policies[0];
            } else if (objectType == 'Account') {
                List<Account> accounts = [
                    SELECT Id, OwnerId, VRNA__Primary_Producer__c, VRNA__Account_Manager__c
                    FROM Account
                    WHERE Id = :recordId
                    LIMIT 1
                ];
                return accounts.isEmpty() ? null : accounts[0];
            } else if (objectType == 'Contact') {
                List<Contact> contacts = [
                    // Include Email so primary-contact resolution can validate and return the Contact
                    SELECT Id, OwnerId, AccountId, Email
                    FROM Contact
                    WHERE Id = :recordId
                    LIMIT 1
                ];
                return contacts.isEmpty() ? null : contacts[0];
            }
            return null;
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Gets account ID from a target record based on object type
     * @param targetRecord The target record
     * @param objectType The object type
     * @return Id The account ID
     */
    private static Id getAccountIdFromRecord(sObject targetRecord, String objectType) {
        try {
            if (objectType == 'VRNA__Policy__c') {
                return (Id) targetRecord.get('VRNA__Account__c');
            } else if (objectType == 'Account') {
                return (Id) targetRecord.get('Id');
            } else if (objectType == 'Contact') {
                return (Id) targetRecord.get('AccountId');
            }
            return null;
        } catch (Exception e) {
            return null;
        }
    }
}
