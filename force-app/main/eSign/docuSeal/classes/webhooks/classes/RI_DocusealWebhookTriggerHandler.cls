/**
 * @description       : Trigger handler for Webhook Events to create/update submissions
 * @author            : Arijeet
 * @last modified on  : 12-01-2025
 **/
@SuppressWarnings('PMD.CognitiveComplexity,PMD.CyclomaticComplexity,PMD.StdCyclomaticComplexity')
public without sharing class RI_DocusealWebhookTriggerHandler {
    /**
     * @description Handles webhook events after insert.
     * @param newEntries List of new Docuseal Webhook Entries.
     */
    @SuppressWarnings('PMD.NcssMethodCount')
    public static void handleAfterInsert(List<Docuseal_Webhook_Entry__c> newEntries) {
        if (newEntries == null || newEntries.isEmpty()) {
            return;
        }
        Logger.debug('@@handleAfterInsert called with ' + newEntries.size() + ' entries');

        // Separate entries by event type
        List<Docuseal_Webhook_Entry__c> submissionCreatedEntries = new List<Docuseal_Webhook_Entry__c>();
        List<Docuseal_Webhook_Entry__c> submissionCompletedEntries = new List<Docuseal_Webhook_Entry__c>();
        List<Docuseal_Webhook_Entry__c> formEventEntries = new List<Docuseal_Webhook_Entry__c>();

        for (Docuseal_Webhook_Entry__c entry : newEntries) {
            Logger.debug('@@Processing entry with Event_Type: ' + entry.Event_Type__c);
            if (entry.Event_Type__c == 'submission.created') {
                submissionCreatedEntries.add(entry);
            } else if (entry.Event_Type__c == 'submission.completed') {
                submissionCompletedEntries.add(entry);
                Logger.debug('@@Added to submissionCompletedEntries');
            } else {
                formEventEntries.add(entry);
                Logger.debug('@@Added to formEventEntries');
            }
        }

        // Handle submission.created events - create Document_Item records
        //Commented out to avoid creating duplicate Document_Item records from webhook
        // if (!submissionCreatedEntries.isEmpty()) {
        //     Logger.debug('@@Calling handleSubmissionCreated');
        //     handleSubmissionCreated(submissionCreatedEntries);
        // }

        // Handle submission.completed events - upload to VDocs and update Document_Item
        if (!submissionCompletedEntries.isEmpty()) {
            Logger.debug('@@Calling handleSubmissionCompleted');
            handleSubmissionCompleted(submissionCompletedEntries);
        }

        // Handle form.* events - update ESign_Submission records
        if (!formEventEntries.isEmpty()) {
            Logger.debug('@@Processing form events');
            Map<String, String> submissionRecipientMap = extractSubmissionAndRecipientIds(formEventEntries);
            if (!submissionRecipientMap.isEmpty()) {
                Map<String, ESign_Submission__c> submissionMap = getSubmissionMap(submissionRecipientMap);
                List<ESign_Submission__c> submissionsToUpdate = processWebhookEntries(formEventEntries, submissionMap);
                updateSubmissions(submissionsToUpdate);
            }
        }

        Logger.saveLog();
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

                // Update Document_Item__c to "E-Sign In Progress" (one signer completed, not all)
                // Note: NO VDoc upload here - customer already gets email from DocuSeal with their copy
                // Final combined document will be uploaded when ALL signers complete (submission.completed)
                RI_DocumentItemService.updateFromESignWebhook(submission.Submission_ID__c, 'In Progress');
            }
            when 'form.declined' {
                submission.Status__c = entry.Status__c;
                submission.Declined_At__c = entry.Event_At__c;
                submission.Decline_Reason__c = entry.Comments__c;

                // If ANY signer declines, mark entire Document_Item as Declined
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
            if (String.isBlank(fileUrl)) {
                Logger.error('@@File URL is blank');
                return;
            }
            String fileExtension = resolveFileExtension(fileUrl);
            String dateStr = DateTime.now().format('yyyy-MM-dd');
            String fullFileName = 'Esign_Verification_Signed_Application_' + dateStr + fileExtension;

            // Query Document_Item__c to get genCode and update with VDoc ID
            List<Document_Item__c> items = [
                SELECT Id, VDocs_GenCode__c
                FROM Document_Item__c
                WHERE ESign_Submission_ID__c = :submissionId AND VDocs_Document_ID__c = NULL
                ORDER BY LastModifiedDate DESC
                LIMIT 1
            ];

            if (items.isEmpty()) {
                Logger.error('@@No Document_Item found for submission: ' + submissionId);
                return;
            }

            // Get genCode from Document_Item__c record
            String genCode = items[0].VDocs_GenCode__c;

            // Upload file to VDocs
            HttpResponse uploadResponse = RI_DocumentUploadController.fetchAndUploadFile(
                fullFileName,
                fileExtension,
                genCode,
                fileUrl,
                externalId
            );

            if (uploadResponse == null || uploadResponse.getStatusCode() != 200) {
                Logger.error(
                    '@@File upload failed with status: ' +
                    (uploadResponse != null ? String.valueOf(uploadResponse.getStatusCode()) : 'null')
                );
                return;
            }

            Logger.debug('@@File uploaded successfully: ' + fullFileName);
            String responseBody = uploadResponse.getBody();
            Map<String, Object> responseMap;
            try {
                responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            } catch (JSONException e) {
                Logger.error('@@Failed to parse VDocs response: ' + e.getMessage());
                return;
            }
            String vDocId = (String) responseMap.get('docId');
            Logger.debug('@@VDoc ID: ' + vDocId);

            if (String.isBlank(vDocId)) {
                Logger.error('@@No VDoc ID found in response');
                return;
            }

            // Update Document_Item with VDoc ID
            items[0].VDocs_Document_ID__c = vDocId;
            items[0].Uploaded_File_Name__c = fullFileName;
            items[0].Status__c = 'E-Sign Completed';
            update items[0];
            Logger.debug('@@Updated Document_Item with VDoc ID: ' + items[0].Id);
        } catch (Exception e) {
            Logger.error('@@Error uploading file to VDocs: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Resolves the file extension from the file URL
     * @param fileUrl File URL from DocuSeal
     * @return String File extension
     */
    private static String resolveFileExtension(String fileUrl) {
        String extension = '.pdf';
        if (!fileUrl.contains('.')) {
            return extension;
        }
        extension = fileUrl.substring(fileUrl.lastIndexOf('.'));
        if (extension.contains('?')) {
            extension = extension.substring(0, extension.indexOf('?'));
        }
        return extension;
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

    /**
     * @description Checks if any of the given submissions already have a Document_Item__c record.
     * @param entries List of Docuseal Webhook Entries.
     * @return Boolean True if at least one Document_Item__c exists for the submissions, false otherwise.
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Boolean hasExistingDocumentItemsForSubmissions(List<Docuseal_Webhook_Entry__c> entries) {
        Set<String> submissionIds = new Set<String>();
        for (Docuseal_Webhook_Entry__c entry : entries) {
            if (String.isNotBlank(entry.Submission_ID__c)) {
                submissionIds.add(entry.Submission_ID__c);
            }
        }
        Set<String> existingSubmissionIds = new Set<String>();
        for (Document_Item__c existingItem : [
            SELECT Id, ESign_Submission_ID__c
            FROM Document_Item__c
            WHERE ESign_Submission_ID__c IN :submissionIds
        ]) {
            if (String.isNotBlank(existingItem.ESign_Submission_ID__c)) {
                existingSubmissionIds.add(existingItem.ESign_Submission_ID__c);
            }
        }
        Logger.debug('@@Found ' + existingSubmissionIds.size() + ' existing Document_Item records for submission IDs');
        return !existingSubmissionIds.isEmpty();
    }

    /**
     * @description Handles submission.created events - creates Document_Item records
     * @param entries List of webhook entries with submission.created event
     */
    @SuppressWarnings('PMD.CyclomaticComplexity,PMD.ApexCRUDViolation')
    private static void handleSubmissionCreated(List<Docuseal_Webhook_Entry__c> entries) {
        // Short-circuit if any Document_Item already exists for these submissions
        if (hasExistingDocumentItemsForSubmissions(entries)) {
            Logger.debug(
                '@@Skipping submission.created - Document_Item already exists for one or more Submission_ID__c values in this batch'
            );
            return;
        }

        List<Document_Item__c> documentItemsToCreate = new List<Document_Item__c>();
        for (Docuseal_Webhook_Entry__c entry : entries) {
            Logger.debug(
                '@@Processing submission.created - External_ID: ' +
                    entry.External_ID__c +
                    ', Submission_ID: ' +
                    entry.Submission_ID__c
            );

            if (String.isBlank(entry.External_ID__c) || String.isBlank(entry.Submission_ID__c)) {
                Logger.debug('@@Skipping submission.created - missing External_ID or Submission_ID');
                continue;
            }

            // Parse external_id to determine the linked record (Policy or Account)
            Id linkedRecordId;
            try {
                linkedRecordId = Id.valueOf(entry.External_ID__c);
                Logger.debug('@@Parsed linkedRecordId: ' + linkedRecordId);
            } catch (Exception e) {
                Logger.error('@@Invalid External_ID in submission.created: ' + entry.External_ID__c, e);
                continue;
            }

            String objectType = linkedRecordId.getSObjectType().getDescribe().getName();
            Logger.debug('@@Object type: ' + objectType);

            Document_Item__c docItem = new Document_Item__c();
            docItem.ESign_Submission_ID__c = entry.Submission_ID__c;
            docItem.Status__c = 'E-Sign Requested';
            docItem.Document_Type__c = entry.Document_Type__c;
            docItem.Parent_Record_Id__c = linkedRecordId;

            if (objectType == 'VRNA__Policy__c') {
                docItem.Parent_Object_Type__c = 'Policy';
            } else if (objectType == 'Account') {
                docItem.Parent_Object_Type__c = 'Account';
            }

            Logger.debug(
                '@@Created Document_Item with Status: ' + docItem.Status__c + ', Type: ' + docItem.Document_Type__c
            );
            documentItemsToCreate.add(docItem);
        }

        Logger.debug('@@Total Document_Items to create: ' + documentItemsToCreate.size());

        if (!documentItemsToCreate.isEmpty()) {
            try {
                insert documentItemsToCreate;
                Logger.debug(
                    '@@Successfully created ' +
                        documentItemsToCreate.size() +
                        ' Document_Item records from submission.created'
                );
            } catch (Exception e) {
                Logger.error('@@Error creating Document_Item records from submission.created: ' + e.getMessage(), e);
            }
        } else {
            Logger.debug('@@No Document_Items to create');
        }
        Logger.saveLog();
    }

    /**
     * @description Handles submission.completed events - uploads to VDocs and updates Document_Item
     * @param entries List of webhook entries with submission.completed event
     */
    private static void handleSubmissionCompleted(List<Docuseal_Webhook_Entry__c> entries) {
        for (Docuseal_Webhook_Entry__c entry : entries) {
            if (String.isBlank(entry.Document_URL__c) || String.isBlank(entry.Submission_ID__c)) {
                continue;
            }

            // Upload to VDocs asynchronously (will also update VDoc ID on Document_Item)
            uploadToVDocsAndUpdateRecords(
                entry.Id,
                entry.Document_Type__c,
                entry.Document_URL__c,
                entry.External_ID__c,
                entry.Submission_ID__c
            );

            // Update parent record fields when document is completed
            if (String.isNotBlank(entry.External_ID__c)) {
                try {
                    Id linkedRecordId = Id.valueOf(entry.External_ID__c);
                    String objectType = linkedRecordId.getSObjectType().getDescribe().getName();
                    RI_DocuSealService.updateParentRecordOnDocumentCompletion(
                        entry.Document_Type__c,
                        linkedRecordId,
                        objectType
                    );
                } catch (Exception e) {
                    Logger.error('@@Error updating parent record: ' + e.getMessage(), e);
                }
            }
        }
        Logger.saveLog();
    }
}
