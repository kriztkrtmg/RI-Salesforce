/**
 * @description       : Test class for RI_MCP_CancellationPipelineAPI REST endpoint.
 *                      Covers data, count, and counters routing; 400 on blank/malformed body.
 * @author            : MCP Integration
 * @group             : MCP API
 * @last modified on  : 03-23-2026
 **/
@SuppressWarnings('PMD.MethodNamingConventions')
@IsTest
private class RI_MCP_CancellationPipelineAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/pipelines/cancellations';

    // Minimal valid JSON — all DTO fields are optional; empty object satisfies the deserializer
    // and the DTO constructor initialises defaults for every collection/sort field.
    private static final String VALID_BODY = '{"limitSize":10,"offsetSize":0}';
    private static final String MALFORMED_BODY = '{not-valid-json';

    @TestSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('Test Cancellation Account');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Policy_Number__c = 'CAN-001';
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
    static void postCancellations_data_returns200() {
        setupRestContext(BASE_URI, VALID_BODY);

        Test.startTest();
        RI_MCP_CancellationPipelineAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Expected 200 for /cancellations data request');
        System.assertNotEquals(null, RestContext.response.responseBody, 'Response body should not be null');
    }

    // ─── positive: count endpoint ────────────────────────────────────────────

    @IsTest
    static void postCancellations_count_returns200() {
        setupRestContext(BASE_URI + '/count', VALID_BODY);

        Test.startTest();
        RI_MCP_CancellationPipelineAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Expected 200 for /cancellations/count request');
        System.assertNotEquals(null, RestContext.response.responseBody, 'Response body should not be null');
    }

    // ─── positive: counters endpoint ─────────────────────────────────────────

    @IsTest
    static void postCancellations_counters_returns200() {
        setupRestContext(BASE_URI + '/counters', VALID_BODY);

        Test.startTest();
        RI_MCP_CancellationPipelineAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Expected 200 for /cancellations/counters request');
        System.assertNotEquals(null, RestContext.response.responseBody, 'Response body should not be null');
    }

    // ─── negative: empty body ────────────────────────────────────────────────

    @IsTest
    static void postCancellations_emptyBody_returns400() {
        setupRestContext(BASE_URI, null);

        Test.startTest();
        RI_MCP_CancellationPipelineAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Expected 400 when request body is absent');
    }

    // ─── negative: malformed JSON ────────────────────────────────────────────

    @IsTest
    static void postCancellations_malformedJson_returns400() {
        setupRestContext(BASE_URI, MALFORMED_BODY);

        Test.startTest();
        RI_MCP_CancellationPipelineAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Expected 400 for malformed JSON body');
    }
}
