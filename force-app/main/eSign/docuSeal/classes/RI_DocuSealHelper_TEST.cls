/**
 * @description       : Test class for RI_DocuSealHelper
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 06-19-2025
 * @last modified by  : Arijeet
 **/
@isTest
public class RI_DocuSealHelper_TEST {
    @isTest
    static void testGetApiKey() {
        // Setup: Insert a test custom setting record
        RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
            key__c = 'testApiKey',
            adminEmail__c = 'admin@renegadeinsurance.com'
        );
        insert testCred;

        // Test: Retrieve the API key
        String apiKey = RI_DocuSealHelper.getApiKey();

        // Verify: Ensure the API key matches the inserted value
        System.assertEquals('testApiKey', apiKey, 'API key should match the inserted value');
    }

    @isTest
    static void testGetWebhookKey() {
        // Setup: Insert a test custom setting record
        RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
            webhook_key__c = 'testWebhookKey',
            key__c = 'adminKey',
            adminEmail__c = 'admin@renegadeinsurance.com'
        );
        insert testCred;

        // Test: Retrieve the webhook key
        String webhookKey = RI_DocuSealHelper.getWebhookKey();

        // Verify: Ensure the webhook key matches the inserted value
        System.assertEquals('testWebhookKey', webhookKey, 'Webhook key should match the inserted value');
    }

    @isTest
    static void testGetAdminEmail() {
        // Setup: Insert a test custom setting record
        RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
            adminEmail__c = 'admin@example.com',
            key__c = 'adminKey',
            webhook_key__c = '12345'
        );
        insert testCred;

        // Test: Retrieve the admin email
        String adminEmail = RI_DocuSealHelper.getAdminEmail();

        // Verify: Ensure the admin email matches the inserted value
        System.assertEquals('admin@example.com', adminEmail, 'Admin email should match the inserted value');
    }

    @isTest
    static void testPrepareApiRequest() {
        // Setup: Prepare test data
        RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(
            adminEmail__c = 'admin@example.com',
            key__c = 'adminKey',
            webhook_key__c = '12345'
        );
        insert testCred;
        String endpoint = '/submissions';
        String method = 'POST';

        // Test: Prepare the API request
        HttpRequest req = RI_DocuSealHelper.prepareApiRequest(endpoint, method);

        // Verify: Ensure the request is set up correctly
        System.assertEquals('https://api.docuseal.co/submissions', req.getEndpoint(), 'Endpoint should match');
        System.assertEquals('POST', req.getMethod(), 'Method should match');
        System.assertEquals('application/json', req.getHeader('Content-Type'), 'Content-Type should match');
        System.assertEquals('application/json', req.getHeader('Accept'), 'Accept should match');
        System.assertNotEquals(null, req.getHeader('X-Auth-Token'), 'X-Auth-Token should be set'); // Ensure the API key is included
    }

    @isTest
    static void testExecuteApiRequest() {
        // Setup: Prepare a mock HttpRequest
        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://api.docuseal.co/submissions');
        req.setMethod('GET');
        req.setHeader('X-Auth-Token', 'testApiKey');

        // Mock the response
        HttpResponse response = new HttpResponse();
        response.setStatusCode(200);
        response.setBody('{"status":"success"}');

        Test.startTest();

        // Mock the Http class
        Test.setMock(HttpCalloutMock.class, new HttpCalloutMockImpl(response));

        // Test: Execute the API request
        String responseBody = RI_DocuSealHelper.executeApiRequest(req);

        Test.stopTest();

        // Verify: Ensure the response body matches the expected value
        System.assertEquals('{"status":"success"}', responseBody, 'Response should match');
    }

    @isTest
    static void testGenerateJWT() {
        // Setup: Prepare payload for JWT generation
        Map<String, String> payload = new Map<String, String>();
        payload.put('exp', '1234567890');

        // Setup: Insert test credentials for Admin Email and API Key
        RI_DocuSeal_Creds__c testCred = new RI_DocuSeal_Creds__c(key__c = 'testApiKey');
        insert testCred;

        // Test: Generate JWT
        String jwt = RI_DocuSealHelper.generateJWT(payload);

        // Verify: Ensure the JWT contains expected values
        System.assertNotEquals(null, jwt, 'JWT should not be null');
        System.assert(jwt.contains('.'), 'JWT should contain at least one dot'); // A valid JWT should contain 3 parts (header, payload, signature)
    }

    // Utility Mock for HttpCallout
    /**
     * @description Mock implementation of HttpCalloutMock
     */
    class HttpCalloutMockImpl implements HttpCalloutMock {
        private HttpResponse mockResponse;

        /**
         * @description Constructor for HttpCalloutMockImpl
         * @param response The mock response
         */
        public HttpCalloutMockImpl(HttpResponse response) {
            this.mockResponse = response;
        }

        /**
         * @description Respond to the HTTP request
         * @param req The HTTP request
         * @return The mock response
         */
        public HttpResponse respond(HttpRequest req) {
            return mockResponse;
        }
    }
}
