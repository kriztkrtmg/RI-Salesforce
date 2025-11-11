/**
 * @description Utility class for retrieving recipient and sender details
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_EmailPreviewDetailsUtil {
    /**
     * @description Creates default details map with fallback values
     * @param fallbackName The fallback name to use
     * @return Map<String, String> Map with default values
     */
    public static Map<String, String> createDefaultDetailsMap(String fallbackName) {
        Map<String, String> details = new Map<String, String>();
        details.put('name', fallbackName != null ? fallbackName : 'Unknown');
        details.put('email', '');
        return details;
    }

    /**
     * @description Gets contact name and email
     * @param contactId The contact ID
     * @param defaultDetails The default details map to update
     * @return Map<String, String> Map with contact details
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Map<String, String> getContactDetails(Id contactId, Map<String, String> defaultDetails) {
        List<Contact> contacts = [SELECT Name, Email FROM Contact WHERE Id = :contactId LIMIT 1];
        if (!contacts.isEmpty()) {
            defaultDetails.put('name', contacts[0].Name);
            defaultDetails.put('email', contacts[0].Email != null ? contacts[0].Email : '');
        }
        return defaultDetails;
    }

    /**
     * @description Gets user name and email
     * @param userId The user ID
     * @param defaultDetails The default details map to update
     * @return Map<String, String> Map with user details
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Map<String, String> getUserDetails(Id userId, Map<String, String> defaultDetails) {
        List<User> users = [SELECT Name, Email FROM User WHERE Id = :userId LIMIT 1];
        if (!users.isEmpty()) {
            defaultDetails.put('name', users[0].Name);
            defaultDetails.put('email', users[0].Email != null ? users[0].Email : '');
        }
        return defaultDetails;
    }

    /**
     * @description Converts sender type to display name
     * @param senderType The sender type
     * @return String The display name
     */
    public static String getSenderDisplayName(String senderType) {
        if (senderType == 'PrimaryProducer') {
            return 'Primary Producer';
        } else if (senderType == 'AccountManager') {
            return 'Account Manager';
        } else if (senderType == 'Owner') {
            return 'Owner';
        }
        return senderType != null ? senderType : 'Unknown';
    }
}
