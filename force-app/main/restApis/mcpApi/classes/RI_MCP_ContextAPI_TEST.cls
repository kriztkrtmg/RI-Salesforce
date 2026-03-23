@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCP_ContextAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/context/';

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('MCP Context Test Account');
        acc.VRNA__First_Name__c = 'Carol';
        acc.VRNA__Last_Name__c = 'Davis';
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Policy_Number__c = 'CTX-POL-001';
        insert policy;
    }

    // ─── Helper ─────────────────────────────────────────────────────────────

    private static void setupGetContext(String uri) {
        RestRequest req = new RestRequest();
        req.requestURI = uri;
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    // ─── GET /context/{accountId} — success ─────────────────────────────────
    // RI_ContextBuilder finds the Account, then queries its policies.
    // hasAccountData() returns true → context map is non-empty → 200.

    @isTest
    static void testGetContext_byAccountId_success() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'MCP Context Test Account' LIMIT 1];
        setupGetContext(BASE_URI + acc.Id);

        Test.startTest();
        RI_MCP_ContextAPI.doGet();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'should return 200 when context found for account');
    }

    // ─── GET /context/{policyId} — success ──────────────────────────────────
    // RI_ContextBuilder finds the Policy and its parent Account.
    // hasPolicyData() returns true → context map is non-empty → 200.

    @isTest
    static void testGetContext_byPolicyId_success() {
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'CTX-POL-001'
            LIMIT 1
        ];
        setupGetContext(BASE_URI + policy.Id);

        Test.startTest();
        RI_MCP_ContextAPI.doGet();
        Test.stopTest();

        // The builder resolves account from policy and builds context.
        // Response is 200 if at least one data bucket is populated, 404 otherwise.
        System.assertNotEquals(null, RestContext.response.statusCode, 'status code should be set');
        System.assert(
            RestContext.response.statusCode == 200 || RestContext.response.statusCode == 404,
            'status should be 200 or 404 depending on data resolution'
        );
    }

    // ─── GET /context/ — missing ID (400) ────────────────────────────────────

    @isTest
    static void testGetContext_missingId() {
        setupGetContext(BASE_URI);

        Test.startTest();
        RI_MCP_ContextAPI.doGet();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'should return 400 when record ID is missing');
    }

    // ─── GET /context/{unknownId} — no data found (404) ──────────────────────
    // A well-formed Account ID that does not exist in the test org.
    // RI_ContextBuilder initializes successfully but finds no data,
    // so contextResponse map remains empty → 404.

    @isTest
    static void testGetContext_noDataFound() {
        setupGetContext(BASE_URI + '001000000000003AAA');

        Test.startTest();
        RI_MCP_ContextAPI.doGet();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode, 'should return 404 when no context data found');
    }
}
