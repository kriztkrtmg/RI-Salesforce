/**
 * @description Test class for RI_MarketAccessController
 * @author Saurav Upreti
 * @date 2025
 */
@IsTest
private class RI_MarketAccessController_TEST {
    private static final String CARRIERS_PATH = '/api/v1/market-access/carriers';
    private static final String INVALID_PATH = '/api/v1/market-access/invalid';

    /**
     * @description Gets the test user from setup
     * @return User The test user
     */
    private static User getTestUser() {
        return RI_MarketAccessTestDataFactory.getTestUser();
    }

    /**
     * @description Creates and executes a REST request for testing
     * @param params Map of query parameters
     * @param requestURI The request URI (defaults to CARRIERS_PATH)
     * @return RestResponse The response from the API call
     */
    private static RestResponse executeRequest(Map<String, String> params, String requestURI) {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = getRequestURI(requestURI);
        req.httpMethod = 'GET';
        addParamsToRequest(req, params);
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        RI_MarketAccessController.handleGet();
        Test.stopTest();
        
        return res;
    }

    /**
     * @description Gets request URI, defaulting to CARRIERS_PATH if null
     * @param requestURI The request URI
     * @return String The request URI to use
     */
    private static String getRequestURI(String requestURI) {
        return requestURI != null ? requestURI : CARRIERS_PATH;
    }

    /**
     * @description Adds parameters to request if provided
     * @param req The REST request
     * @param params Map of parameters
     */
    private static void addParamsToRequest(RestRequest req, Map<String, String> params) {
        if (params == null) {
            return;
        }
        for (String key : params.keySet()) {
            req.params.put(key, params.get(key));
        }
    }

    /**
     * @description Creates and executes a REST request for testing (overload with default URI)
     * @param params Map of query parameters
     * @return RestResponse The response from the API call
     */
    private static RestResponse executeRequest(Map<String, String> params) {
        return executeRequest(params, CARRIERS_PATH);
    }

    /**
     * @description Asserts successful response with carriers
     * @param res The REST response
     * @param expectedCarrierCount Minimum expected carrier count
     */
    private static void assertSuccessfulResponse(RestResponse res, Integer expectedCarrierCount) {
        System.assertEquals(200, res.statusCode, 'Status code should be 200');
        List<Object> carriers = getCarriersFromResponse(res);
        System.assert(carriers.size() >= expectedCarrierCount, 'Should return at least ' + expectedCarrierCount + ' carrier(s)');
    }

    /**
     * @description Gets carrier data from response for additional assertions
     * @param res The REST response
     * @return List of carrier objects from the response
     */
    private static List<Object> getCarriersFromResponse(RestResponse res) {
        Map<String, Object> responseMap = parseResponseBody(res);
        Map<String, Object> data = (Map<String, Object>) responseMap.get('data');
        return (List<Object>) data.get('carriers');
    }

    /**
     * @description Parses response body to map
     * @param res The REST response
     * @return Map of parsed response
     */
    private static Map<String, Object> parseResponseBody(RestResponse res) {
        String responseBody = res.responseBody.toString();
        return (Map<String, Object>) JSON.deserializeUntyped(responseBody);
    }

    /**
     * @description Asserts response status code
     * @param res The REST response
     * @param expectedCode Expected status code
     */
    private static void assertStatusCode(RestResponse res, Integer expectedCode) {
        System.assertEquals(expectedCode, res.statusCode, 'Status code should be ' + expectedCode);
    }

    /**
     * @description Asserts carrier has required field
     * @param carrier Carrier map
     * @param fieldName Field name to check
     */
    private static void assertCarrierHasField(Map<String, Object> carrier, String fieldName) {
        System.assert(carrier.containsKey(fieldName), 'Carrier should have ' + fieldName);
    }

    /**
     * @description Setup test data for all test methods
     */
    @TestSetup
    static void setupTestData() {
        RI_MarketAccessTestDataFactory.createTestData();
    }
    
    /**
     * @description Test getting carriers with policyId
     */
    @IsTest
    static void testGetCarriersWithPolicyId() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c policy = getTestPolicy();
            System.assertNotEquals(null, policy, 'Policy should not be null');
            Map<String, String> params = new Map<String, String>{ 'policyId' => policy.Id };
            RestResponse res = executeRequest(params);
            assertSuccessfulResponse(res, 1);
            assertCarriersNotNull(res);
        }
    }

    /**
     * @description Test getting carriers with direct parameters
     */
    @IsTest
    static void testGetCarriersWithDirectParams() {
        System.runAs(getTestUser()) {
            Map<String, String> params = createBasicParams();
            params.put('raterAvailable', 'true');
            System.assertNotEquals(null, params, 'Params should not be null');
            RestResponse res = executeRequest(params);
            assertSuccessfulResponse(res, 1);
            assertCarriersNotNull(res);
        }
    }

    /**
     * @description Test getting carriers with appointments included
     */
    @IsTest
    static void testGetCarriersWithAppointments() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c policy = getTestPolicy();
            Map<String, String> params = new Map<String, String>{
                'policyId' => policy.Id,
                'includeAppointments' => 'true'
            };
            RestResponse res = executeRequest(params);
            assertSuccessfulResponse(res, 0);
            assertCarrierFields(res, new List<String>{ 'appointmentStatus', 'setRequest' });
            System.assertNotEquals(null, res, 'Response should not be null');
        }
    }

    /**
     * @description Test getting carriers with market share included
     */
    @IsTest
    static void testGetCarriersWithMarketShare() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c policy = getTestPolicy();
            Map<String, String> params = new Map<String, String>{
                'policyId' => policy.Id,
                'includeMarketShare' => 'true'
            };
            RestResponse res = executeRequest(params);
            assertSuccessfulResponse(res, 0);
            assertCarrierFields(res, new List<String>{ 'marketShareValue', 'marketShareName' });
            System.assertNotEquals(null, res, 'Response should not be null');
        }
    }

    /**
     * @description Test getting carriers with all optional parameters
     */
    @IsTest
    static void testGetCarriersWithAllParams() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c policy = getTestPolicy();
            Map<String, String> params = new Map<String, String>{
                'policyId' => policy.Id,
                'raterAvailable' => 'true',
                'includeAppointments' => 'true',
                'includeMarketShare' => 'true'
            };
            RestResponse res = executeRequest(params);
            assertStatusCode(res, 200);
            assertResponseMessage(res, 'Carriers retrieved successfully');
            System.assertNotEquals(null, res, 'Response should not be null');
        }
    }

    /**
     * @description Test missing required parameters
     */
    @IsTest
    static void testGetCarriersMissingRequiredParams() {
        System.runAs(getTestUser()) {
            RestResponse res = executeRequest(null);
            assertStatusCode(res, 400);
            System.assertNotEquals(null, res, 'Response should not be null');
        }
    }

    /**
     * @description Test invalid policyId
     */
    @IsTest
    static void testGetCarriersInvalidPolicyId() {
        System.runAs(getTestUser()) {
            Map<String, String> params = new Map<String, String>{ 'policyId' => 'a0WOv0000000000AAA' };
            RestResponse res = executeRequest(params);
            System.assertNotEquals(200, res.statusCode, 'Status code should not be 200');
        }
    }

    /**
     * @description Test invalid path
     */
    @IsTest
    static void testGetCarriersInvalidPath() {
        System.runAs(getTestUser()) {
            RestResponse res = executeRequest(null, INVALID_PATH);
            assertStatusCode(res, 404);
            System.assertNotEquals(null, res, 'Response should not be null');
        }
    }

    /**
     * @description Test getting carriers with no results
     */
    @IsTest
    static void testGetCarriersNoResults() {
        System.runAs(getTestUser()) {
            Map<String, String> params = new Map<String, String>{
                'riskState' => 'XX',
                'policyType' => 'Homeowners',
                'department' => 'Personal'
            };
            RestResponse res = executeRequest(params);
            assertStatusCode(res, 200);
            assertTotalCount(res, 0);
            System.assertNotEquals(null, res, 'Response should not be null');
        }
    }

    /**
     * @description Test getting carriers with raterAvailable=false
     */
    @IsTest
    static void testGetCarriersWithRaterAvailableFalse() {
        System.runAs(getTestUser()) {
            Map<String, String> params = createBasicParams();
            params.put('raterAvailable', 'false');
            RestResponse res = executeRequest(params);
            assertStatusCode(res, 200);
            System.assertNotEquals(null, res, 'Response should not be null');
        }
    }

    /**
     * @description Test getting carriers without appointments
     */
    @IsTest
    static void testGetCarriersWithoutAppointments() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c policy = getTestPolicy();
            Map<String, String> params = new Map<String, String>{
                'policyId' => policy.Id,
                'includeAppointments' => 'false'
            };
            RestResponse res = executeRequest(params);
            assertStatusCode(res, 200);
            System.assertNotEquals(null, res, 'Response should not be null');
        }
    }

    /**
     * @description Test getting carriers with multiple policy types
     */
    @IsTest
    static void testGetCarriersWithMultiplePolicyTypes() {
        System.runAs(getTestUser()) {
            Map<String, String> params = new Map<String, String>{
                'riskState' => 'GA',
                'policyType' => 'Homeowners,Auto',
                'department' => 'Personal'
            };
            RestResponse res = executeRequest(params);
            assertStatusCode(res, 200);
            assertCarrierFields(res, new List<String>{ 'availablePolicyTypes' });
            System.assertNotEquals(null, res, 'Response should not be null');
        }
    }

    /**
     * @description Gets test policy from setup
     * @return VRNA__Policy__c Test policy
     */
    private static VRNA__Policy__c getTestPolicy() {
        return [SELECT Id FROM VRNA__Policy__c LIMIT 1];
    }

    /**
     * @description Creates basic test parameters
     * @return Map of basic parameters
     */
    private static Map<String, String> createBasicParams() {
        return new Map<String, String>{
            'riskState' => 'GA',
            'policyType' => 'Homeowners',
            'department' => 'Personal'
        };
    }

    /**
     * @description Asserts response message
     * @param res The REST response
     * @param expectedMessage Expected message
     */
    private static void assertResponseMessage(RestResponse res, String expectedMessage) {
        Map<String, Object> responseMap = parseResponseBody(res);
        System.assertEquals(expectedMessage, responseMap.get('message'), 'Message should match');
        System.assert(responseMap.containsKey('data'), 'Response should contain data');
    }

    /**
     * @description Asserts total count in response
     * @param res The REST response
     * @param expectedCount Expected total count
     */
    private static void assertTotalCount(RestResponse res, Integer expectedCount) {
        Map<String, Object> responseMap = parseResponseBody(res);
        Map<String, Object> data = (Map<String, Object>) responseMap.get('data');
        Integer totalCount = (Integer) data.get('totalCount');
        System.assertEquals(expectedCount, totalCount, 'Total count should be ' + expectedCount);
    }

    /**
     * @description Asserts carrier has required fields
     * @param res The REST response
     * @param fieldNames List of field names to check
     */
    private static void assertCarrierFields(RestResponse res, List<String> fieldNames) {
        List<Object> carriers = getCarriersFromResponse(res);
        if (carriers.isEmpty()) {
            return;
        }
        Map<String, Object> carrier = (Map<String, Object>) carriers[0];
        assertCarrierHasFields(carrier, fieldNames);
    }

    /**
     * @description Asserts carrier has all required fields
     * @param carrier Carrier map
     * @param fieldNames List of field names to check
     */
    private static void assertCarrierHasFields(Map<String, Object> carrier, List<String> fieldNames) {
        for (String fieldName : fieldNames) {
            assertCarrierHasField(carrier, fieldName);
        }
    }

    /**
     * @description Asserts carriers list is not null
     * @param res The REST response
     */
    private static void assertCarriersNotNull(RestResponse res) {
        List<Object> carriers = getCarriersFromResponse(res);
        System.assertNotEquals(null, carriers, 'Carriers list should not be null');
    }
}



