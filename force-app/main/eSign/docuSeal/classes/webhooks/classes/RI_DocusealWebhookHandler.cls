/**
 * @description       : 
 * @author            : Arijeet
 * @last modified on  : 12-18-2024
**/
@SuppressWarnings('PMD.FieldNamingConventions')
@RestResource(urlMapping='/docuseal/webhooks')
global with sharing class RI_DocusealWebhookHandler {
    
    // Inner class to match the webhook payload structure
    global class WebhookPayload {
        global String event_type;
        global String timestamp;
        global WebhookData data;
    }
    
    global class WebhookData {
        global Integer id;
        global String submission_id;
        global String email;
        global String status;
        global DateTime sent_at;
        global DateTime opened_at;
        global DateTime completed_at;
        global DateTime declined_at;
        global String name;
        global String phone;
        global String role;
        global SubmissionDetails submission;
        global TemplateDetails template;
        //global List<FieldValue> values;
        //global Map<String, Object> metadata;
        global String submission_url;
    }
    
    global class SubmissionDetails {
        global Integer id;
        global String status;
        global String url;
        global DateTime created_at;
    }
    
    global class TemplateDetails {
        global Integer id;
        global String name;
        global String folder_name;
    }
    
    global class FieldValue {
        global String field;
        global String value;
    }
    
    @HttpPost
    global static void handleWebhook() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        
        try {
            System.debug('handleWebhook triggered: '+ req.requestBody.toString());
            // Parse the incoming JSON payload
            WebhookPayload payload = (WebhookPayload)JSON.deserialize(
                req.requestBody.toString(), 
                WebhookPayload.class
            );
            System.debug('Event: ' + payload.event_type);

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
                    // Log unknown event type
                    System.debug('Unknown event type: ' + payload.event_type);
                }
            }
            
            // Send success response
            res.statusCode = 200;
            res.responseBody = Blob.valueOf('Webhook processed successfully for ' +payload.event_type);
        }
        catch (Exception e) {
            // Log and handle any errors
            System.debug('Webhook processing error: ' + e.getMessage());
            res.statusCode = 500;
            res.responseBody = Blob.valueOf('Error processing webhook: ' + e.getMessage());
        }
    }
    
    private static void handleSubmissionCreatedEvent(WebhookPayload payload) {
        Logger.info('handleSubmissionCreatedEvent triggered');
        Logger.saveLog();

        try{
            ESign_Submission__c submission = new ESign_Submission__c();
        
            // Map payload data to custom object fields
            submission.External_ID__c = payload.data.submission_id;
            submission.Recipient_Email__c = payload.data.email;
            submission.Status__c = payload.data.status;
            submission.Sent_At__c = payload.data.sent_at;
            submission.Submission_URL__c = payload.data.submission.url;
            submission.Template_Name__c = payload.data.template.name;
            
            // Insert the submission record
            insert submission;
        }
        catch(Exception e){
            Logger.error('Error in handleSubmissionCreatedEvent: '+ e.getMessage());
            Logger.saveLog();
        }
    }
    
    private static void handleFormViewedEvent(WebhookPayload payload) {
        Logger.info('handleFormViewedEvent triggered');
        Logger.saveLog();

        try {
            List<ESign_Submission__c> submissions = [
                SELECT Id, Opened_At__c
                FROM ESign_Submission__c
                WHERE External_ID__c = :payload.data.submission_id
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            if (!submissions.isEmpty()) {
                submissions[0].Opened_At__c = payload.data.opened_at;
                submissions[0].Status__c = payload.data.status;
                update submissions[0];
            }
        } catch (Exception e) {
            Logger.error('Error in handleFormViewedEvent: ' + e.getMessage());
            Logger.saveLog();
        }
    }

    private static void handleFormStartedEvent(WebhookPayload payload) {
        Logger.info('handleFormStartedEvent triggered');
        Logger.saveLog();

        try {
            List<ESign_Submission__c> submissions = [
                SELECT Id, Status__c
                FROM ESign_Submission__c
                WHERE External_ID__c = :payload.data.submission_id
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            if (!submissions.isEmpty()) {
                submissions[0].Status__c = payload.data.status;
                update submissions[0];
            }
        } catch (Exception e) {
            Logger.error('Error in handleFormStartedEvent: ' + e.getMessage());
            Logger.saveLog();
        }
    }
    
    private static void handleFormDeclinedEvent(WebhookPayload payload) {
        Logger.info('handleFormDeclinedEvent triggered');
        Logger.saveLog();    
        try{
            List<ESign_Submission__c> submissions = [ 
                SELECT id , Declined_At__c, Completed_At__c, CreatedDate
                FROM ESign_Submission__c 
                WHERE External_ID__c = :payload.data.submission_id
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
            Logger.error('Error in handleFormDeclinedEvent: '+ e.getMessage());
            Logger.saveLog();
        }
    }
    
    private static void handleFormCompletedEvent(WebhookPayload payload) {
        Logger.info('handleFormCompletedEvent triggered');
        Logger.saveLog();    
        try{
            List<ESign_Submission__c> submissions = [ 
                SELECT id , Declined_At__c, Completed_At__c, CreatedDate
                FROM ESign_Submission__c 
                WHERE External_ID__c = :payload.data.submission_id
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
            Logger.error('Error in handleFormCompletedEvent: '+ e.getMessage());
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