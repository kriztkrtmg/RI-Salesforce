/**
 * @description       : Trigger handler for Webhook Events to create/update submissions
 * @author            : Arijeet
 * @last modified on  : 01-20-2025
**/
public without sharing class RI_DocusealWebhookTriggerHandler {
    public static void handleAfterInsert(List<Docuseal_Webhook_Entry__c> newEntries) {
        // Collect all Submission IDs from the new entries
        Set<String> submissionIds = new Set<String>();
        for (Docuseal_Webhook_Entry__c entry : newEntries) {
            if (String.isNotBlank(entry.Submission_ID__c)) {
                submissionIds.add(entry.Submission_ID__c);
            }
        }

        if (submissionIds.isEmpty()) {
            return; // No submissions to process
        }

        // Query the corresponding ESign_Submission__c records
        List<ESign_Submission__c> submissionsToUpdate = [
            SELECT Id, Status__c, Opened_At__c, Completed_At__c, Declined_At__c, Submission_ID__c
            FROM ESign_Submission__c
            WHERE Submission_ID__c IN :submissionIds
        ];

        // Create a map for easy access
        Map<String, ESign_Submission__c> submissionMap = new Map<String, ESign_Submission__c>();
        for (ESign_Submission__c submission : submissionsToUpdate) {
            submissionMap.put(submission.Submission_ID__c, submission);
        }

        // Update the submissions based on the webhook entries
        List<ESign_Submission__c> submissionsToSave = new List<ESign_Submission__c>();
        for (Docuseal_Webhook_Entry__c entry : newEntries) {
            if (String.isNotBlank(entry.Submission_ID__c) && submissionMap.containsKey(entry.Submission_ID__c)) {
                ESign_Submission__c submission = submissionMap.get(entry.Submission_ID__c);

                // Update fields based on event type
                if (entry.Event_Type__c == 'form.viewed') {
                    submission.Opened_At__c = entry.Event_At__c;
                    submission.Status__c = entry.Status__c;
                } else if (
                    entry.Event_Type__c == 'form.started' ||
                    entry.Event_Type__c == 'form.declined' || 
                    entry.Event_Type__c == 'form.completed')
                {
                    submission.Status__c = entry.Status__c;
                    if (entry.Event_Type__c == 'form.completed') {
                        submission.Completed_At__c = entry.Event_At__c;
                        // Handle document attachment if needed
                    } else if (entry.Event_Type__c == 'form.declined') {
                        submission.Declined_At__c = entry.Event_At__c;
                        submission.Decline_Reason__c = 'The submission was declined. \nReason: ' 
                                                + entry.Comments__c;                        
                    }
                }                
                submissionsToSave.add(submission);
            }
        }

        if (!submissionsToSave.isEmpty()) {
            try {
                update submissionsToSave;
            } catch (DmlException e) {
                // Log the error for debugging
                Logger.error('@@Error updating ESign_Submission__c records: ' + e.getMessage());
                Logger.saveLog();
                // Optionally, you can add error handling mechanisms like retry logic
            }
        }
    }
}