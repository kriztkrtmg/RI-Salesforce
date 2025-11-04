/**
 * @description       : Handler for Underwriting Submission trigger - delegates to service classes
 * @author            : Arijeet
 * @group             : Underwriting Submission
 * @last modified on  : 09-09-2025
 * @last modified by  : Sumee
 **/
public with sharing class RI_UnderwritingSubmissionTriggerHandler {
    /**
     * @description Main trigger handler method - entry point for all trigger events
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
        Boolean isUpdate
    ) {
        // Only process update events for now
        if (isUpdate) {
            if (isBefore) {
                handleBeforeUpdate(newList, oldMap);
            }

            if (isAfter) {
                handleAfterUpdate(newList, oldMap);
            }
        }
    }

    /**
     * @description Handles the before update trigger
     * @param newList List of Underwriting Submission records
     * @param oldMap Map of old Underwriting Submission records
     */
    private static void handleBeforeUpdate(
        List<Underwriting_Submission__c> newList,
        Map<Id, Underwriting_Submission__c> oldMap
    ) {
        for (Underwriting_Submission__c us : newList) {
            Underwriting_Submission__c oldUs = oldMap.get(us.Id);

            // Check ownership change restrictions
            if (us.OwnerId != oldUs.OwnerId) {
                RI_UnderwritingOwnershipService.validateOwnershipChange(us, oldUs);
                // Sync UW_Owner__c with OwnerId when OwnerId changes
                RI_UWOwnerController.syncWithOwnerId(us.Id, us.OwnerId);
            }

            // Update status dates (in before trigger, records are writable)
            if (us.Status__c != oldUs.Status__c) {
                RI_UnderwritingSubmissionService.updateStatusDates(us);

                // Clear Required_Information__c when status changes FROM "Needs Info" to another status
                // This allows UW to enter fresh questions for subsequent rounds
                if (oldUs.Status__c == 'Needs Info' && us.Status__c != 'Needs Info') {
                    us.Required_Information__c = null;
                }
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
        Map<Id, Underwriting_Submission__c> oldMap
    ) {
        for (Underwriting_Submission__c submission : newList) {
            Underwriting_Submission__c oldSubmission = oldMap.get(submission.Id);

            // Process status changes
            if (submission.Status__c != oldSubmission.Status__c) {
                processStatusChange(submission, oldSubmission);
            }

            // Process ownership changes
            if (submission.OwnerId != oldSubmission.OwnerId) {
                RI_UnderwritingOwnershipService.sendOwnershipChangeNotifications(submission, oldSubmission);
            }
        }
    }

    /**
     * @description Processes status changes including notes and notifications
     * @param submission The submission record
     * @param oldSubmission The old submission record
     */
    private static void processStatusChange(
        Underwriting_Submission__c submission,
        Underwriting_Submission__c oldSubmission
    ) {
        // Create note if status is 'Needs Info' and Required_Information__c is not blank
        if (shouldCreateNote(submission)) {
            RI_UnderwritingSubmissionService.createNoteForStatusChange(submission);
        }

        // Create task when status changes to "Needs Info"
        if (submission.Status__c == 'Needs Info' && oldSubmission.Status__c != 'Needs Info') {
            RI_UnderwritingSubmissionService.createNeedsInfoTask(submission);
        }

        // Send notification for status changes
        if (shouldSendStatusNotification(submission)) {
            RI_UnderwritingSubmissionService.sendStatusChangeNotification(submission);
        }
    }

    /**
     * @description Determines if a note should be created for the submission
     * @param submission The submission record
     * @return True if note should be created
     */
    private static Boolean shouldCreateNote(Underwriting_Submission__c submission) {
        return submission.Status__c == 'Needs Info' && String.isNotBlank(submission.Required_Information__c);
    }

    /**
     * @description Determines if a status change notification should be sent
     * @param submission The submission record
     * @return True if notification should be sent
     */
    private static Boolean shouldSendStatusNotification(Underwriting_Submission__c submission) {
        return submission.Submitted_By__c != null && submission.Status__c != 'Unclaimed';
    }
}
