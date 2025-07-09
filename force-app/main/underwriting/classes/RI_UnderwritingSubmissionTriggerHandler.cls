/**
 * @description       : Handler for Underwriting Submission trigger
 * @author            : Arijeet
 * @group             : Underwriting Submission
 * @last modified on  : 07-09-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_UnderwritingSubmissionTriggerHandler {

    /**
     * @description After update trigger for Underwriting Submission
     * @param newList List of Underwriting Submission records
     * @param oldMap Map of old Underwriting Submission records
     */
    public static void afterUpdate(List<Underwriting_Submission__c> newList, Map<Id, Underwriting_Submission__c> oldMap) {
        for (Underwriting_Submission__c us : newList) {
            Underwriting_Submission__c oldUs = oldMap.get(us.Id);

            // 1. Create note if status is 'Needs Info' or 'Bound / Closed' and Required_Information__c is not blank
            if (
                (us.Status__c == 'Needs Info' || us.Status__c == 'Bound / Closed') &&
                String.isNotBlank(us.Required_Information__c) &&
                us.Status__c != oldUs.Status__c
            ) {
                createNote(us);
            }

            // 2. Send notification for any status change (or add more conditions if needed)
            if (us.Status__c != oldUs.Status__c && us.Submitted_By__c != null && us.Status__c != 'Submitted') {
                sendCustomNotification(us);
            }
        }
    }

    private static void createNote(Underwriting_Submission__c us) {
        Map<String, Object> paramsForSubmitter = new Map<String, Object>{
            'parentId' => us.Policy__c,
            'title' => 'Underwriting Submission Update - ' + us.Status__c,
            'content' => us.Required_Information__c,
            'priority' => 'High'
        };
        RI_NotesController.saveNoteRecord(paramsForSubmitter);
        Logger.debug('Underwriting Submission Note created for policy: ' + us.Policy__c);
        Logger.saveLog();

        Map<String, Object> paramsForOwner = new Map<String, Object>{
            'parentId' => us.Id,
            'title' => 'Submission Update - ' + us.Status__c,
            'content' => us.Required_Information__c,
            'priority' => 'High'
        };
        RI_NotesController.saveNoteRecord(paramsForOwner);
        Logger.debug('Underwriting Submission Note created for submission: ' + us.Id);
        Logger.saveLog();
    }

    private static void sendCustomNotification(Underwriting_Submission__c us) {
        String policyName = '';
        if (us.Policy__c != null && Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            VRNA__Policy__c policy = [SELECT Name FROM VRNA__Policy__c WHERE Id = :us.Policy__c LIMIT 1];
            policyName = policy != null ? policy.Name : '';
        }

        String notifTypeName;
        String body;
        if (us.Status__c == 'Bound / Closed') {
            notifTypeName = 'UnderWritingSubmissionClosed';
            body = 'Your submission for policy - \'' + policyName + '\' has been closed with a note.';
        } else if (us.Status__c == 'Needs Info') {
            notifTypeName = 'UnderwritingSubmissionUpdate';
            body = 'A note has been added to your submission for policy - \'' + policyName + '\' requesting additional information.';
        } else {
            notifTypeName = 'UnderwritingSubmissionUpdate';
            body = 'The status of your submission for policy - \'' + policyName + '\' has changed to \'' + us.Status__c + '\'.';
        }

        if (!Schema.sObjectType.CustomNotificationType.isAccessible()) {
            Logger.error('CustomNotificationType is not accessible');
            Logger.saveLog();
            return;
        }
        List<CustomNotificationType> notifTypes = [
            SELECT Id FROM CustomNotificationType WHERE DeveloperName = :notifTypeName LIMIT 1
        ];
        if (notifTypes.isEmpty()) {
            Logger.error('CustomNotificationType not found: ' + notifTypeName);
            Logger.saveLog();
            return;
        }
        CustomNotificationType notifType = notifTypes[0];

        Messaging.CustomNotification notif = new Messaging.CustomNotification();
        notif.setTitle('Underwriting Submission Update');
        notif.setBody(body);
        notif.setNotificationTypeId(notifType.Id);
        notif.setTargetId(us.Policy__c);
        try {
            notif.send(new Set<String>{us.Submitted_By__c});
        } catch (Exception e) {
            Logger.error('Failed to send notification: ' + e.getMessage());
            Logger.saveLog();
        }
        Logger.debug('Underwriting Submission Notification sent to user: ' + us.Submitted_By__c);
        Logger.saveLog();
    }
}