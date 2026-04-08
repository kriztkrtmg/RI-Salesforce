/**
 * @description       : Test class for RI_MCP_RenewalPipelineAPI REST endpoint.
 *                      Covers data, count, and counters routing; 400 on blank/malformed body.
 * @author            : MCP Integration
 * @group             : MCP API
 * @last modified on  : 03-23-2026
 **/
@SuppressWarnings('PMD.MethodNamingConventions')
@IsTest
private class RI_MCP_RenewalPipelineAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/pipelines/renewals';

    // Minimal valid JSON — all DTO fields are optional; empty object satisfies the deserializer
    // and the DTO constructor initialises defaults for every collection/sort field.
    private static final String VALID_BODY = '{"limitSize":10,"offsetSize":0}';
    private static final String MALFORMED_BODY = '{not-valid-json';

    @TestSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('Test Renewal Account');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Policy_Number__c = 'RNW-001';
        insert policy;
    }

    // ─── helpers ────────────────────────────────────────────────────────────────

    private static void setupRestContext(String uri, String body) {
        RestRequest req = new RestRequest();
        req.requestURI = uri;
        req.httpMethod = 'POST';
        if (body != null) {
            req.requestBody = Blob.valueOf(body);
        }
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    // ─── positive: data endpoint ─────────────────────────────────────────────

    @IsTest
    static void postRenewals_data_returns200() {
        setupRestContext(BASE_URI, VALID_BODY);

        Test.startTest();
        RI_MCP_RenewalPipelineAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Expected 200 for /renewals data request');
        System.assertNotEquals(null, RestContext.response.responseBody, 'Response body should not be null');
    }

    // ─── positive: count endpoint ────────────────────────────────────────────

    @IsTest
    static void postRenewals_count_returns200() {
        setupRestContext(BASE_URI + '/count', VALID_BODY);

        Test.startTest();
        RI_MCP_RenewalPipelineAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Expected 200 for /renewals/count request');
        System.assertNotEquals(null, RestContext.response.responseBody, 'Response body should not be null');
    }

    // ─── positive: counters endpoint ─────────────────────────────────────────

    @IsTest
    static void postRenewals_counters_returns200() {
        setupRestContext(BASE_URI + '/counters', VALID_BODY);

        Test.startTest();
        RI_MCP_RenewalPipelineAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Expected 200 for /renewals/counters request');
        System.assertNotEquals(null, RestContext.response.responseBody, 'Response body should not be null');
    }

    // ─── negative: empty body ────────────────────────────────────────────────

    @IsTest
    static void postRenewals_emptyBody_returns400() {
        setupRestContext(BASE_URI, null);

        Test.startTest();
        RI_MCP_RenewalPipelineAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Expected 400 when request body is absent');
    }

    // ─── negative: malformed JSON ────────────────────────────────────────────

    @IsTest
    static void postRenewals_malformedJson_returns400() {
        setupRestContext(BASE_URI, MALFORMED_BODY);

        Test.startTest();
        RI_MCP_RenewalPipelineAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Expected 400 for malformed JSON body');
    }
}
