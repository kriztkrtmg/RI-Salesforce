/**
 * @description Service class for handling underwriter submission ownership changes and notifications
 * @author Sumee
 * @group Underwriting
 * @last modified on 09-09-2025
 * @last modified by Sumee
 */
public with sharing class RI_UnderwritingOwnershipService {
    /**
     * @description Validates that only UW Admins can change ownership of submissions
     * @param newSubmission The new submission record
     * @param oldSubmission The old submission record
     */
    public static void validateOwnershipChange(
        Underwriting_Submission__c newSubmission,
        Underwriting_Submission__c oldSubmission
    ) {
        // Allow queue-to-user ownership changes (claiming submissions)
        if (isQueueToUserOwnershipChange(oldSubmission.OwnerId, newSubmission.OwnerId)) {
            Logger.debug('Allowing queue-to-user ownership change for submission: ' + newSubmission.Id);
            return;
        }

        // Check if current user has UW Admin Access permission for other ownership changes
        Boolean hasUWAdminAccess = RI_UnderwriterPipelineController.checkUWAdminAccess();

        if (!hasUWAdminAccess) {
            newSubmission.addError(
                'Looks like you don\'t have access to change the owner of this underwriter submission.'
            );
            Logger.error('Non-UW Admin user attempted to change ownership of submission: ' + newSubmission.Id);
            Logger.saveLog();
        }
    }

    /**
     * @description Checks if this is a queue-to-user ownership change (claiming submission)
     * @param oldOwnerId The old owner ID
     * @param newOwnerId The new owner ID
     * @return True if this is a queue-to-user change
     */
    private static Boolean isQueueToUserOwnershipChange(Id oldOwnerId, Id newOwnerId) {
        // Check if old owner is a queue and new owner is a user
        try {
            // Get the RNG Underwriters Queue ID using the existing service
            Id queueId = RI_UnderwriterStatusService.getUnderwritersQueueId();

            if (queueId == null) {
                return false;
            }

            // Check if old owner is the queue and new owner is a user (not a queue)
            if (oldOwnerId == queueId) {
                return isUser(newOwnerId);
            }

            return false;
        } catch (Exception e) {
            Logger.error('Error checking queue-to-user ownership change: ' + e.getMessage());
            return false;
        }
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

        // Use the SObjectType to check if the ID belongs to a User
        // This is more reliable than querying the User object
        try {
            return userId.getSObjectType() == Schema.User.SObjectType;
        } catch (Exception e) {
            Logger.error('Error checking if ID is a user: ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Sends notifications to both new and previous owners when ownership changes
     * @param newSubmission The new submission record
     * @param oldSubmission The old submission record
     */
    public static void sendOwnershipChangeNotifications(
        Underwriting_Submission__c newSubmission,
        Underwriting_Submission__c oldSubmission
    ) {
        try {
            // Get notification data
            OwnershipNotificationData notifData = getOwnershipNotificationData(newSubmission, oldSubmission);

            // Get notification type
            CustomNotificationType notifType = getNotificationType();
            if (notifType == null) {
                return;
            }

            // Send notifications
            sendNotificationsToOwners(notifData, notifType, newSubmission.Id);
        } catch (Exception e) {
            Logger.error('Failed to send ownership change notifications: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Helper class to hold notification data
     */
    private class OwnershipNotificationData {
        public String policyName;
        public String newOwnerName;
        public String oldOwnerName;
        public Id newOwnerId;
        public Id oldOwnerId;
    }

    /**
     * @description Gets the data needed for ownership change notifications
     * @param newSubmission The new submission record
     * @param oldSubmission The old submission record
     * @return OwnershipNotificationData object with notification data
     */
    private static OwnershipNotificationData getOwnershipNotificationData(
        Underwriting_Submission__c newSubmission,
        Underwriting_Submission__c oldSubmission
    ) {
        OwnershipNotificationData data = new OwnershipNotificationData();

        // Get policy name
        data.policyName = getPolicyName(newSubmission.Policy__c);

        // Get user data
        data.newOwnerId = newSubmission.OwnerId;
        data.oldOwnerId = oldSubmission.OwnerId;
        data.newOwnerName = getUserName(newSubmission.OwnerId);
        data.oldOwnerName = getUserName(oldSubmission.OwnerId);

        return data;
    }

    /**
     * @description Gets the policy name for the given policy ID
     * @param policyId The policy ID
     * @return The policy name or empty string
     */
    private static String getPolicyName(Id policyId) {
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
     * @description Gets the user name for the given user ID
     * @param userId The user ID
     * @return The user name or empty string
     */
    private static String getUserName(Id userId) {
        if (userId == null || !Schema.sObjectType.User.isAccessible()) {
            return '';
        }

        try {
            User user = [SELECT Name FROM User WHERE Id = :userId LIMIT 1];
            return user != null ? user.Name : '';
        } catch (Exception e) {
            Logger.error('Failed to get user name: ' + e.getMessage());
            return '';
        }
    }

    /**
     * @description Gets the custom notification type for underwriter submissions
     * @return CustomNotificationType or null if not found
     */
    private static CustomNotificationType getNotificationType() {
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
     * @description Sends notifications to the new and old owners
     * @param data The notification data
     * @param notifType The notification type
     * @param submissionId The submission ID
     */
    private static void sendNotificationsToOwners(
        OwnershipNotificationData data,
        CustomNotificationType notifType,
        Id submissionId
    ) {
        Set<String> recipients = new Set<String>();

        // Add new owner to recipients
        if (data.newOwnerId != null) {
            recipients.add(data.newOwnerId);
            Logger.debug('Preparing to send ownership assignment notification to: ' + data.newOwnerId);
        }

        // Add old owner to recipients (if different from new owner)
        if (data.oldOwnerId != null && data.oldOwnerId != data.newOwnerId) {
            recipients.add(data.oldOwnerId);
            Logger.debug('Preparing to send ownership removal notification to: ' + data.oldOwnerId);
        }

        // Send combined notification
        if (!recipients.isEmpty()) {
            Messaging.CustomNotification notif = new Messaging.CustomNotification();
            notif.setTitle('Underwriting Submission Ownership Changed');
            notif.setBody(
                'Ownership of the underwriter submission for policy \'' +
                    data.policyName +
                    '\' has been changed from ' +
                    data.oldOwnerName +
                    ' to ' +
                    data.newOwnerName +
                    '.'
            );
            notif.setNotificationTypeId(notifType.Id);
            notif.setTargetId(submissionId);

            notif.send(recipients);
            Logger.debug('Ownership change notifications sent to: ' + recipients);
        }
    }
}
