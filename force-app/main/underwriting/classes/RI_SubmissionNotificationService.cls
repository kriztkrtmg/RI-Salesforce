/**
 * @description Service for sending notifications related to submissions.
 * Contains notification logic extracted from RI_SubmitToUnderwriterHelper.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_SubmissionNotificationService {
    /**
     * @description Sends a custom notification to the owner of the underwriting submission
     * when required information has been submitted.
     * @param requestName The name of the underwriting submission request.
     * @param ownerId The Id of the owner to send the notification to.
     * @param submissionId The Id of the underwriting submission record.
     */
    public static void sendNotificationToOwner(String requestName, Id ownerId, Id submissionId) {
        try {
            // Get the custom notification type
            List<CustomNotificationType> notifTypes = [
                SELECT Id
                FROM CustomNotificationType
                WHERE DeveloperName = 'UnderwritingSubmissionUpdate'
                LIMIT 1
            ];

            if (notifTypes.isEmpty()) {
                Logger.error('ERROR: CustomNotificationType not found: UnderwritingSubmissionUpdate');
                Logger.saveLog();
                return;
            }

            CustomNotificationType notifType = notifTypes[0];

            // Validate ownerId before sending
            if (ownerId == null) {
                Logger.error('ERROR: OwnerId is null - cannot send notification for Submission: ' + submissionId);
                Logger.saveLog();
                return;
            }

            // Create and send the notification
            Messaging.CustomNotification notif = new Messaging.CustomNotification();
            notif.setTitle('Required Information Submitted');
            notif.setBody(
                requestName +
                '\n\nThe agent has submitted the requested information. Please review and proceed with the next steps.'
            );
            notif.setNotificationTypeId(notifType.Id);
            notif.setTargetId(submissionId); // Set the target record to open when notification is clicked

            // Send to the owner
            notif.send(new Set<String>{ ownerId });
        } catch (Exception e) {
            Logger.error('ERROR sending notification: ' + e.getMessage());
            Logger.saveLog();
        }
        Logger.saveLog();
    }
}
