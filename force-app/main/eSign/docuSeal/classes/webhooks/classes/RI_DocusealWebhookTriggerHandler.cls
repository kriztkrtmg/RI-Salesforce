/**
 * @description       : Trigger handler for Webhook Events to create/update submissions
 * @author            : Arijeet
 * @last modified on  : 11-25-2025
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

                // Upload completed document to VDocs and update records with VDoc ID
                if (String.isNotBlank(entry.Document_URL__c) && String.isNotBlank(entry.External_ID__c)) {
                    uploadToVDocsAndUpdateRecords(
                        entry.Id,
                        entry.Document_Type__c,
                        entry.Document_URL__c,
                        entry.External_ID__c,
                        submission.Submission_ID__c
                    );
                }

                // Update parent record fields when document is completed
                String parentId = submission.Linked_Policy__c != null
                    ? submission.Linked_Policy__c
                    : submission.Linked_Account__c;
                String parentObjectType = submission.Linked_Policy__c != null ? 'VRNA__Policy__c' : 'Account';
                RI_DocuSealService.updateParentRecordOnDocumentCompletion(
                    entry.Document_Type__c,
                    parentId,
                    parentObjectType
                );

                // Update Document_Item__c status (VDoc ID will be added by @future method)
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
    @SuppressWarnings('PMD.ApexCRUDViolation')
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

    /**
     * @description Uploads completed document to VDocs and updates webhook entry and Document_Item with VDoc ID
     * @param webhookEntryId Webhook entry record ID
     * @param fileName File name
     * @param fileUrl File URL from DocuSeal
     * @param externalId External ID
     * @param submissionId E-Sign submission ID to find Document_Item
     */
    @future(callout=true)
    @SuppressWarnings('PMD.ExcessiveParameterList,PMD.ApexCRUDViolation')
    public static void uploadToVDocsAndUpdateRecords(
        Id webhookEntryId,
        String fileName,
        String fileUrl,
        String externalId,
        String submissionId
    ) {
        try {
            // Determine file extension from URL or default to .pdf
            String fileExtension = '.pdf';
            if (fileUrl.contains('.')) {
                fileExtension = fileUrl.substring(fileUrl.lastIndexOf('.'));
                // Remove query parameters if present
                if (fileExtension.contains('?')) {
                    fileExtension = fileExtension.substring(0, fileExtension.indexOf('?'));
                }
            }

            String fullFileName = fileName + fileExtension;

            // Upload file to VDocs
            HttpResponse uploadResponse = RI_DocumentUploadController.fetchAndUploadFile(
                fullFileName,
                fileExtension,
                getGenCode(fileName),
                fileUrl,
                externalId
            );

            if (uploadResponse != null && uploadResponse.getStatusCode() == 200) {
                Logger.debug('@@File uploaded successfully: ' + fullFileName);
                String responseBody = uploadResponse.getBody();
                Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
                String vDocId = (String) responseMap.get('docId');
                Logger.debug('@@VDoc ID: ' + vDocId);

                if (String.isBlank(vDocId)) {
                    Logger.error('@@No VDoc ID found in response');
                    return;
                }

                 // Update Document_Item with VDoc ID (happens asynchronously after status update)
                 // Query for items that were just completed and don't have a VDoc ID yet
                 List<Document_Item__c> items = [
                     SELECT Id
                     FROM Document_Item__c
                     WHERE
                         ESign_Submission_ID__c = :submissionId
                         AND Status__c = 'E-Sign Completed'
                         AND VDocs_Document_ID__c = null
                     ORDER BY LastModifiedDate DESC
                     LIMIT 1
                 ];

                 if (items.isEmpty()) {
                     Logger.error('@@No Document_Item found for submission: ' + submissionId);
                     return;
                 }
                 items[0].VDocs_Document_ID__c = vDocId;
                 items[0].Uploaded_File_Name__c = fullFileName;
                 update items[0];
                 Logger.debug('@@Updated Document_Item with VDoc ID: ' + items[0].Id);
            } else {
                Logger.error('@@File upload failed with status: ' + uploadResponse.getStatusCode());
            }
        } catch (Exception e) {
            Logger.error('@@Error uploading file to VDocs: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Helper method to get the gen code for VDocs
     * @param fileName File name
     * @return String Gen code
     */
    private static String getGenCode(String fileName) {
        if (fileName.contains('Acord')) {
            return 'Acord';
        } else if (fileName.contains('Quote')) {
            return 'Quote';
        }
        return null;
    }
}
