/**
 * @description Test class for RI_MCP_ReceptionistAPI REST endpoint.
 *              Covers POST /lookup with phone only, phone + policyNumber,
 *              phone + name, missing phone, empty body, and unsupported path.
 * @group       MCP API
 */
@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCP_ReceptionistAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/receptionist/';

    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('Receptionist Test');
        acc.Phone = '5559001234';
        acc.VRNA__Email__c = 'receptionist@test.com';
        acc.VRNA__First_Name__c = 'Jane';
        acc.VRNA__Last_Name__c = 'Smith';
        acc.BillingPostalCode = '30301';
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Policy_Number__c = 'REC-TEST-001';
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
    // POST /lookup — phone only — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_phoneOnly_returns200() {
        String body = '{"phone":"5559001234"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'POST /lookup with phone only should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — phone + policyNumber — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_phoneAndPolicyNumber_returns200() {
        String body = '{"phone":"5559001234","policyNumber":"REC-TEST-001"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(
            200,
            RestContext.response.statusCode,
            'POST /lookup with phone + policyNumber should return 200'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — phone + first and last name — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_phoneAndName_returns200() {
        String body = '{"phone":"5559001234","firstName":"Jane","lastName":"Smith"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'POST /lookup with phone + name should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — phone + email — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_phoneAndEmail_returns200() {
        String body = '{"phone":"5559001234","email":"receptionist@test.com"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'POST /lookup with phone + email should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — phone + zipCode disambiguation — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_phoneAndZipCode_returns200() {
        String body = '{"phone":"5559001234","zipCode":"30301"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(
            200,
            RestContext.response.statusCode,
            'POST /lookup with phone + zipCode should return 200'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — missing phone field — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_missingPhone_returns400() {
        String body = '{"firstName":"Jane","lastName":"Smith"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST /lookup with missing phone should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — null body — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_nullBody_returns400() {
        setupNullBodyContext(BASE_URI + 'lookup');

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST /lookup with null body should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST — unsupported path — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_unsupportedPath_returns400() {
        String body = '{"phone":"5559001234"}';
        setupPostContext(BASE_URI + 'search', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST to unsupported path should return 400');
    }
}
