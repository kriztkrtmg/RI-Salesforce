/**
 * @description Service class for handling underwriter submission ownership changes and notifications
 * @author Sumee
 * @group Underwriting
 * @last modified on 09-15-2025
 * @last modified by Sumee
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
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
            CustomNotificationType notifType = RI_UWNotificationHelper.getNotificationType();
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
        data.policyName = RI_UWNotificationHelper.getPolicyName(newSubmission.Policy__c);

        // Get user data - prioritize UW_Owner__c for notifications since that's what users see
        data.newOwnerId = newSubmission.UW_Owner__c != null ? newSubmission.UW_Owner__c : newSubmission.OwnerId;
        data.oldOwnerId = oldSubmission.UW_Owner__c != null ? oldSubmission.UW_Owner__c : oldSubmission.OwnerId;
        data.newOwnerName = RI_UWNotificationHelper.getUserName(data.newOwnerId);
        data.oldOwnerName = RI_UWNotificationHelper.getUserName(data.oldOwnerId);

        return data;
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
        Set<String> recipients = RI_UWNotificationHelper.buildRecipientsList(data.newOwnerId, data.oldOwnerId);

        if (!recipients.isEmpty()) {
            String notificationBody = RI_UWNotificationHelper.buildNotificationBody(
                data.policyName,
                data.oldOwnerName,
                data.newOwnerName
            );

            sendNotification(notifType, submissionId, notificationBody, recipients);
        }
    }

    /**
     * @description Sends the notification to recipients
     * @param notifType The notification type
     * @param submissionId The submission ID
     * @param notificationBody The notification body text
     * @param recipients The set of recipient IDs
     */
    private static void sendNotification(
        CustomNotificationType notifType,
        Id submissionId,
        String notificationBody,
        Set<String> recipients
    ) {
        Messaging.CustomNotification notif = new Messaging.CustomNotification();
        notif.setTitle('Underwriting Submission Ownership Changed');
        notif.setBody(notificationBody);
        notif.setNotificationTypeId(notifType.Id);
        notif.setTargetId(submissionId);

        notif.send(recipients);
        Logger.debug('Ownership change notifications sent to: ' + recipients);
    }
}
