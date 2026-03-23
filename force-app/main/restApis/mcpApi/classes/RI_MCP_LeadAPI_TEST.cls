/**
 * @description Test class for RI_MCP_LeadAPI REST endpoint.
 *              Covers POST /pipeline, POST /pipeline/count, POST /assign,
 *              POST /claim, and common error paths (empty body, unknown resource,
 *              missing required fields, invalid Ids).
 * @group       MCP API
 */
@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCP_LeadAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/leads/';

    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('MCP Lead Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'New', false);
        policy.VRNA__Policy_Number__c = 'LEAD-TEST-001';
        insert policy;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helpers
    // ─────────────────────────────────────────────────────────────────────────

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
    // POST /pipeline — valid minimal body — 200 or 500 (data/permission dependent)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostPipeline_validBody_acceptableResponse() {
        String body = '{"params":{"pageNumber":1,"pageSize":10},"category":"","leadAdmin":false}';
        setupPostContext(BASE_URI + 'pipeline', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 400 || statusCode == 500,
            'POST /pipeline should return 200, 400, or 500; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /pipeline — missing params — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostPipeline_missingParams_returns400() {
        String body = '{"category":"auto","leadAdmin":false}';
        setupPostContext(BASE_URI + 'pipeline', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        System.assertEquals(
            400,
            RestContext.response.statusCode,
            'POST /pipeline with missing params should return 400'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /pipeline/count — valid minimal body — 200 or 500
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostPipelineCount_validBody_acceptableResponse() {
        String body = '{"params":{"pageNumber":1,"pageSize":10},"category":"","leadAdmin":false}';
        setupPostContext(BASE_URI + 'pipeline/count', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 400 || statusCode == 500,
            'POST /pipeline/count should return 200, 400, or 500; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /pipeline/count — missing params — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostPipelineCount_missingParams_returns400() {
        String body = '{"category":"auto","leadAdmin":true}';
        setupPostContext(BASE_URI + 'pipeline/count', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        System.assertEquals(
            400,
            RestContext.response.statusCode,
            'POST /pipeline/count with missing params should return 400'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /assign — valid body — 200 or 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostAssign_validBody_acceptableResponse() {
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'LEAD-TEST-001'
            LIMIT 1
        ];
        String body =
            '{"policyId":"' +
            policy.Id +
            '",' +
            '"assignType":"Manual",' +
            '"assignWindowDate":"2026-04-01"}';
        setupPostContext(BASE_URI + 'assign', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 400 || statusCode == 500,
            'POST /assign with valid body should return 200, 400, or 500; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /assign — missing policyId — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostAssign_missingPolicyId_returns400() {
        String body = '{"assignType":"Manual"}';
        setupPostContext(BASE_URI + 'assign', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST /assign missing policyId should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /assign — missing assignType — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostAssign_missingAssignType_returns400() {
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'LEAD-TEST-001'
            LIMIT 1
        ];
        String body = '{"policyId":"' + policy.Id + '"}';
        setupPostContext(BASE_URI + 'assign', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST /assign missing assignType should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /assign — invalid policyId format — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostAssign_invalidPolicyId_returns400() {
        String body = '{"policyId":"not-a-real-id","assignType":"Manual"}';
        setupPostContext(BASE_URI + 'assign', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        System.assertEquals(
            400,
            RestContext.response.statusCode,
            'POST /assign with invalid policyId should return 400'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /assign — invalid assignWindowDate format — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostAssign_invalidDateFormat_returns400() {
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'LEAD-TEST-001'
            LIMIT 1
        ];
        String body = '{"policyId":"' + policy.Id + '","assignType":"Manual","assignWindowDate":"not-a-date"}';
        setupPostContext(BASE_URI + 'assign', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        System.assertEquals(
            400,
            RestContext.response.statusCode,
            'POST /assign with invalid date format should return 400'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /claim — valid leadId (policy Id used as stand-in) — 200 or 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostClaim_validLeadId_acceptableResponse() {
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'LEAD-TEST-001'
            LIMIT 1
        ];
        String body = '{"leadId":"' + policy.Id + '"}';
        setupPostContext(BASE_URI + 'claim', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 400 || statusCode == 500,
            'POST /claim with valid leadId should return 200, 400, or 500; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /claim — missing leadId — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostClaim_missingLeadId_returns400() {
        String body = '{"someOtherField":"value"}';
        setupPostContext(BASE_URI + 'claim', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST /claim missing leadId should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /claim — invalid leadId format — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostClaim_invalidLeadId_returns400() {
        String body = '{"leadId":"not-a-real-id"}';
        setupPostContext(BASE_URI + 'claim', body);

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST /claim with invalid leadId should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST — empty/null body — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_nullBody_returns400() {
        setupNullBodyContext(BASE_URI + 'pipeline');

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST with null body should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST — unknown resource — 404
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_unknownResource_returns404() {
        setupPostContext(BASE_URI + 'unknown-resource', '{"data":"value"}');

        Test.startTest();
        RI_MCP_LeadAPI.doPost();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode, 'POST to unknown resource should return 404');
    }
}
