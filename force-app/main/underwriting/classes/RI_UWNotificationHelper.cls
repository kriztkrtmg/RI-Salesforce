/**
 * @description Helper class for UW notification operations to reduce complexity in ownership service
 * @author Sumee
 * @group Underwriting
 * @last modified on 09-15-2025
 * @last modified by Sumee
 */
public with sharing class RI_UWNotificationHelper {
    /**
     * @description Gets the user or queue name for the given ID
     * @param userId The user or queue ID
     * @return The user/queue name or empty string
     */
    public static String getUserName(Id userId) {
        if (userId == null) {
            return '';
        }

        try {
            // Check if it's a User
            if (userId.getSObjectType() == Schema.User.SObjectType) {
                return getUserNameFromUser(userId);
            }
            // Check if it's a Group (Queue)
            else if (userId.getSObjectType() == Schema.Group.SObjectType) {
                return getQueueNameFromGroup(userId);
            }

            return '';
        } catch (Exception e) {
            Logger.error('Failed to get user/queue name: ' + e.getMessage());
            return '';
        }
    }

    /**
     * @description Gets the user name from User object
     * @param userId The user ID
     * @return The user name or empty string
     */
    private static String getUserNameFromUser(Id userId) {
        if (!Schema.sObjectType.User.isAccessible()) {
            return '';
        }
        User user = [SELECT Name FROM User WHERE Id = :userId LIMIT 1];
        return user != null ? user.Name : '';
    }

    /**
     * @description Gets the queue name from Group object
     * @param groupId The group ID
     * @return The queue name or empty string
     */
    private static String getQueueNameFromGroup(Id groupId) {
        if (!Schema.sObjectType.Group.isAccessible()) {
            return '';
        }
        Group queue = [SELECT Name FROM Group WHERE Id = :groupId LIMIT 1];
        return queue != null ? queue.Name : '';
    }

    /**
     * @description Gets the policy name for the given policy ID
     * @param policyId The policy ID
     * @return The policy name or empty string
     */
    public static String getPolicyName(Id policyId) {
        if (policyId == null || !Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return '';
        }

        try {
            VRNA__Policy__c policy = [SELECT Name FROM VRNA__Policy__c WHERE Id = :policyId LIMIT 1];
            return policy != null ? policy.Name : '';
        } catch (Exception e) {
            Logger.error('Failed to get policy name: ' + e.getMessage());
            return '';
        }
    }

    /**
     * @description Gets the custom notification type for underwriter submissions
     * @return CustomNotificationType or null if not found
     */
    public static CustomNotificationType getNotificationType() {
        if (!Schema.sObjectType.CustomNotificationType.isAccessible()) {
            Logger.error('CustomNotificationType is not accessible');
            return null;
        }

        try {
            List<CustomNotificationType> notifTypes = [
                SELECT Id
                FROM CustomNotificationType
                WHERE DeveloperName = 'UnderwritingSubmissionUpdate'
                LIMIT 1
            ];

            if (notifTypes.isEmpty()) {
                Logger.error('CustomNotificationType not found: UnderwritingSubmissionUpdate');
                return null;
            }

            return notifTypes[0];
        } catch (Exception e) {
            Logger.error('Failed to get notification type: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Builds the notification body text
     * @param policyName The policy name
     * @param oldOwnerName The old owner name
     * @param newOwnerName The new owner name
     * @return The formatted notification body
     */
    public static String buildNotificationBody(String policyName, String oldOwnerName, String newOwnerName) {
        String notificationBody =
            'Ownership of the underwriter submission for policy \'' +
            policyName +
            '\' has been changed';

        // Add "from" part only if old owner name is not empty
        if (String.isNotBlank(oldOwnerName)) {
            notificationBody += ' from ' + oldOwnerName;
        }

        // Add "to" part only if new owner name is not empty
        if (String.isNotBlank(newOwnerName)) {
            notificationBody += ' to ' + newOwnerName;
        }

        return notificationBody + '.';
    }

    /**
     * @description Builds the list of recipients for notifications
     * @param newOwnerId The new owner ID
     * @param oldOwnerId The old owner ID
     * @return Set of recipient IDs
     */
    public static Set<String> buildRecipientsList(Id newOwnerId, Id oldOwnerId) {
        Set<String> recipients = new Set<String>();

        // Add new owner to recipients (only if it's a user)
        if (newOwnerId != null && isUser(newOwnerId)) {
            recipients.add(newOwnerId);
            Logger.debug('Preparing to send ownership assignment notification to: ' + newOwnerId);
        }

        // Add old owner to recipients (only if it's a user and different from new owner)
        if (oldOwnerId != null && oldOwnerId != newOwnerId && isUser(oldOwnerId)) {
            recipients.add(oldOwnerId);
            Logger.debug('Preparing to send ownership removal notification to: ' + oldOwnerId);
        }

        return recipients;
    }

    /**
     * @description Checks if the given ID belongs to a User
     * @param userId The ID to check
     * @return True if the ID belongs to a User
     */
    private static Boolean isUser(Id userId) {
        if (userId == null) {
            return false;
        }

        try {
            return userId.getSObjectType() == Schema.User.SObjectType;
        } catch (Exception e) {
            Logger.error('Error checking if ID is a user: ' + e.getMessage());
            return false;
        }
    }
}
