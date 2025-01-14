/**
 * @description:        Centralized configuration and metadata management for DocuSeal integration
 * @author:             Arijeet
 * @last modified:      11-28-2024
 */
public with sharing class RI_DocuSealHelper {
    // Endpoint Constants
    public static final String SUBMISSIONS_ENDPOINT = '/submissions';
    public static final String HTML_TEMPLATES_ENDPOINT = '/templates/html';
    public static final String PDF_TEMPLATES_ENDPOINT = '/templates/pdf';
    public static final String GET_TEMPLATES_ENDPOINT = '/templates';
    public static final String DOCUSEAL_BASE_URL = 'https://api.docuseal.co';
    public static final String DEFAULT_FOLDER = 'Renegade';
    public static final String TEMPLATE_NAME_DELIMITER = '~';
    
    /**
    * Retrieves the API key securely using Named Credential
    * @return API Key
    */
    public static String getApiKey() {
        RI_DocuSeal_Creds__c apiKeySetting = [SELECT key__c FROM RI_DocuSeal_Creds__c LIMIT 1];
        if (apiKeySetting != null) {
            return apiKeySetting.key__c;
        } else {
            throw new AuraHandledException('DocuSeal API Key not found in Custom Setting');
        }
    }

    /**
    * Retrieves the API key securely using Named Credential
    * @return API Key
    */
    public static String getWebhookKey() {
        RI_DocuSeal_Creds__c apiKeySetting = [SELECT webhook_key__c FROM RI_DocuSeal_Creds__c LIMIT 1];
        if (apiKeySetting != null) {
            return apiKeySetting.webhook_key__c;
        } else {
            throw new AuraHandledException('DocuSeal Webhook Key not found in Custom Setting');
        }
    }

    /**
    * Retrieves the Admin Email securely using Named Credential
    * @return Admin Email
    */
    public static String getAdminEmail() {
        RI_DocuSeal_Creds__c adminEmailSetting = [SELECT adminEmail__c FROM RI_DocuSeal_Creds__c LIMIT 1];
        if (adminEmailSetting != null) {
            return adminEmailSetting.adminEmail__c;
        } else {
            throw new AuraHandledException('DocuSeal Admin Email not found in Custom Setting');
        }
    }

    /**
    * Prepares standard HTTP request for DocuSeal API
    * @param endpoint The specific endpoint to call
    * @param method HTTP method
    * @return Prepared HttpRequest
    */
    public static HttpRequest prepareApiRequest(String endpoint, String method) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(DOCUSEAL_BASE_URL + endpoint);
        req.setMethod(method);
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Accept', 'application/json');
        req.setHeader('X-Auth-Token', getApiKey());

        return req;
    }


    /**
    * Executes an HTTP request to DocuSeal API
    * @param req Prepared HttpRequest
    * @return API response
    */
    public static String executeApiRequest(HttpRequest req) {
        try {
            Http http = new Http();
            HttpResponse response = http.send(req);
            
            if (response.getStatusCode() >= 200 && response.getStatusCode() < 300) {
                return response.getBody();
            } else {
                throw new AuraHandledException('API Request Failed: ' + response.getBody());
            }
        } catch (Exception e) {
            Logger.error('API Request Error: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('API Request Error: ' + e.getMessage());
        }
    }

    /**
     * Generates a JWT token using HMAC-SHA256.
     */
    public static String generateJWT(Map<String, String> payload) {
        try {
            Map<String, String> header = new Map<String, String>{
                'alg' => 'HS256',
                'typ' => 'JWT'
            };

            // Adding the default admin email to the payload
            payload.put('user_email', getAdminEmail());
    
            String encodedHeader = base64URLEncode(Blob.valueOf(JSON.serialize(header)));
            String encodedPayload = base64URLEncode(Blob.valueOf(JSON.serialize(payload)));
            
            String signatureInput = encodedHeader + '.' + encodedPayload;
            Blob signature = Crypto.generateMac('HMACSHA256', Blob.valueOf(signatureInput), 
                                              Blob.valueOf(getApiKey()));
            
            String encodedSignature = base64URLEncode(signature);
            return encodedHeader + '.' + encodedPayload + '.' + encodedSignature;
    
        } catch (Exception e) {
            throw new AuraHandledException('JWT Error: ' + e.getMessage());
        }
    }
    
    private static String base64URLEncode(Blob input) {
        String encoded = EncodingUtil.base64Encode(input);
        return encoded.replace('+', '-')
                     .replace('/', '_')
                     .substringBeforeLast('=');
    }
}