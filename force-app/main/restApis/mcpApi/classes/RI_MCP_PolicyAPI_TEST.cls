@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCP_PolicyAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/policies/';

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('MCP Policy Test Account');
        acc.VRNA__First_Name__c = 'Bob';
        acc.VRNA__Last_Name__c = 'Jones';
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Policy_Number__c = 'POL-MCP-001';
        insert policy;

        VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
            VRNA__Vehicle_VINIdentifier__c = '2T1BURHE0JC012345',
            VRNA__Policy__c = policy.Id
        );
        insert vehicle;
    }

    // ─── Helper ─────────────────────────────────────────────────────────────

    private static void setupRestContext(String uri, String method) {
        RestRequest req = new RestRequest();
        req.requestURI = uri;
        req.httpMethod = method;
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    private static void setupPostContext(String uri, String body) {
        RestRequest req = new RestRequest();
        req.requestURI = uri;
        req.httpMethod = 'POST';
        req.requestBody = (body != null) ? Blob.valueOf(body) : null;
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    // ─── GET /policies/{id} — success ───────────────────────────────────────

    @isTest
    static void testGetPolicyById_success() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'POL-MCP-001' LIMIT 1];
        setupRestContext(BASE_URI + policy.Id, 'GET');

        Test.startTest();
        RI_MCP_PolicyAPI.doGet();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'should return 200 for valid policy ID');
    }

    // ─── GET /policies/{id} — not found ─────────────────────────────────────

    @isTest
    static void testGetPolicyById_notFound() {
        // Well-formed VRNA__Policy__c Id that does not exist
        setupRestContext(BASE_URI + 'a0B000000000001AAA', 'GET');

        Test.startTest();
        RI_MCP_PolicyAPI.doGet();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode, 'should return 404 when policy not found');
    }

    // ─── GET /policies/ — missing ID (400) ──────────────────────────────────

    @isTest
    static void testGetPolicy_missingId() {
        setupRestContext(BASE_URI, 'GET');

        Test.startTest();
        RI_MCP_PolicyAPI.doGet();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'should return 400 when ID is missing');
    }

    // ─── POST /policies/search — searchType=policy_number ────────────────────

    @isTest
    static void testPostSearch_byPolicyNumber_success() {
        String body = JSON.serialize(
            new Map<String, String>{ 'searchType' => 'policy_number', 'policyNumber' => 'POL-MCP-001' }
        );
        setupPostContext(BASE_URI + 'search', body);

        Test.startTest();
        RI_MCP_PolicyAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'should return 200 for policy_number search');
    }

    // ─── POST /policies/search — searchType=vin ──────────────────────────────

    @isTest
    static void testPostSearch_byVIN_success() {
        String body = JSON.serialize(new Map<String, String>{ 'searchType' => 'vin', 'vin' => '2T1BURHE0JC012345' });
        setupPostContext(BASE_URI + 'search', body);

        Test.startTest();
        RI_MCP_PolicyAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'should return 200 for vin search');
    }

    // ─── POST /policies/search — missing body (400) ───────────────────────────

    @isTest
    static void testPostSearch_missingBody() {
        RestRequest req = new RestRequest();
        req.requestURI = BASE_URI + 'search';
        req.httpMethod = 'POST';
        req.requestBody = null;
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        RI_MCP_PolicyAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'should return 400 when body is null');
    }

    // ─── POST /policies/search — missing searchType (400) ────────────────────

    @isTest
    static void testPostSearch_missingSearchType() {
        String body = JSON.serialize(new Map<String, String>{ 'policyNumber' => 'POL-MCP-001' });
        setupPostContext(BASE_URI + 'search', body);

        Test.startTest();
        RI_MCP_PolicyAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'should return 400 when searchType is missing');
    }

    // ─── POST to wrong path (400) ─────────────────────────────────────────────

    @isTest
    static void testPost_wrongPath() {
        String body = JSON.serialize(
            new Map<String, String>{ 'searchType' => 'policy_number', 'policyNumber' => 'POL-MCP-001' }
        );
        setupPostContext(BASE_URI + 'unknown', body);

        Test.startTest();
        RI_MCP_PolicyAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'should return 400 for unsupported POST path');
    }

    // ─── POST /policies/search — unsupported searchType (400) ────────────────

    @isTest
    static void testPostSearch_unsupportedSearchType() {
        String body = JSON.serialize(new Map<String, String>{ 'searchType' => 'fax_number' });
        setupPostContext(BASE_URI + 'search', body);

        Test.startTest();
        RI_MCP_PolicyAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'should return 400 for unsupported searchType');
    }
}
