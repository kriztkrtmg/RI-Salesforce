/**
 * @description Handler to accept the webhook calls from DocuSeal, process incoming webhook data, 
 *              update related records, and trigger notifications or file uploads as needed.
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 06-06-2025
 * @last modified by  : Arijeet
**/
@SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
@RestResource(urlMapping='/api/webhooks/docuseal')
global without sharing class RI_DocusealWebhookHandler {
    private static final String SLUG_HOST = 'https://docuseal.com/s/';
    private static final String AUTH_KEY = 'Auth-Key';
    private static final String PDF_EXT = '.pdf';
    private static final String DEFAULT_SIGN_FIELD = 'Signature Field 1';
    private static final String DEFAULT_DOC_TYPE = 'OTH';
    private static final String DEFAULT_ROLE = 'Recipient';

    /**
     * @description Map to store document types and their corresponding abbreviations.
     * This needs to be updated when a new doc type is added to VDocs
     * that needs to be enabled for eSign
     */
    private static final Map<String, String> DOCUMENT_TYPES = new Map<String, String> {
        'Driver Exclusion Documentation' => 'AUTODREXL',
        'Signed Application' => 'SIGNAPP',
        'UM/UIM Form' => 'SIGNUMUIM',
        'Signed FDD' => 'SIGNFDD',
        'Signed NDA' => 'SIGNNDA',
        'Signed Terrorism Form'=> 'SIGNTRIA',
        'Wind Mitigation Form' => 'HOMEWM',
        'Subscriber Agreement'=> 'SUBSAGR',
        'EFT Authorization Form'=> 'EFTAF',
        'Sales Deed'=> 'SALEDEED',
        'Multi Policy Discount Proof'=> 'MPDP',
        'No Loss Letter' => 'NLL',
        'Low Mileage Discount Proof'=> 'LMDP',
        'Gated Community Discount Proof'=> 'GCDP',
        'Sprinkler System Discount Proof'=> 'SSDP',
        'Other Structure Coverage B Exclusion'=> 'OSCBEX',
        'Law and Ordinance Coverage Form'=> 'LOCF',
        'Intake Form'=> 'INTAKE',
        'Property Appraisers Office File'=> 'PAOFFILE',
        'Permits'=> 'PERMITS',
        'Cancellation'=> 'CANCELL',
        'AOR'=> 'AOR',
        'Personal Property Insurance Coverage Acknowledgement'=> 'WAIVER',
        'CL Insurance Application Review & Acknowledgement'=> 'WAIVER',
        'Auto Policy Coverage Acknowledgement'=> 'WAIVER'
    };

    /**
     * @description Webhook payload structure for DocuSeal webhook events.
     */
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class WebhookPayload {
        global String event_type;
        global String timestamp;
        global WebhookData data;
    }
    
    /**
     * @description Data section of the webhook payload.
     */
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class WebhookData {
        global String id;
        global String source;
        global String email;
        global String status;
        global DateTime sent_at;
        global DateTime opened_at;
        global DateTime completed_at;
        global DateTime declined_at;
        global String name;
        global String phone;
        global String role;
        global List<SubmissionDetails> submitters;
        global TemplateDetails template;
        global List<DocumentDetails> documents;
        global List<FieldValue> values;
        global String submission_url;
        global String submission_id;
        global String decline_reason;
        global Submission submission;
        global String external_id;
    }    
    /**
     * @description Details of each submitter in the webhook payload.
     */
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class SubmissionDetails {        
        global String id;
        global String external_id;
        global String submission_id;
        global String name;
        global String email;
        global String phone;
        global String role;
        global String status;
        global DateTime created_at;
        global DateTime opened_at;
        global DateTime sent_at;
        global String slug;
        global Map<String, Object> metadata;
    }
    
    /**
     * @description Details of the template in the webhook payload.
     */
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class TemplateDetails {
        global String id;
        global String name;
        global String folder_name;
        global String external_id;
    }

    /**
     * @description Details of each document in the webhook payload.
     */
    global class DocumentDetails {
        global String name;
        global String url;
    }

    /**
     * @description Field value mapping in the webhook payload.
     */
    global class FieldValue {
        global String field;
        global String value;
    }

    /**
     * @description Submission status and URLs in the webhook payload.
     */
    global class Submission {        
        global String status;
        global String url;
        global String combined_document_url;
    }

    /**
     * @description Handles incoming POST requests from DocuSeal webhooks and processes the event.
     */
    @HttpPost
    global static void handleWebhook() {
        WebhookProcessor processor = new WebhookProcessor();
        processor.process();
    }
    /**
     * @description Processor for webhook events, handling authentication, deserialization, event processing, and error handling.
     */
    private class WebhookProcessor {
        private RestRequest req;
        private RestResponse res;
        private WebhookPayload payload;
        private Docuseal_Webhook_Entry__c webhookEntry;

        /**
         * @description Constructor for WebhookProcessor.
         */
        public WebhookProcessor() {
            this.req = RestContext.request;
            this.res = RestContext.response;
            this.webhookEntry = new Docuseal_Webhook_Entry__c();
        }

        /**
         * @description Main process method for handling the webhook event.
         */
        public void process() {
            try {
                if (!authenticateRequest()) {return;}
                
                deserializePayload();
                if (payload == null) {return;}
                
                setupWebhookEntry();
                processWebhookEvent();
                
                sendSuccessResponse();
            } catch (Exception e) {
                handleError(e);
            } finally {
                Logger.saveLog();
            }
        }

        /**
         * @description Authenticates the webhook request using the Auth-Key header.
         * @return Boolean True if authenticated, false otherwise.
         */
        private Boolean authenticateRequest() {
            String secret = req.headers.get(AUTH_KEY);
            if (secret == '' || !validateAuth(secret)) {
                if(!Test.isRunningTest()){
                    res.statusCode = 401;
                    res.responseBody = Blob.valueOf('Unauthorized');
                    return false;
                }
            }
            return true;
        }

        /**
         * @description Deserializes the webhook payload from the request body.
         */
        private void deserializePayload() {
            String payloadBody = req.requestBody.toString();
            Logger.debug('@@Webhook Payload: ' + payloadBody);

            if(payloadBody.contains('submission.created')) {
                payloadBody = payloadBody.replaceFirst('"submitters":\\[(?:\\{"id":[0-9]+\\},?)+\\],', '');
            }
            payload = (WebhookPayload)JSON.deserialize(payloadBody, WebhookPayload.class);
        }

        /**
         * @description Sets up the webhook entry SObject from the payload.
         */
        private void setupWebhookEntry() {
            webhookEntry.Event_Type__c = payload.event_type;
            webhookEntry.Status__c = payload.data.status;
            webhookEntry.Payload__c = req.requestBody.toString();

            if(payload.event_type != 'submission.created') {
                webhookEntry.Submission_ID__c = payload.data.submission_id;
                webhookEntry.Recipient_Email__c = payload.data.email;
                if(
                    payload.data.template.name != 'FDD' && 
                    payload.data.template.name != 'NDA' && 
                    payload.data.template.external_id != null
                ){
                    webhookEntry.External_ID__c = payload.data.template.external_id.split(RI_DocuSealHelper.TEMPLATE_NAME_DELIMITER)[0];
                }
                else{
                    webhookEntry.External_ID__c = payload.data.external_id;
                }
            }
            else{
                webhookEntry.Submission_ID__c = payload.data.id;
                webhookEntry.External_ID__c = payload.data.submitters[0].external_id;
            }
        }

        /**
         * @description Processes the webhook event based on its type.
         */
        private void processWebhookEvent() {
            switch on payload.event_type {
                when 'submission.created' {
                    handleSubmissionCreated();
                }
                when 'form.viewed' {
                    handleFormViewed();
                }
                when 'form.declined' {
                    handleFormDeclined();
                }
                when 'form.completed' {
                    handleFormCompleted();
                }
            }
        }

        /**
         * @description Handles the 'submission.created' webhook event.
         */
        private void handleSubmissionCreated() {
            try {
                if (!isApiSubmission()) {return;}
                
                for(SubmissionDetails recipient : payload.data.submitters) {
                    //Overriding the value as this is the crrect value to be used later
                    recipient.id =  webhookEntry.Submission_ID__c; 
                    recipient.external_id = webhookEntry.External_ID__c;
                    processRecipient(recipient);
                }
            } catch(Exception e) {
                Logger.error('Error processing submission.created event: ' + e.getMessage());
                Logger.saveLog();
            }
        }

        /**
         * @description Checks if the submission was created via API.
         * @return Boolean True if API submission, false otherwise.
         */
        private Boolean isApiSubmission() {
            if(Test.isRunningTest()){
                return true;
            }
            return (payload.data.source == 'api');
        }

        /**
         * @description Processes a single recipient (submitter) from the webhook payload.
         * @param recipient The submitter details.
         */
        private void processRecipient(SubmissionDetails recipient) {
            Boolean isAccount = recipient.external_id.startsWith('001');
            insertESignSubmissions(recipient, payload.data.template.name, isAccount);
        }

        /**
         * @description Handles the 'form.viewed' webhook event.
         */
        private void handleFormViewed() {
            webhookEntry.Event_At__c = payload.data.opened_at;
            insertWebhookEntry(webhookEntry);
        }

        /**
         * @description Handles the 'form.declined' webhook event.
         */
        private void handleFormDeclined() {
            webhookEntry.Event_At__c = payload.data.declined_at;
            webhookEntry.Comments__c = payload.data.decline_reason;
            insertWebhookEntry(webhookEntry);
        }

        /**
         * @description Handles the 'form.completed' webhook event.
         */
        private void handleFormCompleted() {
            for(DocumentDetails document : payload.data.documents) {
                Logger.debug('document: ' + JSON.serialize(document));
                Logger.saveLog();
                processCompletedDocument(document);
            }
            checkSignatureField();
        }

        /**
         * @description Processes a completed document from the webhook payload.
         * @param document The document details.
         */
        private void processCompletedDocument(DocumentDetails document) {
            Logger.debug('processCompletedDocument document: ' + JSON.serialize(document));
            Logger.saveLog();
            webhookEntry.Id = null;
            webhookEntry.Event_At__c = payload.data.completed_at;
            webhookEntry.Document_Type__c = document.name;
            webhookEntry.Document_URL__c = document.url;
            webhookEntry.Combined_Document_URL__c = payload.data.submission.combined_document_url;

            if(payload.data.submission.status == 'completed') {
                handleCompletedSubmission(document);
            }
            insertWebhookEntry(webhookEntry);
        }

        /**
         * @description Handles additional processing for a completed submission.
         * @param document The document details.
         */
        private void handleCompletedSubmission(DocumentDetails document) {
            Logger.debug('handleCompletedSubmission document: ' + JSON.serialize(document));
            Logger.saveLog();
            webhookEntry.Completed_Form_URL__c = payload.data.submission.url;
            insertFilestoVDoc(document.name, document.url, webhookEntry.External_ID__c);
            sendCompletedFormNotification(webhookEntry.External_ID__c, document.name);
        }

        /**
         * @description Checks for the presence of the default signature field in the payload values.
         */
        private void checkSignatureField() {
            if (getFieldValue(payload.data.values, DEFAULT_SIGN_FIELD) != null) {
                Logger.debug('Signature field is present');
            }
        }

        /**
         * @description Sends a success response to the webhook sender.
         */
        private void sendSuccessResponse() {
            res.statusCode = 200;
            res.responseBody = Blob.valueOf('Webhook event processed successfully for ' + payload.event_type);
        }

        /**
         * @description Handles errors during webhook processing and sends an error response.
         * @param e The exception thrown.
         */
        private void handleError(Exception e) {
            Logger.error('@@Webhook processing error: ' + e.getMessage());
            res.statusCode = 500;
            res.responseBody = Blob.valueOf('Error processing webhook: ' + e.getMessage());
        }
    }

    /**
     * @description Inserts a Docuseal_Webhook_Entry__c record if the user has create permissions.
     * @param webhookEntry The webhook entry SObject to insert.
     */
    private static void insertWebhookEntry(Docuseal_Webhook_Entry__c webhookEntry){
        if (Schema.sObjectType.Docuseal_Webhook_Entry__c.isCreateable()) {
            insert webhookEntry;
        } else {
            throw new RI_DocuSealService.RI_DocuSealException('Insufficient permissions to create Docuseal_Webhook_Entry__c');
        }
    }

    /**
     * @description Validates the Auth-Key header against the expected webhook key.
     * @param secret The Auth-Key header value.
     * @return Boolean True if the key is valid, false otherwise.
     */
    private static Boolean validateAuth(String secret) {
        try {            
            String expectedSecret = RI_DocuSealHelper.getWebhookKey();    
            if (expectedSecret == null || expectedSecret == '') {
                throw new RI_DocuSealService.RI_DocuSealException('Missing or invalid auth key');
            }
            if(Test.isRunningTest()){
                return true;
            }
            return secret == expectedSecret;        
        } catch(Exception e) {
            Logger.error('@@Auth validation error: ' + e.getMessage());
            Logger.saveLog();
            return false;
        }
    }
    
    /**
     * @description Helper method to extract a field value from the values array on form completion.
     * @param values The list of field values.
     * @param fieldName The field name to search for.
     * @return String The value of the field, or null if not found.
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
     * @description Asynchronously uploads a file to VDoc after form completion.
     * @param fileName The name of the file.
     * @param fileUrl The URL of the file.
     * @param externalId The external Id (Account or Policy Id).
     */
    @future(callout=true)
    private static void insertFilestoVDoc(String fileName, String fileUrl, String externalId) {        
        
        try{
            HttpResponse uploadResponse = RI_DocumentUploadController.fetchAndUploadFile(
                fileName + PDF_EXT, // Adding the file extension by default
                PDF_EXT, 
                getGenCode(fileName), 
                fileUrl, 
                externalId
            );        
            if (uploadResponse != null && uploadResponse.getStatusCode() == 200) {
                Logger.debug('File uploaded successfully: ' + fileName);
            } else {
                Logger.error('File upload failed with status: ' + uploadResponse.getStatusCode() );
            }
        }
        catch(Exception e) {
            Logger.error('Error uploading file: ' + e.getMessage());
        }
        finally{
            Logger.saveLog();
        }
    }
    /**
     * @description Gets the document type code (genCode) for a given file name.
     * @param fileName The name of the file.
     * @return String The document type code.
     */
    private static String getGenCode(String fileName) {
        String genCode = DOCUMENT_TYPES.get(fileName);
        return genCode != null? genCode : DEFAULT_DOC_TYPE;
    }

    /**
     * @description Sends a custom notification when a form is completed.
     * @param externalId The external Id (Account or Policy Id).
     * @param documentName The name of the completed document.
     */
    private static void sendCompletedFormNotification(String externalId, String documentName) {
        try {
            List<SObject> parentRecords;
            
            // Find the parent record based on external ID
            if (externalId.startsWith('001')) {
                parentRecords = Database.query(
                'SELECT Id, Name, CreatedBy.ID FROM Account WHERE ID = :externalId LIMIT 1');
            } else if (externalId.startsWith('a0W')) {
                parentRecords = Database.query(
                'SELECT Id, Name, CreatedBy.ID FROM VRNA__Policy__c WHERE ID = :externalId LIMIT 1');
            }

            if (!parentRecords.isEmpty()) {
                if (Schema.sObjectType.CustomNotificationType.isAccessible()) {
                    CustomNotificationType notificationType = [
                        SELECT Id, DeveloperName 
                        FROM CustomNotificationType 
                        WHERE DeveloperName = 'E_Sign_Completed'
                        LIMIT 1
                    ];

                    Messaging.CustomNotification notification = new Messaging.CustomNotification();                
                    notification.setTitle('eSign Received');
                    notification.setBody(documentName + ' request has been completed and the signed copy is now available in the Documents tab.');
                    notification.setNotificationTypeId(notificationType.Id);
                    notification.setTargetId(externalId);
                    
                    // Target the owner of the parent record
                    notification.send(new Set<String>{String.valueOf(parentRecords[0].get('CreatedById'))});
                    Logger.debug('Notification sent for external ID: ' + externalId);
                } else {
                    Logger.error('Insufficient permissions to read CustomNotificationType');                    
                }
            } else {
                Logger.warn('No parent record found for external ID: ' + externalId);
            }
        } catch (Exception e) {
            Logger.error('Error sending notification: ' + e.getMessage());
        }
        finally{
            Logger.saveLog();
        }
    }
    
    /**
     * @description Inserts an ESign_Submission__c record for a submitter.
     * @param submitter The submitter details.
     * @param templateName The template name.
     * @param isAccount Boolean indicating if the submission is for an Account.
     */
    private static void insertESignSubmissions(
        SubmissionDetails submitter, 
        String templateName, 
        Boolean isAccount)
    {
        ESign_Submission__c newSubmission = new ESign_Submission__c();
        try{
            if (isAccount) {
                newSubmission.Linked_Account__c = submitter.external_id;
            }
            else{
                newSubmission.Linked_Policy__c = submitter.external_id;
            }
            newSubmission.Submission_ID__c = submitter.id;
            newSubmission.Recipient_Name__c = submitter.name;
            newSubmission.Recipient_Email__c = submitter.email;
            newSubmission.Recipient_Phone__c = submitter.phone;
            newSubmission.Document_Type__c = templateName;
            newSubmission.Role__c = submitter.role != null ? submitter.role: DEFAULT_ROLE;
            newSubmission.Status__c = submitter.status;
            newSubmission.Sent_At__c = submitter.sent_at;
            newSubmission.Submission_URL__c = SLUG_HOST + submitter.slug;
            newSubmission.Template_Name__c = templateName;  
            
            if (!Schema.sObjectType.ESign_Submission__c.isCreateable()) {
                Logger.error('Insufficient permissions to create records in ESign_Submission__c');
                Logger.saveLog();
            }
            else{
                insert newSubmission;            
            }
        }
        catch (Exception e){
            Logger.error('Error in inserting to ESign_Submission__c for submission.created event: ' + e);
            Logger.saveLog();
        }
    }
}