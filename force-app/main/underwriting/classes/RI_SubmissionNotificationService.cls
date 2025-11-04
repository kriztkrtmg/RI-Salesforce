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

            // Validate and create notification - throws exception if validation fails (all caught by catch block)
            if (ownerId == null || notifTypes.isEmpty()) {
                throw new IllegalArgumentException(
                    ownerId == null
                        ? 'OwnerId is null for Submission: ' + submissionId
                        : 'CustomNotificationType not found: UnderwritingSubmissionUpdate'
                );
            }
            Messaging.CustomNotification notif = new Messaging.CustomNotification();
            notif.setTitle('Required Information Submitted');
            notif.setBody(
                requestName +
                '\n\nThe agent has submitted the requested information. Please review and proceed with the next steps.'
            );
            notif.setNotificationTypeId(notifTypes[0].Id);
            notif.setTargetId(submissionId);
            notif.send(new Set<String>{ ownerId });
        } catch (Exception e) {
            Logger.debug('ERROR sending notification: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }
}
