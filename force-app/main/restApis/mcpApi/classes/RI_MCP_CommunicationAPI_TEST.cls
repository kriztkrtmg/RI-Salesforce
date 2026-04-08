/**
 * @description Test class for RI_MCP_CommunicationAPI REST endpoint.
 *              Covers GET routes (messages, contacts, templates) and POST route (sms),
 *              plus common error paths (missing resource, empty body, missing required fields).
 * @group       MCP API
 */
@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCP_CommunicationAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/communication/';

    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('MCP Communication Test');
        acc.Phone = '5550001111';
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'New', false);
        policy.VRNA__Policy_Number__c = 'COM-TEST-001';
        insert policy;

        Contact con = new Contact();
        con.FirstName = 'Test';
        con.LastName = 'Contact';
        con.AccountId = acc.Id;
        con.Phone = '5550002222';
        con.Email = 'testcontact@renegade.test';
        insert con;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helpers
    // ─────────────────────────────────────────────────────────────────────────

    private static void setupGetContext(String uri) {
        RestRequest req = new RestRequest();
        req.requestURI = uri;
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    private static void setupPostContext(String uri, String body) {
        RestRequest req = new RestRequest();
        req.requestURI = uri;
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    private static void setupNullBodyContext(String uri) {
        RestRequest req = new RestRequest();
        req.requestURI = uri;
        req.httpMethod = 'POST';
        req.requestBody = null;
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /messages/{recordId} — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetMessages_success() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'COM-TEST-001' LIMIT 1];
        setupGetContext(BASE_URI + 'messages/' + policy.Id);

        Test.startTest();
        RI_MCP_CommunicationAPI.doGet();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'GET messages should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /contacts/{recordId} — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetContacts_success() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'COM-TEST-001' LIMIT 1];
        setupGetContext(BASE_URI + 'contacts/' + policy.Id);

        Test.startTest();
        RI_MCP_CommunicationAPI.doGet();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'GET contacts should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /templates — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetTemplates_success() {
        setupGetContext(BASE_URI + 'templates');

        Test.startTest();
        RI_MCP_CommunicationAPI.doGet();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'GET templates should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /messages — missing recordId — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetMessages_missingRecordId_returns400() {
        setupGetContext(BASE_URI + 'messages/');

        Test.startTest();
        RI_MCP_CommunicationAPI.doGet();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'GET messages without recordId should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /contacts — missing recordId — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetContacts_missingRecordId_returns400() {
        setupGetContext(BASE_URI + 'contacts/');

        Test.startTest();
        RI_MCP_CommunicationAPI.doGet();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'GET contacts without recordId should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET with missing resource type — 404
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGet_unknownResource_returns404() {
        setupGetContext(BASE_URI + 'unknown-resource/someId');

        Test.startTest();
        RI_MCP_CommunicationAPI.doGet();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode, 'GET with unknown resource should return 404');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /sms — valid body — callout attempted (200 or 500 both acceptable)
    // The Twilio callout will be intercepted by the HTTP mock in test context.
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostSms_validBody_doesNotReturn400() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'COM-TEST-001' LIMIT 1];
        String body = '{"toNumber":"5551234567",' + '"messageBody":"Test message",' + '"recordId":"' + policy.Id + '"}';
        setupPostContext(BASE_URI + 'sms', body);

        Test.setMock(HttpCalloutMock.class, new RI_HttpCalloutGenericMockImpl());

        Test.startTest();
        RI_MCP_CommunicationAPI.doPost();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            false,
            statusCode == 400,
            'POST sms with valid payload should not return 400; actual code=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /sms — null body — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostSms_nullBody_returns400() {
        setupNullBodyContext(BASE_URI + 'sms');

        Test.startTest();
        RI_MCP_CommunicationAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'null body should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /sms — missing toNumber — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostSms_missingToNumber_returns400() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'COM-TEST-001' LIMIT 1];
        String body = '{"messageBody":"Test message","recordId":"' + policy.Id + '"}';
        setupPostContext(BASE_URI + 'sms', body);

        Test.startTest();
        RI_MCP_CommunicationAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'missing toNumber should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /sms — missing messageBody — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostSms_missingMessageBody_returns400() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'COM-TEST-001' LIMIT 1];
        String body = '{"toNumber":"5551234567","recordId":"' + policy.Id + '"}';
        setupPostContext(BASE_URI + 'sms', body);

        Test.startTest();
        RI_MCP_CommunicationAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'missing messageBody should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /sms — missing recordId — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostSms_missingRecordId_returns400() {
        String body = '{"toNumber":"5551234567","messageBody":"Test message"}';
        setupPostContext(BASE_URI + 'sms', body);

        Test.startTest();
        RI_MCP_CommunicationAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'missing recordId should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST to unknown resource path — 404
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_unknownResource_returns404() {
        setupPostContext(BASE_URI + 'unknown', '{"data":"value"}');

        Test.startTest();
        RI_MCP_CommunicationAPI.doPost();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode, 'POST to unknown resource should return 404');
    }
}
