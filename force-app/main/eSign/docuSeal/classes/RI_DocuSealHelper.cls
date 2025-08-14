/**
 * @description       : Centralized configuration and metadata management for DocuSeal integration
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 08-06-2025
 * @last modified by  : Arijeet
 **/
public without sharing class RI_DocuSealHelper {
    // Endpoint Constants
    public static final String SUBMISSIONS_ENDPOINT = '/submissions';
    public static final String HTML_TEMPLATES_ENDPOINT = '/templates/html';
    public static final String PDF_TEMPLATES_ENDPOINT = '/templates/pdf';
    public static final String GET_TEMPLATES_ENDPOINT = '/templates';
    public static final String DOCUSEAL_BASE_URL = 'https://api.docuseal.co';
    public static final String DEFAULT_FOLDER = 'Renegade';
    public static final String TEMPLATE_NAME_DELIMITER = '~';

    /**
     * @description Retrieves the API key securely using Named Credential
     * @return API Key
     * @throws AuraHandledException if user doesn't have access to the DocuSeal credentials object
     */
    public static String getApiKey() {
        if (!Schema.sObjectType.RI_DocuSeal_Creds__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to DocuSeal credentials');
        }
        RI_DocuSeal_Creds__c apiKeySetting = [SELECT key__c FROM RI_DocuSeal_Creds__c LIMIT 1];
        if (apiKeySetting != null) {
            return apiKeySetting.key__c;
        } else {
            throw new AuraHandledException('DocuSeal API Key not found in Custom Setting');
        }
    }

    /**
     * @description Retrieves the API key securely using Named Credential
     * @return API Key
     * @throws AuraHandledException if user doesn't have access to the DocuSeal credentials object
     */
    public static String getWebhookKey() {
        if (!Schema.sObjectType.RI_DocuSeal_Creds__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to DocuSeal credentials');
        }
        RI_DocuSeal_Creds__c apiKeySetting = [SELECT webhook_key__c FROM RI_DocuSeal_Creds__c LIMIT 1];
        if (apiKeySetting != null) {
            return apiKeySetting.webhook_key__c;
        } else {
            throw new AuraHandledException('DocuSeal Webhook Key not found in Custom Setting');
        }
    }

    /**
     * @description Retrieves the Admin Email securely using Named Credential
     * @return Admin Email
     * @throws AuraHandledException if user doesn't have access to the DocuSeal credentials object
     */
    public static String getAdminEmail() {
        if (!Schema.sObjectType.RI_DocuSeal_Creds__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to DocuSeal credentials');
        }
        RI_DocuSeal_Creds__c adminEmailSetting = [SELECT adminEmail__c FROM RI_DocuSeal_Creds__c LIMIT 1];
        if (adminEmailSetting != null) {
            return adminEmailSetting.adminEmail__c;
        } else {
            throw new AuraHandledException('DocuSeal Admin Email not found in Custom Setting');
        }
    }

    /**
     * @description Retrieves field mappings for a specified Salesforce object
     * @param objectApiName The API name of the Salesforce object to get mappings for
     * @return List<RI_Docuseal_Template_Field_Map__c> List of active field mappings containing template field and Salesforce field names
     * @throws AuraHandledException if user doesn't have access to the template field mappings object
     */
    public static List<RI_Docuseal_Template_Field_Map__c> getFieldMappings(String objectApiName) {
        if (!Schema.sObjectType.RI_Docuseal_Template_Field_Map__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to Docuseal template field mappings');
        }
        List<RI_Docuseal_Template_Field_Map__c> fieldMappings = [
            SELECT Template_Field__c, SF_Field_Name__c, Is_Update_Field__c, Is_Insert_Field__c
            FROM RI_Docuseal_Template_Field_Map__c
            WHERE SF_Object_Name__c = :objectApiName AND Is_Active__c = TRUE
        ];

        if (fieldMappings != null && !fieldMappings.isEmpty()) {
            return fieldMappings;
        } else {
            throw new AuraHandledException('DocuSeal template mapping not found in Custom Setting');
        }
    }

    /**
     * @description Prepares standard HTTP request for DocuSeal API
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
     * @description Executes an HTTP request to DocuSeal API
     * @param req Prepared HttpRequest
     * @return API response
     * @throws AuraHandledException if API request fails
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
     * @description Generates a JWT token using HMAC-SHA256.
     * @param payload The payload to be encoded
     * @return String JWT token
     * @throws AuraHandledException if JWT generation fails
     */
    public static String generateJWT(Map<String, String> payload) {
        try {
            Map<String, String> header = new Map<String, String>{ 'alg' => 'HS256', 'typ' => 'JWT' };

            // Adding the default admin email to the payload
            payload.put('user_email', getAdminEmail());

            String encodedHeader = base64URLEncode(Blob.valueOf(JSON.serialize(header)));
            String encodedPayload = base64URLEncode(Blob.valueOf(JSON.serialize(payload)));

            String signatureInput = encodedHeader + '.' + encodedPayload;
            Blob signature = Crypto.generateMac('HMACSHA256', Blob.valueOf(signatureInput), Blob.valueOf(getApiKey()));

            String encodedSignature = base64URLEncode(signature);
            return encodedHeader + '.' + encodedPayload + '.' + encodedSignature;
        } catch (Exception e) {
            throw new AuraHandledException('JWT Error: ' + e.getMessage());
        }
    }

    /**
     * @description Encodes a Blob to Base64URL format (URL-safe Base64)
     * @param input The Blob to be encoded
     * @return String Base64URL encoded string with special characters replaced
     */
    private static String base64URLEncode(Blob input) {
        String encoded = EncodingUtil.base64Encode(input);
        return encoded.replace('+', '-').replace('/', '_').replaceAll('=+$', '');
    }

    /**
     * @description Returns the record ID of the object that the document is linked to
     * @param submissionId The submission ID
     * @return List<Map<String, String>> The list of record IDs and recipient emails
     */
    public static List<Map<String, String>> getLinkedRecordId(String submissionId) {
        try {
            if (!Schema.sObjectType.ESign_Submission__c.isAccessible()) {
                Logger.debug('Insufficient permissions to access ESign_Submission__c');
            }
            List<Map<String, String>> linkedRecordIdList = new List<Map<String, String>>();
            List<ESign_Submission__c> submissions = Database.query(
                'SELECT Linked_Account__c, Linked_Policy__c, Recipient_Email__c ' +
                    'FROM ESign_Submission__c ' +
                    'WHERE Submission_ID__c = :submissionId'
            );

            for (ESign_Submission__c submission : submissions) {
                Map<String, String> linkedRecordIdMap = new Map<String, String>();
                String recordId = submission.Linked_Account__c != null
                    ? submission.Linked_Account__c
                    : submission.Linked_Policy__c;
                String recipientEmail = submission.Recipient_Email__c;
                linkedRecordIdMap.put('recordId', recordId);
                linkedRecordIdMap.put('recipientEmail', recipientEmail);
                linkedRecordIdList.add(linkedRecordIdMap);
            }
            return linkedRecordIdList;
        } catch (Exception e) {
            Logger.error('Error getting linked record ID: ' + e.getMessage());
            return new List<Map<String, String>>(); // Return empty list instead of null
        } finally {
            Logger.saveLog();
        }
    }
}
