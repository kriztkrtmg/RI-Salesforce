/**
 * @description       : Trigger handler for Webhook Events to create/update submissions
 * @author            : Arijeet
 * @last modified on  : 02-06-2025
**/
public without sharing class RI_DocusealWebhookTriggerHandler {

    public static void handleAfterInsert(List<Docuseal_Webhook_Entry__c> newEntries) {
        Set<String> submissionIds = extractSubmissionIds(newEntries);
        if (submissionIds.isEmpty() && !(Trigger.isAfter && Trigger.isInsert)) 
        {
            return;
        }

        Map<String, ESign_Submission__c> submissionMap = getSubmissionMap(submissionIds);
        List<ESign_Submission__c> submissionsToUpdate = processWebhookEntries(newEntries, submissionMap);
        
        updateSubmissions(submissionsToUpdate);
    }

    private static Set<String> extractSubmissionIds(List<Docuseal_Webhook_Entry__c> entries) {
        Set<String> submissionIds = new Set<String>();
        for (Docuseal_Webhook_Entry__c entry : entries) {
            if (String.isNotBlank(entry.Submission_ID__c)) {
                submissionIds.add(entry.Submission_ID__c);
            }
        }
        return submissionIds;
    }

    private static Map<String, ESign_Submission__c> getSubmissionMap(Set<String> submissionIds) {
        Map<String, ESign_Submission__c> submissionMap = new Map<String, ESign_Submission__c>();
        for (ESign_Submission__c submission : [
            SELECT Id, Status__c, Opened_At__c, Completed_At__c, Declined_At__c, 
            Submission_ID__c, Completed_Form_URL__c
            FROM ESign_Submission__c
            WHERE Submission_ID__c IN :submissionIds
        ]) {
            submissionMap.put(submission.Submission_ID__c, submission);
        }
        return submissionMap;
    }

    private static List<ESign_Submission__c> processWebhookEntries(
        List<Docuseal_Webhook_Entry__c> entries, 
        Map<String, ESign_Submission__c> submissionMap
    ) {
        List<ESign_Submission__c> submissionsToUpdate = new List<ESign_Submission__c>();
        
        for (Docuseal_Webhook_Entry__c entry : entries) {
            if (isValidEntry(entry, submissionMap)) {
                ESign_Submission__c updatedSubmission = updateSubmissionBasedOnEvent(
                    submissionMap.get(entry.Submission_ID__c), 
                    entry
                );
                submissionsToUpdate.add(updatedSubmission);
            }
        }
        return submissionsToUpdate;
    }

    private static Boolean isValidEntry(
        Docuseal_Webhook_Entry__c entry, 
        Map<String, ESign_Submission__c> submissionMap
    ) {
        return String.isNotBlank(entry.Submission_ID__c) && 
               submissionMap.containsKey(entry.Submission_ID__c);
    }

    private static ESign_Submission__c updateSubmissionBasedOnEvent(
        ESign_Submission__c submission, 
        Docuseal_Webhook_Entry__c entry
    ) {
        switch on entry.Event_Type__c {
            when 'form.viewed' {
                submission.Opened_At__c = entry.Event_At__c;
                submission.Status__c = entry.Status__c;
            }
            when 'form.started' {
                submission.Status__c = entry.Status__c;
            }
            when 'form.completed' {
                submission.Status__c = entry.Status__c;
                submission.Completed_At__c = entry.Event_At__c;
                submission.Completed_Form_URL__c = entry.Completed_Form_URL__c;
            }
            when 'form.declined' {
                submission.Status__c = entry.Status__c;
                submission.Declined_At__c = entry.Event_At__c;
                submission.Decline_Reason__c = entry.Comments__c;
            }
        }
        return submission;
    }

    private static void updateSubmissions(List<ESign_Submission__c> submissions) {
        if (submissions.isEmpty()) {
            return;
        }
        
        try {
            update submissions;
        } catch (DmlException e) {
            Logger.error('@@Error updating ESign_Submission__c records: ' + e.getMessage());
            Logger.saveLog();
        }
    }
}