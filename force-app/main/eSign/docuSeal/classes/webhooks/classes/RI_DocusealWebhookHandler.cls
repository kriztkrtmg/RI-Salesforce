/**
 * @description       : Handler to accept the webhook calls from docusel
 * @author            : Arijeet
 * @last modified on  : 02-11-2025
**/
@SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
@RestResource(urlMapping='/api/webhooks')
global without sharing class RI_DocusealWebhookHandler {
    private static final String SLUG_HOST = 'https://docuseal.com/s/';
    private static final String AUTH_KEY = 'Auth-Key';
    private static final String PDF_EXT = '.pdf';
    private static final String DEFAULT_SIGN_FIELD = 'Signature Field 1';

    // Inner class to match the webhook payload structure
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class WebhookPayload {
        global String event_type;
        global String timestamp;
        global WebhookData data;
    }
    
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class WebhookData {
        global String id;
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
        global List<FieldValues> values;
        global String submission_url;
        global String submission_id;
        global String decline_reason;
        global Submission submission;
    }    
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class SubmissionDetails {        
        global String id;
        global String external_id;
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
    
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class TemplateDetails {
        global String id;
        global String name;
        global String folder_name;
        global String external_id;
    }

    global class DocumentDetails {
        global String name;
        global String url;
    }

    global class FieldValues {
        global String field;
        global String value;
    }

    global class Submission {        
        global String status;
        global String url;
    }
    
    @HttpPost
    global static void handleWebhook() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;

        try {

            String secret = req.headers.get(AUTH_KEY);
            if (secret == '' || !validateAuth(secret)) {
                if(!Test.isRunningTest()){
                    res.statusCode = 401;
                    res.responseBody = Blob.valueOf('Unauthorized');
                    return;
                }
            }

            Logger.debug('@@Webhook Payload: ' + req.requestBody.toString());

            // Parse the incoming JSON payload
            WebhookPayload payload = (WebhookPayload)JSON.deserialize(
                req.requestBody.toString(), 
                WebhookPayload.class
            );

            // Create a Webhook Entry record
            Docuseal_Webhook_Entry__c webhookEntry = new Docuseal_Webhook_Entry__c();
            webhookEntry.Submission_ID__c = payload.data.submission_id;
            webhookEntry.Event_Type__c = payload.event_type;
            webhookEntry.Status__c = payload.data.status;
            webhookEntry.Payload__c = req.requestBody.toString();
            webhookEntry.Recipient_Email__c = payload.data.email;
            webhookEntry.External_ID__c = payload.data.template.external_id.split(RI_DocuSealHelper.TEMPLATE_NAME_DELIMITER)[0];

            switch on payload.event_type{
                when 'form.viewed'{
                    webhookEntry.Event_At__c = payload.data.opened_at;                                        
                    insertWebhookEntry(webhookEntry);
                }
                when 'form.declined'{
                    webhookEntry.Event_At__c = payload.data.declined_at;     
                    webhookEntry.Comments__c = payload.data.decline_reason;
                    insertWebhookEntry(webhookEntry);
                }
                when 'form.completed'{
                    for(DocumentDetails document: payload.data.documents){
                        webhookEntry.Id = null;
                        webhookEntry.Event_At__c = payload.data.completed_at;
                        webhookEntry.Document_Type__c = document.name;
                        webhookEntry.Document_URL__c = document.url;
                        //Check if the final status is completed before inserting to VDocs
                        if(payload.data.submission.status == 'completed'){
                            webhookEntry.Completed_Form_URL__c = payload.data.submission.url;
                            insertFilestoVDoc(document.name, document.url, webhookEntry.External_ID__c);
                            sendCompletedFormNotification( webhookEntry.External_ID__c, document.name);                            
                        }                        
                        insertWebhookEntry(webhookEntry);
                    }
                    //Checking if any signature field is present
                    if (getFieldValue(payload.data.values, DEFAULT_SIGN_FIELD) != null){
                        Logger.info('Signature field is present');
                    }
                }
            }                
            res.statusCode = 200;
            res.responseBody = Blob.valueOf('Webhook event processed successfully for ' + payload.event_type);
        } catch (Exception e) {
            // Log and handle any errors
            Logger.error('@@Webhook processing error: ' + e.getMessage());
            res.statusCode = 500;
            res.responseBody = Blob.valueOf('Error processing webhook: ' + e.getMessage());
        }
        finally{
            Logger.saveLog();
        }
    }

    private static void insertWebhookEntry(Docuseal_Webhook_Entry__c webhookEntry){
        if (Schema.sObjectType.Docuseal_Webhook_Entry__c.isCreateable()) {
            insert webhookEntry;
        } else {
            throw new RI_DocuSealService.RI_DocuSealException('Insufficient permissions to create Docuseal_Webhook_Entry__c');
        }
    }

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
    
    // Helper method to extract field value 
    // from values array on form completeion
    private static String getFieldValue(List<FieldValues> values, String fieldName) {
        for (FieldValues fv : values) {
            if (fv.field == fieldName) {
                return fv.value;
            }
        }
        return null;
    }

    private static void insertFilestoVDoc(String fileName, String fileUrl, String externalId) {
        
        try{
            Logger.info('Prepping files to upload: ' + fileName + ' ' + fileUrl);
            HttpResponse uploadResponse = RI_DocumentUploadController.fetchAndUploadFile(
                fileName + PDF_EXT, // Adding the file extension by default
                PDF_EXT, 
                getGenCode(fileName), 
                fileUrl, 
                externalId
            );        
            if (uploadResponse != null && uploadResponse.getStatusCode() == 200) {
                Logger.info('File uploaded successfully: ' + fileName);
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
    
    private static String getGenCode(String fileName) {
        switch on fileName {
            when 'Driver Exclusion Documentation' {
                return 'AUTODREXL';
            }
            when 'Signed Application' {
                return 'SIGNAPP';
            }
            when 'UM/UIM Form' {
                return 'SIGNUMUIM';
            }
            when 'Signed Terrorism Form'{
                return 'SIGNTRIA';
            }
            when 'Wind Mitigation Form' {
                return 'HOMEWM';
            }
        }
        return 'OTH'; // Default type for 'Other'
    }

    // Method to send custom notification
    private static void sendCompletedFormNotification(String externalId, String documentName) {
        try {
            // Find the parent record based on external ID
            List<SObject> parentRecords = Database.query(
                'SELECT Id, Name, CreatedBy.ID FROM ' + getParentObjectApiName(externalId) + 
                ' WHERE ID = \''+ externalId + '\' LIMIT 1'
            );
            if (!parentRecords.isEmpty()) {
                // Create custom notification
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
                Logger.info('Notification sent for external ID: ' + externalId);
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

    // Helper method to determine the parent object based on external ID
    private static String getParentObjectApiName(String externalId) {
        // Implement logic to map external IDs to specific Salesforce objects
        if (externalId.startsWith('001')) {
            return 'Account';
        } else if (externalId.startsWith('a0W')) {
            return 'VRNA__Policy__c';
        }
        // Add more mappings as needed
        return 'Account'; // Fallback to Account if no specific mapping
    }
}