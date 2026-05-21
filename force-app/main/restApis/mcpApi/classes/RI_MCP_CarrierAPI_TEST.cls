/**
 * @description Test class for RI_MCP_CarrierAPI REST endpoint.
 *              Covers GET /library (Carrier_Attribute__c backed, with and without filters),
 *              GET /appointments, GET /appointments/states, and unknown-resource error path.
 * @group       MCP API
 */
@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCP_CarrierAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/carriers/';

    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    static void setup() {
        Account carrierAcc = RI_TestUtility.createAccount('MCP Carrier Test');
        carrierAcc.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Carrier_Broker_Billing_Company')
            .getRecordTypeId();
        carrierAcc.VRNA__Billing_Company__c = true;
        carrierAcc.Agent_Visibility__c = true;
        carrierAcc.Carrier_Portal_URL__c = 'https://example.test/portal';
        insert carrierAcc;

        Carrier_Attribute__c ca = new Carrier_Attribute__c(
            Carrier__c = carrierAcc.Id,
            State__c = 'TX',
            Appointed_LOBs__c = 'Homeowners',
            Rater_Available__c = true,
            Appointment_Status__c = 'Active',
            Source__c = 'Renegade'
        );
        insert ca;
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

    private static void setupGetContextWithParams(String uri, Map<String, String> params) {
        RestRequest req = new RestRequest();
        req.requestURI = uri;
        req.httpMethod = 'GET';
        for (String key : params.keySet()) {
            req.params.put(key, params.get(key));
        }
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /library — no filters — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetLibrary_noFilters_returns200() {
        setupGetContext(BASE_URI + 'library');

        Test.startTest();
        RI_MCP_CarrierAPI.doGet();
        Test.stopTest();

        System.assertEquals(
            200,
            RestContext.response.statusCode,
            'GET /library with no filters should return 200; actual=' + RestContext.response.statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /library — state filter — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetLibrary_stateFilter_returns200() {
        Map<String, String> params = new Map<String, String>{ 'states' => 'TX' };
        setupGetContextWithParams(BASE_URI + 'library', params);

        Test.startTest();
        RI_MCP_CarrierAPI.doGet();
        Test.stopTest();

        System.assertEquals(
            200,
            RestContext.response.statusCode,
            'GET /library with state filter should return 200; actual=' + RestContext.response.statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /library — multiple filters — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetLibrary_multipleFilters_returns200() {
        Map<String, String> params = new Map<String, String>{
            'states' => 'TX',
            'lobs' => 'HOME',
            'carrierName' => 'MCP Carrier Test',
            'raterAvailabilities' => 'Yes'
        };
        setupGetContextWithParams(BASE_URI + 'library', params);

        Test.startTest();
        RI_MCP_CarrierAPI.doGet();
        Test.stopTest();

        System.assertEquals(
            200,
            RestContext.response.statusCode,
            'GET /library with multiple filters should return 200'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /appointments — no filters — 200 or 400 (AuraHandledException possible)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetAppointments_noFilters_acceptableResponse() {
        setupGetContext(BASE_URI + 'appointments');

        Test.startTest();
        RI_MCP_CarrierAPI.doGet();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 400,
            'GET /appointments with no filters should return 200 or 400; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /appointments — with state and carrier filters — 200 or 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetAppointments_withFilters_acceptableResponse() {
        Map<String, String> params = new Map<String, String>{ 'state' => 'TX', 'carrier' => 'Safeco' };
        setupGetContextWithParams(BASE_URI + 'appointments', params);

        Test.startTest();
        RI_MCP_CarrierAPI.doGet();
        Test.stopTest();

        Integer statusCode = RestContext.response.statusCode;
        System.assertEquals(
            true,
            statusCode == 200 || statusCode == 400,
            'GET /appointments with filters should return 200 or 400; actual=' + statusCode
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET /appointments/states — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGetAppointmentStates_returns200() {
        setupGetContext(BASE_URI + 'appointments/states');

        Test.startTest();
        RI_MCP_CarrierAPI.doGet();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'GET /appointments/states should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET — no resource segment — 404
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGet_noResource_returns404() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/v2/mcp/carriers/';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        RI_MCP_CarrierAPI.doGet();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode, 'GET with no resource segment should return 404');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET — unknown resource — 404
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testGet_unknownResource_returns404() {
        setupGetContext(BASE_URI + 'unknown-resource');

        Test.startTest();
        RI_MCP_CarrierAPI.doGet();
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode, 'GET unknown resource should return 404');
    }
}
