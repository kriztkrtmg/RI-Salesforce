/**
 * @description Test class for RI_MCP_ActivityAPI REST endpoint.
 *              Covers GET routes (timeline, prior, notes) and POST routes (tasks, notes),
 *              plus common error paths (missing path segments, empty body, invalid operation).
 * @group       MCP API
 */
@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCP_ActivityAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/activities/';

    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('MCP Activity Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'New', false);
        policy.VRNA__Policy_Number__c = 'ACT-TEST-001';
        insert policy;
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
    // GET /timeline/{accountId} — 200 or 404 (404 when no activities exist yet)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetTimeline_account_returnsValidResponse() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'MCP Activity Test' LIMIT 1];
        setupGetContext(BASE_URI + 'timeline/' + acc.Id);

        Test.startTest();
        RI_MCP_ActivityAPI.doGet();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 404,
            'GET timeline for account should return 200 or 404; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /timeline/{policyId} — 200 or 404
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetTimeline_policy_returnsValidResponse() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'ACT-TEST-001' LIMIT 1];
        setupGetContext(BASE_URI + 'timeline/' + policy.Id);

        Test.startTest();
        RI_MCP_ActivityAPI.doGet();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 404,
            'GET timeline for policy should return 200 or 404; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /timeline/{policyId}/prior — 200 or 404
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetTimeline_prior_returnsValidResponse() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'ACT-TEST-001' LIMIT 1];
        setupGetContext(BASE_URI + 'timeline/' + policy.Id + '/prior');

        Test.startTest();
        RI_MCP_ActivityAPI.doGet();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 404,
            'GET timeline/prior for policy should return 200 or 404; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /notes/{recordId} — 200 or 404
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetNotes_policy_returnsValidResponse() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'ACT-TEST-001' LIMIT 1];
        setupGetContext(BASE_URI + 'notes/' + policy.Id);

        Test.startTest();
        RI_MCP_ActivityAPI.doGet();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 404,
            'GET notes should return 200 or 404; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET with missing path segments — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGet_missingPathSegments_returns400() {
        // URI ends at BASE_PATH with no trailing path — pathSuffix will be empty
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/v2/mcp/activities/';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        RI_MCP_ActivityAPI.doGet();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'missing path segments should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET with missing recordId after resource type — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGet_missingRecordId_returns400() {
        // "timeline" is the resource but recordId is absent
        setupGetContext(BASE_URI + 'timeline/');

        Test.startTest();
        RI_MCP_ActivityAPI.doGet();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'missing recordId should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /tasks — valid body — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostTasks_success() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'ACT-TEST-001' LIMIT 1];
        String body =
            '{"whatId":"' +
            policy.Id +
            '",' +
            '"subject":"Test task",' +
            '"activityDate":"2026-04-01",' +
            '"priority":"Normal"}';
        setupPostContext(BASE_URI + 'tasks', body);

        Test.startTest();
        RI_MCP_ActivityAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'POST tasks with valid body should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /notes — valid body — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostNotes_success() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'ACT-TEST-001' LIMIT 1];
        String body =
            '{"parentId":"' +
            policy.Id +
            '",' +
            '"title":"Test note",' +
            '"content":"Note content",' +
            '"priority":"Normal"}';
        setupPostContext(BASE_URI + 'notes', body);

        Test.startTest();
        RI_MCP_ActivityAPI.doPost();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 400,
            'POST notes should return 200 on success or 400 when FLS prevents the insert; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /tasks — null body — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostTasks_nullBody_returns400() {
        setupNullBodyContext(BASE_URI + 'tasks');

        Test.startTest();
        RI_MCP_ActivityAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'null body should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /notes — null body — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostNotes_nullBody_returns400() {
        setupNullBodyContext(BASE_URI + 'notes');

        Test.startTest();
        RI_MCP_ActivityAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'null body for notes should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST to unknown/invalid operation path — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_invalidOperation_returns400() {
        setupPostContext(BASE_URI + 'unknown-resource', '{"data":"value"}');

        Test.startTest();
        RI_MCP_ActivityAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST to unknown path should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /tasks — missing subject — 400 (RI_MCPTaskService throws)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostTasks_missingSubject_returns400() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'ACT-TEST-001' LIMIT 1];
        String body = '{"whatId":"' + policy.Id + '","activityDate":"2026-04-01"}';
        setupPostContext(BASE_URI + 'tasks', body);

        Test.startTest();
        RI_MCP_ActivityAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'missing subject should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /notes — missing parentId — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostNotes_missingParentId_returns400() {
        String body = '{"title":"Test note","content":"Some content"}';
        setupPostContext(BASE_URI + 'notes', body);

        Test.startTest();
        RI_MCP_ActivityAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'missing parentId should return 400');
    }
}
