/**
 * @description       : Handler for Underwriting Submission trigger
 * @author            : Arijeet
 * @group             : Underwriting Submission
 * @last modified on  : 07-11-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_UnderwritingSubmissionTriggerHandler {

    /**
     * @description Main trigger handler method
     * @param newList List of Underwriting Submission records
     * @param oldMap Map of old Underwriting Submission records
     * @param isBefore Whether this is a before trigger
     * @param isAfter Whether this is an after trigger
     * @param isUpdate Whether this is an update trigger
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static void handleTrigger(
        List<Underwriting_Submission__c> newList,
        Map<Id, Underwriting_Submission__c> oldMap,
        Boolean isBefore,
        Boolean isAfter,
        Boolean isUpdate) {
        if (isBefore && isUpdate) {
            handleBeforeUpdate(newList, oldMap);
        }

        if (isAfter && isUpdate) {
            handleAfterUpdate(newList, oldMap);
        }
    }

    /**
     * @description Handles the before update trigger
     * @param newList List of Underwriting Submission records
     * @param oldMap Map of old Underwriting Submission records
     */
    private static void handleBeforeUpdate(
        List<Underwriting_Submission__c> newList,
        Map<Id, Underwriting_Submission__c> oldMap) {
        for (Underwriting_Submission__c us : newList) {
            Underwriting_Submission__c oldUs = oldMap.get(us.Id);

            // Update status dates (in before trigger, records are writable)
            if (us.Status__c != oldUs.Status__c) {
                updateStatusDates(us);
            }
        }
    }

    /**
     * @description Handles the after update trigger
     * @param newList List of Underwriting Submission records
     * @param oldMap Map of old Underwriting Submission records
     */
    private static void handleAfterUpdate(
        List<Underwriting_Submission__c> newList,
        Map<Id, Underwriting_Submission__c> oldMap)
    {
        // Statuses that require a note to be created
        Set<String> noteRequiredStatuses = new Set<String>{
            'Needs Info',
            'Quotes Received',
            'Closed - No Quotes'
        };
        for (Underwriting_Submission__c submission : newList) {
            Underwriting_Submission__c oldSubmission = oldMap.get(submission.Id);

            // 1. Create note if status is 'Needs Info' or 'Closed' and Required_Information__c is not blank
            if (
                noteRequiredStatuses.contains(submission.Status__c) &&
                String.isNotBlank(submission.Required_Information__c)
            ) {
                createNote(submission);
            }

            // 2. Send notification for any status change (or add more conditions if needed)
            if (submission.Status__c != oldSubmission.Status__c
                && submission.Submitted_By__c != null
                && submission.Status__c != 'Submitted') {
                sendCustomNotification(submission);
            }
        }
    }

    /**
     * @description Creates two notes for the submission event - one for the submitter and one for the owner
     * @param us Underwriting Submission record
     */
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
            'title' => 'Sent to Submitter - ' + us.Status__c,
            'content' => us.Required_Information__c,
            'priority' => 'High'
        };
        try{
            RI_NotesController.saveNoteRecord(paramsForOwner);
            Logger.debug('Underwriting Submission Note created for submission: ' + us.Id);
        } catch (Exception e) {
            Logger.error('Failed to create note for submission: ' + us.Id + ' - ' + e.getMessage());
        }
        finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Sends a custom notification to the submitter based on the status change
     * @param us Underwriting Submission record
     */
    private static void sendCustomNotification(Underwriting_Submission__c us) {
        String policyName = '';
        if (us.Policy__c != null && Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            VRNA__Policy__c policy = [SELECT Name FROM VRNA__Policy__c WHERE Id = :us.Policy__c LIMIT 1];
            policyName = policy != null ? policy.Name : '';
        }

        String notifTypeName;
        String body;
        if (us.Status__c == 'Closed') {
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
            Logger.debug('Underwriting Submission Notification sent to user: ' + us.Submitted_By__c);
        } catch (Exception e) {
            Logger.error('Failed to send notification: ' + e.getMessage());
        }
        finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Updates the status dates for the submission
     * @param submission Underwriting Submission record
     */
    private static void updateStatusDates(Underwriting_Submission__c submission) {
        switch on submission.Status__c {
            when 'Accepted' {
                submission.Accepted_At__c = System.now();
                Logger.debug('Accepted_At__c to be updated for submission: ' + submission.Id);
            }
            when 'Reviewing' {
                submission.In_Progress_At__c = System.now();
                Logger.debug('In_Progress_At__c to be updated for submission: ' + submission.Id);
            }
            when 'Needs Info' {
                submission.Rejected_Missing_Information_At__c = System.now();
                Logger.debug('Rejected_Missing_Information_At__c to be updated for submission: ' + submission.Id);
            }
            when 'Quoting' {
                submission.Quoting_At__c = System.now();
                Logger.debug('Quoting_At__c to be updated for submission: ' + submission.Id);
            }
            when 'Quotes Received' {
                submission.Quote_Received_At__c = System.now();
                Logger.debug('Quote_Received_At__c to be updated for submission: ' + submission.Id);
            }
            when 'Closed' {
                submission.Closed_At__c = System.now();
                Logger.debug('Closed_At__c to be updated for submission: ' + submission.Id);
            }
            when 'Closed - No Quotes' {
                submission.Rejected_No_Quote_At__c = System.now();
                Logger.debug('Rejected_No_Quote_At__c to be updated for submission: ' + submission.Id);
            }
        }
        Logger.saveLog();
    }
}