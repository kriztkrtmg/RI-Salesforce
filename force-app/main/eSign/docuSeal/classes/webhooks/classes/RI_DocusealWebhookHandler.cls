/**
 * @description       : 
 * @author            : Arijeet
 * @last modified on  : 01-13-2025
**/
@SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions')
@RestResource(urlMapping='/api/webhooks')
global with sharing class RI_DocusealWebhookHandler {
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
        global DateTime opened_at;
        global DateTime sent_at;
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

            // Process based on event type
            switch on payload.event_type {
                when 'form.viewed' {
                    Logger.info('@@Handling form.viewed event');
                    Logger.saveLog();
                    RI_DocuSealService.updateSubmissionViewed(
                        payload.data.id,
                        payload.data.opened_at,
                        payload.data.status
                    );
                }
                when 'form.started' {
                    Logger.info('@@Handling form.started event');
                    Logger.saveLog();
                    RI_DocuSealService.updateSubmissionStatus(
                        payload.data.id,
                        payload.data.status
                    );
                }
                when 'form.declined', 'form.completed' {
                    Logger.info('@@Handling ' + payload.event_type + ' event');
                    Logger.saveLog();
                    RI_DocuSealService.updateSubmissionCompletion(
                        payload.data.id,
                        payload.data.status,
                        payload.data.completed_at,
                        payload.data.declined_at
                    );
                }
                when else {
                    String errorMsg = 'Unknown event type: ' + payload.event_type;
                    Logger.error('@@' + errorMsg);
                    Logger.saveLog();
                    throw new RI_DocuSealService.RI_DocuSealException('Unknown event type: ' + payload.event_type);
                }
            }
            
            res.statusCode = 200;
            res.responseBody = Blob.valueOf('Webhook processed successfully: ' + payload.event_type);
        } catch (Exception e) {
            // Log and handle any errors
            Logger.error('@@Webhook processing error: ' + e.getMessage());
            Logger.saveLog();
            res.statusCode = 500;
            res.responseBody = Blob.valueOf('Error processing webhook: ' + e.getMessage());
        }
    }

    private static Boolean validateAuth(String secret) {
        try {            
            String expectedSecret = RI_DocuSealHelper.getWebhookKey();    
            if (expectedSecret == null || expectedSecret == '') {
                throw new RI_DocuSealService.RI_DocuSealException('Missing or invalid auth key');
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
    private static String getFieldValue(List<FieldValue> values, String fieldName) {
        for (FieldValue fv : values) {
            if (fv.field == fieldName) {
                return fv.value;
            }
        }
        return null;
    }
}