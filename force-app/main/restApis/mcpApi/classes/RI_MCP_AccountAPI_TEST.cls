@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCP_AccountAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/accounts/';

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('MCP Account Test');
        acc.VRNA__First_Name__c = 'Alice';
        acc.VRNA__Last_Name__c = 'Walker';
        acc.VRNA__Email__c = 'alice.walker@test.com';
        acc.Phone = '5550002222';
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Policy_Number__c = 'ACCT-POL-001';
        insert policy;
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
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    // ─── GET /accounts/{id} — success ───────────────────────────────────────

    @isTest
    static void testGetAccountById_success() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'MCP Account Test' LIMIT 1];
        setupRestContext(BASE_URI + acc.Id, 'GET');

        Test.startTest();
        RI_MCP_AccountAPI.doGet();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'should return 200 for valid account ID');
    }

    // ─── GET /accounts/{id} — not found ─────────────────────────────────────

    @isTest
    static void testGetAccountById_notFound() {
        // Use a well-formed but non-existent Account ID
        setupRestContext(BASE_URI + '001000000000001AAA', 'GET');

        Test.startTest();
        RI_MCP_AccountAPI.doGet();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode, 'should return 404 when account not found');
    }

    // ─── GET /accounts/ — missing ID (400) ──────────────────────────────────

    @isTest
    static void testGetAccount_missingId() {
        setupRestContext(BASE_URI, 'GET');

        Test.startTest();
        RI_MCP_AccountAPI.doGet();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'should return 400 when ID is missing');
    }

    // ─── GET /accounts/{id}/policies — success ───────────────────────────────

    @isTest
    static void testGetPoliciesForAccount_success() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'MCP Account Test' LIMIT 1];
        setupRestContext(BASE_URI + acc.Id + '/policies', 'GET');

        Test.startTest();
        RI_MCP_AccountAPI.doGet();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'should return 200 when policies found');
    }

    // ─── GET /accounts/{id}/policies — not found ─────────────────────────────

    @isTest
    static void testGetPoliciesForAccount_notFound() {
        setupRestContext(BASE_URI + '001000000000002AAA/policies', 'GET');

        Test.startTest();
        RI_MCP_AccountAPI.doGet();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode, 'should return 404 when no policies found');
    }

    // ─── POST /accounts/search — searchType=phone ────────────────────────────

    @isTest
    static void testPostSearch_byPhone_success() {
        Account acc = [SELECT Phone FROM Account WHERE Name = 'MCP Account Test' LIMIT 1];
        String body = JSON.serialize(new Map<String, String>{ 'searchType' => 'phone', 'phone' => acc.Phone });
        setupPostContext(BASE_URI + 'search', body);

        Test.startTest();
        RI_MCP_AccountAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'should return 200 for phone search');
    }

    // ─── POST /accounts/search — searchType=email ────────────────────────────

    @isTest
    static void testPostSearch_byEmail_success() {
        Account acc = [SELECT VRNA__Email__c FROM Account WHERE Name = 'MCP Account Test' LIMIT 1];
        String body = JSON.serialize(new Map<String, String>{ 'searchType' => 'email', 'email' => acc.VRNA__Email__c });
        setupPostContext(BASE_URI + 'search', body);

        Test.startTest();
        RI_MCP_AccountAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'should return 200 for email search');
    }

    // ─── POST /accounts/search — missing searchType (400) ────────────────────

    @isTest
    static void testPostSearch_missingSearchType() {
        String body = JSON.serialize(new Map<String, String>{ 'phone' => '5550002222' });
        setupPostContext(BASE_URI + 'search', body);

        Test.startTest();
        RI_MCP_AccountAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'should return 400 when searchType is missing');
    }

    // ─── POST /accounts/search — null body (400) ─────────────────────────────

    @isTest
    static void testPostSearch_nullBody() {
        RestRequest req = new RestRequest();
        req.requestURI = BASE_URI + 'search';
        req.httpMethod = 'POST';
        req.requestBody = null;
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        RI_MCP_AccountAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'should return 400 when body is null');
    }

    // ─── POST to wrong path (400) ─────────────────────────────────────────────

    @isTest
    static void testPost_wrongPath() {
        String body = JSON.serialize(new Map<String, String>{ 'searchType' => 'phone', 'phone' => '5550002222' });
        setupPostContext(BASE_URI + 'unknown', body);

        Test.startTest();
        RI_MCP_AccountAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'should return 400 for unsupported POST path');
    }

    // ─── POST /accounts/search — unsupported searchType (400) ────────────────

    @isTest
    static void testPostSearch_unsupportedSearchType() {
        String body = JSON.serialize(new Map<String, String>{ 'searchType' => 'unknown_type' });
        setupPostContext(BASE_URI + 'search', body);

        Test.startTest();
        RI_MCP_AccountAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'should return 400 for unsupported searchType');
    }
}
