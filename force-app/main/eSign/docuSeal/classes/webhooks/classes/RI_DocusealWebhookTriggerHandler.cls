/**
 * @description       : Trigger handler for Webhook Events to create/update submissions
 * @author            : Arijeet
 * @last modified on  : 10-26-2025
 **/
public without sharing class RI_DocusealWebhookTriggerHandler {
    /**
     * @description Handles webhook events after insert.
     * @param newEntries List of new Docuseal Webhook Entries.
     */
    public static void handleAfterInsert(List<Docuseal_Webhook_Entry__c> newEntries) {
        Map<String, String> submissionRecipientMap = extractSubmissionAndRecipientIds(newEntries);
        if (submissionRecipientMap.isEmpty() && !(Trigger.isAfter && Trigger.isInsert)) {
            return;
        }

        Map<String, ESign_Submission__c> submissionMap = getSubmissionMap(submissionRecipientMap);
        List<ESign_Submission__c> submissionsToUpdate = processWebhookEntries(newEntries, submissionMap);

        updateSubmissions(submissionsToUpdate);
    }

    /**
     * @description Extracts submission and recipient IDs from a list of Docuseal Webhook Entries.
     * @param entries List of Docuseal Webhook Entries.
     * @return Map of composite keys (submission ID + recipient email) to recipient emails.
     */
    private static Map<String, String> extractSubmissionAndRecipientIds(List<Docuseal_Webhook_Entry__c> entries) {
        Map<String, String> submissionRecipientMap = new Map<String, String>();
        for (Docuseal_Webhook_Entry__c entry : entries) {
            if (String.isNotBlank(entry.Submission_ID__c) && String.isNotBlank(entry.Recipient_Email__c)) {
                // Create a composite key using submission ID and recipient email
                String compositeKey = entry.Submission_ID__c + '_' + entry.Recipient_Email__c.toLowerCase();
                submissionRecipientMap.put(compositeKey, entry.Recipient_Email__c.toLowerCase());
            }
        }
        return submissionRecipientMap;
    }

    /**
     * @description Gets a map of submissions from a submission recipient map.
     * @param submissionRecipientMap Map of composite keys (submission ID + recipient email) to recipient emails.
     * @return Map of composite keys (submission ID + recipient email) to ESign Submissions.
     */
    private static Map<String, ESign_Submission__c> getSubmissionMap(Map<String, String> submissionRecipientMap) {
        if (!Schema.sObjectType.ESign_Submission__c.isAccessible()) {
            Logger.debug('Insufficient permissions to access ESign_Submission__c records');
            Logger.saveLog();
        }
        Set<String> submissionIds = new Set<String>();
        Set<String> recipientEmails = new Set<String>();

        for (String compositeKey : submissionRecipientMap.keySet()) {
            String submissionId = compositeKey.substringBefore('_');
            String recipientEmail = submissionRecipientMap.get(compositeKey);
            submissionIds.add(submissionId);
            recipientEmails.add(recipientEmail);
        }

        Map<String, ESign_Submission__c> submissionMap = new Map<String, ESign_Submission__c>();
        for (ESign_Submission__c submission : [
            SELECT
                Id,
                Status__c,
                Opened_At__c,
                Completed_At__c,
                Declined_At__c,
                Submission_ID__c,
                Completed_Form_URL__c,
                Recipient_Email__c,
                Linked_Policy__c,
                Linked_Account__c
            FROM ESign_Submission__c
            WHERE Submission_ID__c IN :submissionIds
        ]) {
            // Create composite key for mapping using lowercase email for case-insensitive comparison
            String compositeKey = submission.Submission_ID__c + '_' + submission.Recipient_Email__c.toLowerCase();
            if (submissionRecipientMap.containsKey(compositeKey)) {
                submissionMap.put(compositeKey, submission);
            }
        }
        return submissionMap;
    }

    /**
     * @description Processes webhook entries and returns a list of submissions to update.
     * @param entries List of Docuseal Webhook Entries.
     * @param submissionMap Map of composite keys (submission ID + recipient email) to ESign Submissions.
     * @return List of ESign Submissions to update.
     */
    private static List<ESign_Submission__c> processWebhookEntries(
        List<Docuseal_Webhook_Entry__c> entries,
        Map<String, ESign_Submission__c> submissionMap
    ) {
        List<ESign_Submission__c> submissionsToUpdate = new List<ESign_Submission__c>();

        for (Docuseal_Webhook_Entry__c entry : entries) {
            String compositeKey =
                entry.Submission_ID__c +
                '_' +
                (String.isNotBlank(entry.Recipient_Email__c) ? entry.Recipient_Email__c.toLowerCase() : '');

            if (isValidEntry(entry, submissionMap, compositeKey)) {
                ESign_Submission__c updatedSubmission = updateSubmissionBasedOnEvent(
                    submissionMap.get(compositeKey),
                    entry
                );
                submissionsToUpdate.add(updatedSubmission);
            }
        }
        return submissionsToUpdate;
    }

    /**
     * @description Checks if a webhook entry is valid for processing.
     * @param entry Docuseal Webhook Entry.
     * @param submissionMap Map of composite keys (submission ID + recipient email) to ESign Submissions.
     * @param compositeKey Composite key (submission ID + recipient email).
     * @return True if the entry is valid, false otherwise.
     */
    private static Boolean isValidEntry(
        Docuseal_Webhook_Entry__c entry,
        Map<String, ESign_Submission__c> submissionMap,
        String compositeKey
    ) {
        return String.isNotBlank(entry.Submission_ID__c) &&
            String.isNotBlank(entry.Recipient_Email__c) &&
            submissionMap.containsKey(compositeKey);
    }

    /**
     * @description Updates a submission based on a webhook event.
     * @param submission ESign Submission.
     * @param entry Docuseal Webhook Entry.
     * @return Updated ESign Submission.
     */
    private static ESign_Submission__c updateSubmissionBasedOnEvent(
        ESign_Submission__c submission,
        Docuseal_Webhook_Entry__c entry
    ) {
        switch on entry.Event_Type__c {
            when 'form.viewed' {
                submission.Opened_At__c = entry.Event_At__c;
                submission.Status__c = entry.Status__c;

                // Update Document_Item__c tracking
                RI_DocumentItemService.updateFromESignWebhook(submission.Submission_ID__c, 'Opened');
            }
            when 'form.started' {
                submission.Status__c = entry.Status__c;

                // Update Document_Item__c tracking
                RI_DocumentItemService.updateFromESignWebhook(submission.Submission_ID__c, 'Started');
            }
            when 'form.completed' {
                submission.Completed_Document_URL__c = entry.Combined_Document_URL__c;
                submission.Status__c = entry.Status__c;
                submission.Completed_At__c = entry.Event_At__c;
                submission.Completed_Form_URL__c = entry.Completed_Form_URL__c;

                // Update parent record fields when document is completed
                String parentId = submission.Linked_Policy__c != null ? submission.Linked_Policy__c : submission.Linked_Account__c;
                String parentObjectType = submission.Linked_Policy__c != null ? 'VRNA__Policy__c' : 'Account';
                RI_DocuSealService.updateParentRecordOnDocumentCompletion(entry.Document_Type__c, parentId, parentObjectType);

                // Update Document_Item__c tracking
                RI_DocumentItemService.updateFromESignWebhook(submission.Submission_ID__c, 'Completed');
            }
            when 'form.declined' {
                submission.Status__c = entry.Status__c;
                submission.Declined_At__c = entry.Event_At__c;
                submission.Decline_Reason__c = entry.Comments__c;

                // Update Document_Item__c tracking
                RI_DocumentItemService.updateFromESignWebhook(submission.Submission_ID__c, 'Declined');
            }
            when 'submission.archived' {
                submission.Status__c = entry.Status__c;
                submission.Completed_At__c = entry.Event_At__c;

                // Update Document_Item__c tracking
                RI_DocumentItemService.updateFromESignWebhook(submission.Submission_ID__c, 'Cancelled');
            }
        }
        return submission;
    }

    /**
     * @description Updates a list of submissions.
     * @param submissions List of ESign Submissions to update.
     */
    private static void updateSubmissions(List<ESign_Submission__c> submissions) {
        if (submissions.isEmpty()) {
            return;
        }
        if (!Schema.sObjectType.ESign_Submission__c.isUpdateable()) {
            Logger.debug('Insufficient permissions to update ESign_Submission__c records');
            Logger.saveLog();
        }
        try {
            update submissions;
        } catch (DmlException e) {
            Logger.error('@@Error updating ESign_Submission__c records: ' + e.getMessage());
            Logger.saveLog();
        }
    }
}
