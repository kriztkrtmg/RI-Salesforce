/**
 * @description Service for sending notifications related to lead assignments.
 * Contains notification logic for when leads are assigned to users.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_LeadAssignmentNotificationService {
    /**
     * @description Sends a custom notification to the user when a lead is assigned to them.
     * Uses without sharing to ensure notification can be sent regardless of record access.
     * @param policyId The Policy ID (lead) that was assigned.
     * @param assignedToUserId The User ID to send the notification to.
     */
    public static void sendNotificationToAssignedUser(Id policyId, Id assignedToUserId) {
        try {
            // Get the custom notification type
            List<CustomNotificationType> notifTypes = [
                SELECT Id
                FROM CustomNotificationType
                WHERE DeveloperName = 'LeadAssignment'
                LIMIT 1
            ];

            if (notifTypes.isEmpty()) {
                Logger.debug('ERROR: CustomNotificationType not found: LeadAssignment');
                return;
            }

            CustomNotificationType notifType = notifTypes[0];

            // Validate assignedToUserId before sending
            if (assignedToUserId == null) {
                Logger.debug('ERROR: AssignedToUserId is null - cannot send notification for Policy: ' + policyId);
                return;
            }

            // Validate policyId before sending
            if (policyId == null) {
                Logger.debug('ERROR: PolicyId is null - cannot send notification to user: ' + assignedToUserId);
                return;
            }

            // Verify the Policy record exists and get the Account ID for navigation
            // We'll use the Policy ID as target, but if user doesn't have access, 
            // they can navigate to Lead Bank from the notification
            List<VRNA__Policy__c> policies = [
                SELECT Id, VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];

            if (policies.isEmpty()) {
                Logger.debug('ERROR: Policy record not found: ' + policyId);
                return;
            }

            // Create and send the notification
            Messaging.CustomNotification notif = new Messaging.CustomNotification();
            notif.setTitle('New Lead Assigned');
            notif.setBody('Please claim this lead to view contact details and start working it.');
            notif.setNotificationTypeId(notifType.Id);
            // Set target to Policy record - if user doesn't have access, they'll need to go to Lead Bank
            notif.setTargetId(policyId);

            // Send to the assigned user
            notif.send(new Set<String>{ assignedToUserId });
            Logger.debug('Lead assignment notification sent to user: ' + assignedToUserId + ' for policy: ' + policyId);
        } catch (Exception e) {
            Logger.debug('ERROR sending lead assignment notification: ' + e.getMessage());
        }
        Logger.saveLog();
    }
}
