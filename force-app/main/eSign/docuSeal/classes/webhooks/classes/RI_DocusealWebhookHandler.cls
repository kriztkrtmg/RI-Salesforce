/**
 * @description       : 
 * @author            : Arijeet
 * @last modified on  : 01-09-2025
**/
@SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
@RestResource(urlMapping='/api/webhooks')
global with sharing class RI_DocusealWebhookHandler {
    public class DocuSealException extends Exception {}
    private static final String SLUG_HOST = 'https://docuseal.com/s/';
    private static final String AUTH_KEY = 'Auth-Key';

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
        global String submission_url;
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
        global String slug;
        global List<FieldValue> values;
        global Map<String, Object> metadata;
    }
    
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class TemplateDetails {
        global String id;
        global String name;
        global String folder_name;
    }
    
    @SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
    global class FieldValue {
        global String field;
        global String value;
    }
    
    @HttpPost
    global static void handleWebhook() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        
        try {    

            String secret = req.headers.get(AUTH_KEY);
            if (secret == '' || !validateAuth(secret)) {
                res.statusCode = 401;
                res.responseBody = Blob.valueOf('Unauthorized');
                return;
            }

            // Parse the incoming JSON payload
            WebhookPayload payload = (WebhookPayload)JSON.deserialize(
                req.requestBody.toString(), 
                WebhookPayload.class
            );
            System.debug('@@Event: ' + payload.event_type);

            // Process based on event type
            switch on payload.event_type {
                
                when 'submission.created'{
                    handleSubmissionCreatedEvent(payload);
                }
                when 'form.viewed' {
                    handleFormViewedEvent(payload);
                }
                when 'form.started' {            
                    handleFormStartedEvent(payload);
                }
                when 'form.declined' {
                    handleFormDeclinedEvent(payload);
                }
                when 'form.completed' {
                    handleFormCompletedEvent(payload);
                }
                when else {
                    // Log unknown event type and return error
                    System.debug('@@Unknown event type: ' + payload.event_type);   
                    throw new DocuSealException('Unknown event type: ' + payload.event_type);
                }
            }            
            // Send success response
            res.statusCode = 200;
            res.responseBody = Blob.valueOf('Webhook flow completed successfully for ' +payload.event_type);
        }
        catch (Exception e) {
            // Log and handle any errors
            System.debug('@@Webhook processing error: ' + e.getMessage());
            res.statusCode = 500;
            res.responseBody = Blob.valueOf('Error processing webhook: ' + e.getMessage());
        }
    }

    private static Boolean validateAuth(String secret) {
        try {            
        String expectedSecret = RI_DocuSealHelper.getWebhookKey();    
        if (expectedSecret == null || expectedSecret == '') {
            throw new DocuSealException('Missing or invalid auth key');
        }
        return secret == expectedSecret;        
        } catch(Exception e) {
            return false;
        }
    }
    
    private static void handleSubmissionCreatedEvent(WebhookPayload payload) {
        Logger.info('@@handleSubmissionCreatedEvent triggered');
        Logger.saveLog();

        String templateName = payload.data.template.name;
        String externalId = payload.data.id;
        try {
            List<ESign_Submission__c> submissionsToInsert = new List<ESign_Submission__c>();

            for (SubmissionDetails submission : payload.data.submitters) {
                ESign_Submission__c newSubmission = new ESign_Submission__c();

                String objectPrefix = submission.external_id.left(3);

                if (objectPrefix == '001' || templateName =='FDD' || templateName == 'NDA') {
                        newSubmission.Linked_Account__c = submission.external_id;
                }
                else if (objectPrefix == 'a0W' || templateName =='Agent Fee Consent Form'){
                        newSubmission.Linked_Policy__c = submission.external_id;
                }
                newSubmission.Submission_ID__c = externalId;
                newSubmission.Recipient_Name__c = submission.name;
                newSubmission.Recipient_Email__c = submission.email;
                newSubmission.Recipient_Phone__c = submission.phone;
                newSubmission.Role__c = submission.role;
                newSubmission.Status__c = submission.status;
                newSubmission.Sent_At__c = submission.created_at;
                newSubmission.Submission_URL__c = SLUG_HOST + submission.slug;
                newSubmission.Template_Name__c = templateName;

                submissionsToInsert.add(newSubmission);
            }

            if (!submissionsToInsert.isEmpty()) {
                if (Schema.sObjectType.ESign_Submission__c.isCreateable()) {
                    insert submissionsToInsert;
                } else {
                    Logger.error('@@Insufficient permissions to create records in ESign_Submission__c');
                    Logger.saveLog();
                }
            }
        } catch (Exception e) {
            Logger.error('@@Error in handleSubmissionCreatedEvent: ' + e.getMessage());
            Logger.saveLog();
        }
    }
    
    private static void handleFormViewedEvent(WebhookPayload payload) {
        Logger.info('@@handleFormViewedEvent triggered');
        Logger.saveLog();

        try {
            List<ESign_Submission__c> submissions = [
                SELECT Id, Opened_At__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c = :payload.data.id
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            if (!submissions.isEmpty()) {
                submissions[0].Opened_At__c = payload.data.opened_at;
                submissions[0].Status__c = payload.data.status;
                update submissions[0];
            }
        } catch (Exception e) {
            Logger.error('@@Error in handleFormViewedEvent: ' + e.getMessage());
            Logger.saveLog();
        }
    }

    private static void handleFormStartedEvent(WebhookPayload payload) {
        Logger.info('@@handleFormStartedEvent triggered');
        Logger.saveLog();

        try {
            List<ESign_Submission__c> submissions = [
                SELECT Id, Status__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c = :payload.data.id
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            if (!submissions.isEmpty()) {
                submissions[0].Status__c = payload.data.status;
                update submissions[0];
            }
        } catch (Exception e) {
            Logger.error('@@Error in handleFormStartedEvent: ' + e.getMessage());
            Logger.saveLog();
        }
    }
    
    private static void handleFormDeclinedEvent(WebhookPayload payload) {
        Logger.info('@@handleFormDeclinedEvent triggered');
        Logger.saveLog();    
        try{
            List<ESign_Submission__c> submissions = [ 
                SELECT id , Declined_At__c, Completed_At__c, CreatedDate
                FROM ESign_Submission__c 
                WHERE Submission_ID__c = :payload.data.id
                ORDER BY CreatedDate desc 
                LIMIT 1
            ];

            if (submissions.size() > 0) {
                submissions[0].Declined_At__c = payload.data.declined_at;
                submissions[0].Completed_At__c = payload.data.completed_at;  
                submissions[0].Status__c = payload.data.status;
                update submissions;
            }
        }
        catch(Exception e){
            Logger.error('@@Error in handleFormDeclinedEvent: '+ e.getMessage());
            Logger.saveLog();
        }
    }
    
    private static void handleFormCompletedEvent(WebhookPayload payload) {
        Logger.info('@@handleFormCompletedEvent triggered');
        Logger.saveLog();    
        try{
            List<ESign_Submission__c> submissions = [ 
                SELECT id , Declined_At__c, Completed_At__c, CreatedDate
                FROM ESign_Submission__c 
                WHERE Submission_ID__c = :payload.data.id
                ORDER BY CreatedDate desc 
                LIMIT 1
            ];

            if (submissions.size() > 0) {                                
                if (Schema.sObjectType.ESign_Submission__c.isUpdateable()) {
                    if (payload.data.status == 'declined') {
                        submissions[0].Declined_At__c = payload.data.declined_at;
                    }
                    submissions[0].Completed_At__c = payload.data.completed_at;  
                    submissions[0].Status__c = payload.data.status;
                    update submissions;
                } else {
                    System.debug('Insufficient permissions to update ESign_Submission__c');//+
                }
                // Write code to fetch file and add to VDocs
            }
        }
        catch(Exception e){
            Logger.error('@@Error in handleFormCompletedEvent: '+ e.getMessage());
            Logger.saveLog();
        }
    }
    
    // Helper method to extract field value from values array
    private static String getFieldValue(List<FieldValue> values, String fieldName) {
        for (FieldValue fv : values) {
            if (fv.field == fieldName) {
                return fv.value;
            }
        }
        return null;
    }
}