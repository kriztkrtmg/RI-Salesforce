/**
 * @description       : Handler to accept the webhook calls from docusel
 * @author            : Arijeet
 * @last modified on  : 11-27-2025
 **/

@RestResource(urlMapping='/api/webhooks/docuseal')
@SuppressWarnings('PMD.CognitiveComplexity,PMD.FieldNamingConventions, PMD.VariableNamingConventions')
global without sharing class RI_DocusealWebhookHandler {
    private static final String SLUG_HOST = 'https://docuseal.com/s/';
    private static final String AUTH_KEY = 'Auth-Key';
    private static final String PDF_EXT = '.pdf';
    private static final String DEFAULT_SIGN_FIELD = 'Signature Field 1';
    private static final String DEFAULT_DOC_TYPE = 'OTH';
    private static final String DEFAULT_ROLE = 'Recipient';

    // Map to store document types and their corresponding abbreviations
    // This needs to be updated when a new doc type is added to VDocs
    // that needs to be enabled for eSign
    private static final Map<String, String> DOCUMENT_TYPES = new Map<String, String>{
        'Driver Exclusion Documentation' => 'AUTODREXL',
        'Signed Application' => 'SIGNAPP',
        'UM/UIM Form' => 'SIGNUMUIM',
        'Signed FDD' => 'SIGNFDD',
        'Signed NDA' => 'SIGNNDA',
        'Signed Terrorism Form' => 'SIGNTRIA',
        'Wind Mitigation Form' => 'HOMEWM',
        'Subscriber Agreement' => 'SUBSAGR',
        'EFT Authorization Form' => 'EFTAF',
        'Inspection Recommendations' => 'INSPECT',
        'Sales Deed' => 'SALEDEED',
        'Multi Policy Discount Proof' => 'MPDP',
        'No Loss Letter' => 'NLL',
        'Low Mileage Discount Proof' => 'LMDP',
        'Gated Community Discount Proof' => 'GCDP',
        'Sprinkler System Discount Proof' => 'SSDP',
        'Other Structure Coverage B Exclusion' => 'OSCBEX',
        'Law and Ordinance Coverage Form' => 'LOCF',
        'Intake Form' => 'INTAKE',
        'Property Appraisers Office File' => 'PAOFFILE',
        'Permits' => 'PERMITS',
        'Cancellation' => 'CANCELL',
        'AOR' => 'AOR',
        'Personal Property Insurance Coverage Acknowledgement' => 'WAIVER',
        'CL Insurance Application Review & Acknowledgement' => 'WAIVER',
        'Auto Policy Coverage Acknowledgement' => 'WAIVER'
    };

    // Inner class to match the webhook payload structure
    /**
     * @description Webhook payload class
     */
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.TooManyFields')
    global class WebhookPayload {
        global String event_type;
        global String timestamp;
        global WebhookData data;
    }

    /**
     * @description Webhook data class
     */
    @SuppressWarnings('PMD.TooManyFields')
    global class WebhookData {
        global String id;
        global String source;
        global String email;
        global String status;
        /** @description Sent_at */
        global DateTime sent_at;
        /** @description Opened_at */
        global DateTime opened_at;
        /** @description Completed_at */
        global DateTime completed_at;
        /** @description Declined_at */
        global DateTime declined_at;
        /** @description Archived_at */
        global DateTime archived_at;
        /** @description Name */
        global String name;
        /** @description Phone */
        global String phone;
        /** @description Role */
        global String role;
        /** @description Submitters */
        global List<SubmissionDetails> submitters;
        /** @description Template */
        global TemplateDetails template;
        /** @description Documents */
        global List<DocumentDetails> documents;
        /** @description Values */
        global List<FieldValue> values;
        /** @description Submission_url */
        global String submission_url;
        /** @description Submission_id */
        global String submission_id;
        /** @description Decline_reason */
        global String decline_reason;
        /** @description Submission */
        global Submission submission;
        /** @description External_id */
        global String external_id;
        /** @description Combined_document_url */
        global String combined_document_url;
        /** @description Audit_log_url */
        global String audit_log_url;
    }

    /**
     * @description Submission details class
     */
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class SubmissionDetails {
        global String id;
        global String external_id;
        global String submission_id;
        global String name;
        /** @description Email */
        global String email;
        /** @description Phone */
        global String phone;
        /** @description Role */
        global String role;
        /** @description Status */
        global String status;
        /** @description Created_at */
        global DateTime created_at;
        /** @description Opened_at */
        global DateTime opened_at;
        /** @description Sent_at */
        global DateTime sent_at;
        /** @description Slug */
        global String slug;
        /** @description Metadata */
        global Map<String, Object> metadata;
    }

    /**
     * @description Template details class
     */
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class TemplateDetails {
        global String id;
        global String name;
        global String folder_name;
        global String external_id;
    }

    /**
     * @description Document details class
     */
    global class DocumentDetails {
        global String name;
        global String url;
    }

    /**
     * @description Field value class
     */
    global class FieldValue {
        global String field;
        global String value;
    }

    /**
     * @description Submission class
     */
    global class Submission {
        global String status;
        global String url;
        global String combined_document_url;
    }

    /**
     * @description Handles the webhook
     */
    @HttpPost
    global static void handleWebhook() {
        WebhookProcessor processor = new WebhookProcessor();
        processor.process();
    }

    /**
     * @description Processor to handle the webhook events
     */
    @SuppressWarnings('PMD.CyclomaticComplexity')
    private class WebhookProcessor {
        private RestRequest req;
        private RestResponse res;
        private WebhookPayload payload;
        private Docuseal_Webhook_Entry__c webhookEntry;

        /**
         * @description Constructor to initialize the request and response
         */
        public WebhookProcessor() {
            this.req = RestContext.request;
            this.res = RestContext.response;
            this.webhookEntry = new Docuseal_Webhook_Entry__c();
        }

        /**
         * @description Processes the webhook events
         */
        public void process() {
            try {
                if (!authenticateRequest()) {
                    return;
                }
                deserializePayload();
                if (payload == null) {
                    return;
                }
                processWebhookEvent();
                sendSuccessResponse();
            } catch (Exception e) {
                handleError(e);
            } finally {
                Logger.saveLog();
            }
        }

        private Boolean authenticateRequest() {
            String secret = req.headers.get(AUTH_KEY);
            if (secret == '' || !validateAuth(secret)) {
                if (!Test.isRunningTest()) {
                    res.statusCode = 401;
                    res.responseBody = Blob.valueOf('Unauthorized');
                    return false;
                }
            }
            return true;
        }

        private void deserializePayload() {
            String payloadBody = req.requestBody.toString();
            Logger.debug('@@Webhook Payload: ' + payloadBody);

            if (payloadBody.contains('submission.created')) {
                payloadBody = payloadBody.replaceFirst('"submitters":\\[(?:\\{"id":[0-9]+\\},?)+\\],', '');
            }
            payload = (WebhookPayload) JSON.deserialize(payloadBody, WebhookPayload.class);
        }

        private void setupWebhookEntryNonSubmissionEvents() {
            webhookEntry.Event_Type__c = payload.event_type;
            webhookEntry.Status__c = payload.data.status;
            webhookEntry.Payload__c = req.requestBody.toString();
            webhookEntry.Submission_ID__c = payload.data.submission_id;
            webhookEntry.Recipient_Email__c = payload.data.email;
            if (
                payload.data.template.name != 'FDD' &&
                payload.data.template.name != 'NDA' &&
                payload.data.template.external_id != null
            ) {
                webhookEntry.External_ID__c = payload.data.template.external_id.split(
                    RI_DocuSealHelper.TEMPLATE_NAME_DELIMITER
                )[0];
            } else {
                webhookEntry.External_ID__c = payload.data.external_id;
            }
        }

        private void processWebhookEvent() {
            switch on payload.event_type {
                when 'submission.created' {
                    handleSubmissionCreated();
                }
                when 'submission.completed' {
                    handleSubmissionCompleted();
                }
                when 'submission.archived' {
                    handleSubmissionArchived();
                }
                when 'form.viewed' {
                    setupWebhookEntryNonSubmissionEvents();
                    handleFormViewed();
                }
                when 'form.declined' {
                    setupWebhookEntryNonSubmissionEvents();
                    handleFormDeclined();
                }
                when 'form.completed' {
                    setupWebhookEntryNonSubmissionEvents();
                    handleFormCompleted();
                }
            }
        }

        @SuppressWarnings('PMD.CognitiveComplexity')
        private void handleSubmissionCreated() {
            try {
                // Check if we have required data
                if (payload.data.submitters == null || payload.data.submitters.isEmpty()) {
                    Logger.debug('@@No submitters found in submission.created');
                    Logger.saveLog();
                    return;
                }

                // Extract external_id and document_type based on source
                String externalId = null;
                String documentType = null;

                if (isApiSubmission()) {
                    // API submission: use submitter's external_id and template name directly
                    externalId = payload.data.submitters[0].external_id;
                    documentType = payload.data.template.name;
                } else {
                    // Embed submission: parse template external_id (format: recordId~signerName~documentType)
                    if (payload.data.template != null && String.isNotBlank(payload.data.template.external_id)) {
                        List<String> parts = payload.data.template.external_id.split('~');
                        if (parts.size() >= 3) {
                            externalId = parts[0]; // recordId
                            documentType = parts[2]; // documentType (e.g., "AOR", "Signed Application")
                        } else {
                            Logger.error('@@Invalid template external_id format: ' + payload.data.template.external_id);
                        }
                    }
                }

                if (String.isBlank(externalId) || String.isBlank(documentType)) {
                    Logger.debug('@@Missing external_id or document_type in submission.created');
                    Logger.saveLog();
                    return;
                }

                //Webhook event setup for submission.created
                webhookEntry.Event_Type__c = payload.event_type;
                webhookEntry.Status__c = payload.data.status;
                webhookEntry.Payload__c = req.requestBody.toString();
                webhookEntry.Submission_ID__c = payload.data.id;
                webhookEntry.External_ID__c = externalId;
                webhookEntry.Document_Type__c = documentType;
                webhookEntry.Event_At__c = DateTime.now();

                // Insert webhook entry for trigger to create Document_Item__c
                insertWebhookEntry(webhookEntry);

                // Create ESign_Submission__c records for each submitter
                for (SubmissionDetails recipient : payload.data.submitters) {
                    //Overriding the value as this is the correct value to be used later
                    recipient.id = webhookEntry.Submission_ID__c;
                    recipient.external_id = externalId;
                    processRecipient(recipient, documentType);
                }
            } catch (Exception e) {
                Logger.error('@@Error processing submission.created: ' + e.getMessage());
                Logger.saveLog();
            }
        }

        private Boolean isApiSubmission() {
            if (payload.data != null && String.isNotBlank(payload.data.source)) {
                return payload.data.source == 'api';
            }
            return Test.isRunningTest();
        }

        private void processRecipient(SubmissionDetails recipient, String documentType) {
            Boolean isAccount = recipient.external_id.startsWith('001');
            insertESignSubmissions(recipient, payload.data.template.name, documentType, isAccount);
        }

        private void handleFormViewed() {
            if (payload.data != null && payload.data.opened_at != null) {
                webhookEntry.Event_At__c = DateTime.valueOf(payload.data.opened_at);
            } else {
                webhookEntry.Event_At__c = DateTime.now();
            }
            insertWebhookEntry(webhookEntry);
        }

        private void handleFormDeclined() {
            if (payload.data != null && payload.data.declined_at != null) {
                webhookEntry.Event_At__c = DateTime.valueOf(payload.data.declined_at);
            } else {
                webhookEntry.Event_At__c = DateTime.now();
            }
            webhookEntry.Comments__c = payload.data.decline_reason;
            insertWebhookEntry(webhookEntry);
        }

        private void handleFormCompleted() {
            for (DocumentDetails document : payload.data.documents) {
                Logger.debug('document: ' + JSON.serialize(document));
                Logger.saveLog();
                processCompletedDocument(document);
            }
            checkSignatureField();
        }

        private void handleSubmissionCompleted() {
            webhookEntry.Event_Type__c = payload.event_type;
            webhookEntry.Status__c = payload.data.status;
            webhookEntry.Payload__c = req.requestBody.toString();
            webhookEntry.Submission_ID__c = payload.data.id;
            if (payload.data != null && payload.data.completed_at != null) {
                webhookEntry.Event_At__c = DateTime.valueOf(payload.data.completed_at);
            } else {
                webhookEntry.Event_At__c = DateTime.now();
            }
            webhookEntry.Combined_Document_URL__c = payload.data.combined_document_url;
            webhookEntry.Completed_Form_URL__c = payload.data.combined_document_url;

            // Extract external_id from first submitter (API) or template (embed)
            if (
                payload.data.submitters != null &&
                !payload.data.submitters.isEmpty() &&
                String.isNotBlank(payload.data.submitters[0].external_id)
            ) {
                webhookEntry.External_ID__c = payload.data.submitters[0].external_id;
            } else if (payload.data.template != null && String.isNotBlank(payload.data.template.external_id)) {
                // For embed submissions, parse external_id from template
                webhookEntry.External_ID__c = payload.data.template.external_id.split('~')[0];
            }

            // Extract document details
            if (payload.data.documents != null && !payload.data.documents.isEmpty()) {
                DocumentDetails document = payload.data.documents[0];
                webhookEntry.Document_URL__c = document.url;
            }

            insertWebhookEntry(webhookEntry);

            // Send notification
            if (String.isNotBlank(webhookEntry.External_ID__c) && String.isNotBlank(webhookEntry.Document_Type__c)) {
                sendCompletedFormNotification(webhookEntry.External_ID__c, webhookEntry.Document_Type__c);
            }
        }

        private void handleSubmissionArchived() {
            webhookEntry.Event_Type__c = payload.event_type;
            webhookEntry.Status__c = 'Cancelled';
            webhookEntry.Submission_ID__c = payload.data.id;
            webhookEntry.Payload__c = req.requestBody.toString();
            if (payload.data != null && payload.data.archived_at != null) {
                webhookEntry.Event_At__c = DateTime.valueOf(payload.data.archived_at);
            } else {
                webhookEntry.Event_At__c = DateTime.now();
            }

            List<Map<String, String>> linkedRecordIdList = RI_DocuSealHelper.getLinkedRecordId(
                webhookEntry.Submission_ID__c
            );
            Logger.debug('@@handleSubmissionArchived linkedRecordIdList: ' + JSON.serialize(linkedRecordIdList));

            // Create a webhook entry for each linked record
            for (Map<String, String> linkedRecordIdMap : linkedRecordIdList) {
                Docuseal_Webhook_Entry__c entry = webhookEntry.clone();
                entry.External_ID__c = linkedRecordIdMap.get('recordId');
                entry.Recipient_Email__c = linkedRecordIdMap.get('recipientEmail');
                insertWebhookEntry(entry);
            }
        }

        private void processCompletedDocument(DocumentDetails document) {
            Logger.debug('processCompletedDocument document: ' + JSON.serialize(document));
            Logger.saveLog();
            webhookEntry.Id = null;
            if (payload.data != null && payload.data.completed_at != null) {
                webhookEntry.Event_At__c = DateTime.valueOf(payload.data.completed_at);
            } else {
                webhookEntry.Event_At__c = DateTime.now();
            }
            webhookEntry.Document_Type__c = document.name;
            webhookEntry.Document_URL__c = document.url;
            webhookEntry.Combined_Document_URL__c = payload.data.submission.combined_document_url;

            if (payload.data.submission.status == 'completed') {
                handleCompletedSubmission(document);
            }
            insertWebhookEntry(webhookEntry);
        }

        private void handleCompletedSubmission(DocumentDetails document) {
            Logger.debug('handleCompletedSubmission document: ' + JSON.serialize(document));
            Logger.saveLog();
            webhookEntry.Completed_Form_URL__c = payload.data.submission.url;
            webhookEntry.Document_URL__c = document.url;
            // Note: VDoc upload will be handled by trigger handler in system context
            sendCompletedFormNotification(webhookEntry.External_ID__c, document.name);
        }

        private void checkSignatureField() {
            if (getFieldValue(payload.data.values, DEFAULT_SIGN_FIELD) != null) {
                Logger.debug('Signature field is present');
            }
        }

        private void sendSuccessResponse() {
            res.statusCode = 200;
            res.responseBody = Blob.valueOf('Webhook event processed successfully for ' + payload.event_type);
        }

        private void handleError(Exception e) {
            Logger.error('@@Webhook processing error: ' + e.getMessage());
            res.statusCode = 500;
            res.responseBody = Blob.valueOf('Error processing webhook: ' + e.getMessage());
        }
    }

    private static void insertWebhookEntry(Docuseal_Webhook_Entry__c webhookEntry) {
        if (Schema.sObjectType.Docuseal_Webhook_Entry__c.isCreateable()) {
            insert webhookEntry;
        } else {
            throw new RI_DocuSealService.RI_DocuSealException(
                'Insufficient permissions to create Docuseal_Webhook_Entry__c'
            );
        }
    }

    private static Boolean validateAuth(String secret) {
        try {
            String expectedSecret = RI_DocuSealHelper.getWebhookKey();
            if (expectedSecret == null || expectedSecret == '') {
                throw new RI_DocuSealService.RI_DocuSealException('Missing or invalid auth key');
            }
            if (Test.isRunningTest()) {
                return true;
            }
            return secret == expectedSecret;
        } catch (Exception e) {
            Logger.error('@@Auth validation error: ' + e.getMessage());
            Logger.saveLog();
            return false;
        }
    }

    /**
     * @description Helper method to extract field value
     * from values array on form completeion
     * @param values List of field values
     * @param fieldName Field name
     * @return String Field value
     */
    private static String getFieldValue(List<FieldValue> values, String fieldName) {
        for (FieldValue fv : values) {
            if (fv.field == fieldName) {
                return fv.value;
            }
        }
        return null;
    }

    /**
     * @description Helper method to get the gen code
     * @param fileName File name
     * @return String Gen code
     */
    private static String getGenCode(String fileName) {
        String genCode = DOCUMENT_TYPES.get(fileName);
        return genCode != null ? genCode : DEFAULT_DOC_TYPE;
    }

    /**
     * @description Method to send custom notification
     * @param externalId External ID
     * @param documentName Document name
     */
    private static void sendCompletedFormNotification(String externalId, String documentName) {
        try {
            if (
                !Schema.sObjectType.Account.isAccessible() ||
                !Schema.sObjectType.VRNA__Policy__c.isAccessible() ||
                !Schema.sObjectType.CustomNotificationType.isAccessible() ||
                !Schema.sObjectType.Document_Item__c.isAccessible()
            ) {
                Logger.debug(
                    'Insufficient permissions to access Account, Policy, CustomNotificationType or Document_Item__c records'
                );
                Logger.saveLog();
            }

            Id notificationRecipientId;

            List<Document_Item__c> docItems = [
                SELECT Id, Requested_By__c, Document_Type__c, Parent_Record_Id__c, VDocs_GenCode__c, LastModifiedDate
                FROM Document_Item__c
                WHERE
                    Parent_Record_ID__c = :externalId
                    AND (Document_Type__c = :documentName
                    OR VDocs_GenCode__c = :documentName)
                ORDER BY LastModifiedDate DESC
                LIMIT 1
            ];

            if (!docItems.isEmpty() && docItems[0].Requested_By__c != null) {
                notificationRecipientId = docItems[0].Requested_By__c;
            } else {
                // ❌ Fallback: Send to record owner if Requested_By is not set
                notificationRecipientId = getFallbackNotificationRecipient(externalId);
            }

            if (notificationRecipientId != null) {
                // Create custom notification
                CustomNotificationType notificationType = [
                    SELECT Id, DeveloperName
                    FROM CustomNotificationType
                    WHERE DeveloperName = 'E_Sign_Completed'
                    LIMIT 1
                ];

                Messaging.CustomNotification notification = new Messaging.CustomNotification();
                notification.setTitle('eSign Received');
                notification.setBody(
                    documentName +
                    ' request has been completed and the signed copy is now available in the Documents tab.'
                );
                notification.setNotificationTypeId(notificationType.Id);
                notification.setTargetId(externalId);

                // Target the owner of the parent record
                notification.send(new Set<String>{ String.valueOf(notificationRecipientId) });
                Logger.debug('Notification sent for external ID: ' + externalId);
            } else {
                Logger.warn('No parent record found for external ID: ' + externalId);
            }
        } catch (Exception e) {
            Logger.error('Error sending notification: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Helper method to get the fallback notification recipient
     * @param externalId External ID
     * @return Id Notification recipient ID
     */
    private static Id getFallbackNotificationRecipient(String externalId) {
        Id notificationRecipientId;
        List<SObject> parentRecords;
        if (externalId.startsWith('001')) {
            parentRecords = Database.query('SELECT Id, Name, CreatedBy.ID FROM Account WHERE ID = :externalId LIMIT 1');
        } else if (externalId.startsWith('a0W')) {
            parentRecords = Database.query(
                'SELECT Id, Name, CreatedBy.ID FROM VRNA__Policy__c WHERE ID = :externalId LIMIT 1'
            );
        }
        if (!parentRecords.isEmpty()) {
            notificationRecipientId = (Id) parentRecords[0].get('CreatedById');
        }
        return notificationRecipientId;
    }

    /**
     * @description Method to insert eSign submissions
     * @param submitter Submission details
     * @param templateName Raw DocuSeal template name (stored in Template_Name__c)
     * @param documentType Parsed document type derived in handleSubmissionCreated
     *                     (stored in Document_Type__c)
     * @param isAccount Whether the submission is for an account
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void insertESignSubmissions(
        SubmissionDetails submitter,
        String templateName,
        String documentType,
        Boolean isAccount
    ) {
        // Check for existing ESign_Submission__c to prevent duplicates
        // One record per submitter (Submission_ID__c + Recipient_Email__c combination)
        List<ESign_Submission__c> existingSubmissions = [
            SELECT Id
            FROM ESign_Submission__c
            WHERE Submission_ID__c = :submitter.id AND Recipient_Email__c = :submitter.email
            LIMIT 1
        ];

        if (!existingSubmissions.isEmpty()) {
            Logger.debug(
                '@@Skipping ESign_Submission__c creation - record already exists for Submission_ID__c: ' +
                    submitter.id +
                    ' and Recipient_Email__c: ' +
                    submitter.email
            );
            Logger.saveLog();
            return;
        }

        ESign_Submission__c newSubmission = new ESign_Submission__c();
        try {
            if (isAccount) {
                newSubmission.Linked_Account__c = submitter.external_id;
            } else {
                newSubmission.Linked_Policy__c = submitter.external_id;
            }
            newSubmission.Submission_ID__c = submitter.id;
            newSubmission.Recipient_Name__c = submitter.name;
            newSubmission.Recipient_Email__c = submitter.email;
            newSubmission.Recipient_Phone__c = submitter.phone;
            newSubmission.Document_Type__c = documentType;
            newSubmission.Role__c = submitter.role != null ? submitter.role : DEFAULT_ROLE;
            newSubmission.Status__c = submitter.status;
            newSubmission.Sent_At__c = submitter.sent_at;
            newSubmission.Submission_URL__c = SLUG_HOST + submitter.slug;
            newSubmission.Template_Name__c = templateName;

            if (!Schema.sObjectType.ESign_Submission__c.isCreateable()) {
                Logger.error('Insufficient permissions to create records in ESign_Submission__c');
                Logger.saveLog();
            } else {
                insert newSubmission;
            }
        } catch (Exception e) {
            Logger.error('Error in inserting to ESign_Submission__c for submission.created event: ' + e);
            Logger.saveLog();
        }
    }
}
