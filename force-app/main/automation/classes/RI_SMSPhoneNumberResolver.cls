/**
 * @description Helper class for resolving phone numbers from contacts for SMS automation
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_SMSPhoneNumberResolver {
    /**
     * @description Gets the appropriate phone number for a record based on recipient type
     * @param targetRecord The target record
     * @param recipientType The recipient type (Contact Phone or Contact Mobile)
     * @param bulkData Pre-queried data
     * @return String The phone number, or null if not found
     */
    public static String getPhoneNumberForRecord(
        sObject targetRecord,
        String recipientType,
        Map<String, Object> bulkData
    ) {
        try {
            Logger.info('Getting phone number for record: ' + targetRecord.Id + ', recipientType: ' + recipientType);

            // Get the first contact for the account
            Contact contact = getFirstContactForRecord(targetRecord, bulkData);
            if (contact == null) {
                Logger.warn('No contact found for record: ' + targetRecord.Id);
                return null;
            }

            Logger.info(
                'Found contact: ' + contact.Id + ', Phone: ' + contact.Phone + ', MobilePhone: ' + contact.MobilePhone
            );

            // Get the phone number based on recipient type
            String phoneNumber = getPhoneFromContact(contact, recipientType);

            Logger.info('Phone number from contact: ' + phoneNumber);

            // Clean and validate phone number
            String validatedPhone = validateAndCleanPhoneNumber(phoneNumber);
            Logger.info('Validated phone number: ' + validatedPhone);

            return validatedPhone;
        } catch (Exception e) {
            Logger.error('Error getting phone number for record: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Gets the first contact for a target record
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Contact The first contact, or null if not found
     */
    private static Contact getFirstContactForRecord(sObject targetRecord, Map<String, Object> bulkData) {
        // Get the account ID from the target record
        Id accountId = getAccountIdForRecord(targetRecord);
        if (accountId == null) {
            Logger.warn('No account ID found for record: ' + targetRecord.Id);
            return null;
        }

        // Get contacts for the account from bulk data
        Map<Id, List<Contact>> accountContactsMap = (Map<Id, List<Contact>>) bulkData.get('accountContactsMap');
        if (accountContactsMap == null || !accountContactsMap.containsKey(accountId)) {
            Logger.warn('No contacts found in bulk data for account ID: ' + accountId);
            return null;
        }

        List<Contact> contacts = accountContactsMap.get(accountId);
        if (contacts == null || contacts.isEmpty()) {
            Logger.warn('No contacts available for account: ' + accountId);
            return null;
        }

        // Use the first contact found
        return contacts[0];
    }

    /**
     * @description Gets phone number from contact based on recipient type
     * @param contact The contact record
     * @param recipientType The recipient type
     * @return String The phone number, or null if not found
     */
    private static String getPhoneFromContact(Contact contact, String recipientType) {
        // Get recipient type values from field metadata
        Map<String, String> recipientTypeMap = getSMSRecipientTypeValues();

        Logger.info('Recipient type map: ' + recipientTypeMap);
        Logger.info('Checking recipientType: "' + recipientType + '"');

        String contactPhoneType = recipientTypeMap.get('Contact Phone');
        String contactMobileType = recipientTypeMap.get('Contact Mobile');

        if (recipientType != null && recipientType.equals(contactPhoneType)) {
            Logger.info('Matched Contact Phone type');
            // Try Contact Phone first, then fall back to Mobile
            if (String.isNotBlank(contact.Phone)) {
                return contact.Phone;
            }
            return contact.MobilePhone;
        } else if (recipientType != null && recipientType.equals(contactMobileType)) {
            Logger.info('Matched Contact Mobile type');
            // Try Contact Mobile first, then fall back to Phone
            if (String.isNotBlank(contact.MobilePhone)) {
                return contact.MobilePhone;
            }
            return contact.Phone;
        }

        Logger.warn('Recipient type did not match any known types. RecipientType: "' + recipientType + '"');
        return null;
    }

    /**
     * @description Validates and cleans a phone number
     * @param phoneNumber The phone number to validate
     * @return String The cleaned phone number, or null if invalid
     */
    private static String validateAndCleanPhoneNumber(String phoneNumber) {
        if (String.isBlank(phoneNumber)) {
            Logger.warn('Phone number is blank');
            return null;
        }

        Logger.info('Raw phone number: "' + phoneNumber + '"');

        // Clean phone number
        String cleanedNumber = cleanPhoneNumber(phoneNumber);
        Logger.info(
            'Cleaned phone number: "' +
                cleanedNumber +
                '" (length: ' +
                (cleanedNumber != null ? cleanedNumber.length() : 0) +
                ')'
        );

        // Validate phone number
        if (isValidPhoneNumber(cleanedNumber)) {
            Logger.info('Phone number validation passed');
            return cleanedNumber;
        }

        Logger.warn('Phone number validation failed for: "' + cleanedNumber + '"');
        return null;
    }

    /**
     * @description Gets the account ID from a target record
     * @param targetRecord The target record
     * @return Id The account ID, or null if not found
     */
    private static Id getAccountIdForRecord(sObject targetRecord) {
        try {
            String objectType = targetRecord.getSObjectType().getDescribe().getName();

            if (objectType == 'Account') {
                return (Id) targetRecord.get('Id');
            } else if (objectType == 'VRNA__Policy__c') {
                return (Id) targetRecord.get('VRNA__Account__c');
            } else if (objectType == 'Contact') {
                return (Id) targetRecord.get('AccountId');
            } else {
                Logger.warn('Unsupported object type for SMS: ' + objectType);
                return null;
            }
        } catch (Exception e) {
            Logger.error('Error getting account ID for record: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Cleans a phone number by removing non-numeric characters
     * @param phoneNumber The raw phone number
     * @return String The cleaned phone number
     */
    private static String cleanPhoneNumber(String phoneNumber) {
        if (String.isBlank(phoneNumber)) {
            return null;
        }

        // Remove all non-numeric characters
        return phoneNumber.replaceAll('[^0-9]', '');
    }

    /**
     * @description Validates if a phone number is valid (basic validation)
     * @param phoneNumber The phone number to validate
     * @return Boolean True if valid, false otherwise
     */
    private static Boolean isValidPhoneNumber(String phoneNumber) {
        if (String.isBlank(phoneNumber)) {
            Logger.warn('Phone number validation: number is blank');
            return false;
        }

        // Basic validation: should be 9-15 digits (9 to support various international formats)
        Boolean isValid = phoneNumber.length() >= 9 && phoneNumber.length() <= 15;
        Logger.info('Phone number validation: length=' + phoneNumber.length() + ', valid=' + isValid);
        return isValid;
    }

    /**
     * @description Gets SMS recipient type values from field metadata
     * @return Map<String, String> Map of recipient type constants to their API values
     */
    private static Map<String, String> getSMSRecipientTypeValues() {
        Map<String, String> recipientTypeMap = new Map<String, String>();

        try {
            // Get the SMS_Automation__c.Recipient_Type__c field describe
            Schema.DescribeFieldResult fieldDescribe = SMS_Automation__c.Recipient_Type__c.getDescribe();
            List<Schema.PicklistEntry> picklistValues = fieldDescribe.getPicklistValues();

            for (Schema.PicklistEntry entry : picklistValues) {
                if (entry.isActive()) {
                    String value = entry.getValue();
                    if (value == 'Contact Phone') {
                        recipientTypeMap.put('Contact Phone', value);
                    } else if (value == 'Contact Mobile') {
                        recipientTypeMap.put('Contact Mobile', value);
                    }
                }
            }
        } catch (Exception e) {
            Logger.error('Error getting SMS recipient type values: ' + e.getMessage());
            // Fallback to hardcoded values if metadata access fails
            recipientTypeMap.put('Contact Phone', 'Contact Phone');
            recipientTypeMap.put('Contact Mobile', 'Contact Mobile');
        }

        return recipientTypeMap;
    }
}
