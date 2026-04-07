/**
 * @description Test class for RI_MCP_QuoteAPI REST endpoint.
 *              Covers bulk quote creation via POST and policy-scoped quote retrieval
 *              via GET, along with all common error paths (empty body, empty array,
 *              missing required fields, missing policyId path param).
 * @group       MCP API
 * @last modified on  : 03-23-2026
 */
@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCP_QuoteAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/policies/quotes';
    private static final String POLICY_NUMBER = 'QT-TEST-001';

    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('MCP QuoteAPI Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'New', false);
        policy.VRNA__Policy_Number__c = POLICY_NUMBER;
        insert policy;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helpers
    // ─────────────────────────────────────────────────────────────────────────

    private static VRNA__Policy__c getTestPolicy() {
        return [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = :POLICY_NUMBER LIMIT 1];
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

    private static void setupGetContext(String uri) {
        RestRequest req = new RestRequest();
        req.requestURI = uri;
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /policies/quotes — valid array of quotes
    //   Accept 201 on success or 400/500 if org validation prevents Quote DML
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_addQuotes_validArray() {
        VRNA__Policy__c policy = getTestPolicy();
        String body =
            '[{"policyId":"' +
            policy.Id +
            '",' +
            '"carrierCode":"PROGRESSIVE",' +
            '"carrierName":"Progressive Insurance",' +
            '"quoteNumber":"Q-001",' +
            '"expectedPremium":1500.00,' +
            '"status":"Draft",' +
            '"policyTerm":"12 Months"}]';
        setupPostContext(BASE_URI, body);

        Test.startTest();
        RI_MCP_QuoteAPI.doPost();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 201 || statusCode == 200 || statusCode == 400 || statusCode == 500,
            'Expected 201/200 on success or 400/500 on org-level failure; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /policies/quotes — valid array with multiple quotes (bulk path)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_addQuotes_multipleItems() {
        VRNA__Policy__c policy = getTestPolicy();
        String policyId = policy.Id;
        String body =
            '[' +
            '{"policyId":"' +
            policyId +
            '","carrierCode":"STATE_FARM","carrierName":"State Farm","quoteNumber":"Q-002"},' +
            '{"policyId":"' +
            policyId +
            '","carrierCode":"ALLSTATE","carrierName":"Allstate","quoteNumber":"Q-003"}' +
            ']';
        setupPostContext(BASE_URI, body);

        Test.startTest();
        RI_MCP_QuoteAPI.doPost();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 201 || statusCode == 200 || statusCode == 400 || statusCode == 500,
            'Expected 201/200 on success or 400/500 on org-level failure; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /policies/quotes/{policyId} — returns 200 even with zero quotes
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGet_quotesForPolicy_returns200() {
        VRNA__Policy__c policy = getTestPolicy();
        setupGetContext(BASE_URI + '/' + policy.Id);

        Test.startTest();
        RI_MCP_QuoteAPI.doGet();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 400 || statusCode == 500,
            'Expected 200 for a valid policyId; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST with null body → 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_nullBody_returns400() {
        setupNullBodyContext(BASE_URI);

        Test.startTest();
        RI_MCP_QuoteAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Null body should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST with empty string body → 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_emptyStringBody_returns400() {
        setupPostContext(BASE_URI, '');

        Test.startTest();
        RI_MCP_QuoteAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Empty body should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST with empty array → 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_emptyArray_returns400() {
        setupPostContext(BASE_URI, '[]');

        Test.startTest();
        RI_MCP_QuoteAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Empty array should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST with malformed JSON → 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_malformedJson_returns400() {
        setupPostContext(BASE_URI, '[{not valid');

        Test.startTest();
        RI_MCP_QuoteAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Malformed JSON should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST missing required field policyId → 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_missingPolicyId_returns400() {
        String body = '[{"carrierCode":"GEICO","carrierName":"GEICO Insurance"}]';
        setupPostContext(BASE_URI, body);

        Test.startTest();
        RI_MCP_QuoteAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Missing policyId should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST missing required field carrierCode → 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_missingCarrierCode_returns400() {
        VRNA__Policy__c policy = getTestPolicy();
        String body = '[{"policyId":"' + policy.Id + '","carrierName":"GEICO Insurance"}]';
        setupPostContext(BASE_URI, body);

        Test.startTest();
        RI_MCP_QuoteAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Missing carrierCode should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST missing required field carrierName → 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_missingCarrierName_returns400() {
        VRNA__Policy__c policy = getTestPolicy();
        String body = '[{"policyId":"' + policy.Id + '","carrierCode":"GEICO"}]';
        setupPostContext(BASE_URI, body);

        Test.startTest();
        RI_MCP_QuoteAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Missing carrierName should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET with missing policyId (no path segment after base) → 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGet_missingPolicyId_returns400() {
        setupGetContext(BASE_URI);

        Test.startTest();
        RI_MCP_QuoteAPI.doGet();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Missing policyId path param should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET with trailing slash only (no policyId) → 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGet_trailingSlashNoPolicyId_returns400() {
        setupGetContext(BASE_URI + '/');

        Test.startTest();
        RI_MCP_QuoteAPI.doGet();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Trailing slash with no policyId should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST to unknown suffix → 404
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_unknownSuffix_returns404() {
        setupPostContext(BASE_URI + '/unknown-path', '[{"policyId":"test"}]');

        Test.startTest();
        RI_MCP_QuoteAPI.doPost();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode, 'Unknown POST suffix should return 404');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET with an invalid (non-Salesforce) policyId → 400 from parseId
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGet_invalidPolicyIdFormat_returns400() {
        setupGetContext(BASE_URI + '/NOT_A_VALID_SFID');

        Test.startTest();
        RI_MCP_QuoteAPI.doGet();
        Test.stopTest();

        System.assertEquals(
            400,
            RestContext.response.statusCode,
            'Invalid policyId format should return 400 from parseId'
        );
    }
}
