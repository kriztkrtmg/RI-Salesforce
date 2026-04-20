/**
 * @description Unified test class for all Athena/Fenris Apex classes:
 *              RI_AthenaAuthService, RI_AthenaRecommendationService,
 *              RI_AthenaRecommendationRequestBuilder, RI_AthenaRecommendationController,
 *              RI_AthenaQuotingController.
 *              Uses inner HttpCalloutMock implementations for Auth0 token and Athena API responses.
 * @group Athena
 * @author Sumee
 * @last modified on  : 04-13-2026
 * @last modified by  : Sumee
 */
@IsTest
private class RI_AthenaServices_TEST {
    private static final String MOCK_TOKEN = 'mock_athena_access_token_12345';
    private static final String MOCK_AUTH_RESPONSE =
        '{"access_token":"' +
        MOCK_TOKEN +
        '","token_type":"Bearer","expires_in":86400}';
    private static final String MOCK_RECOMMENDATIONS_RESPONSE =
        '{"data":{"recommendations":[' +
        '{"product":"auto","priority":"Critical","propensity_score":0.9,"estimated_premium":2400,' +
        '"estimated_savings":120,"reason":"Multi-vehicle household","next_best_time":"At Renewal (45 days)",' +
        '"talk_track":"Murdock Household","eligible":true,' +
        '"supporting_details":{' +
        '"vehicles":[{"year":"2020","make":"Honda","model":"CRV","vin":"1HGBH41JXMN109186","confidence":90}],' +
        '"drivers":[{"first_name":"John","last_name":"Smith","age":55,"gender":"Male","marital_status":"Married"}],' +
        '"vehicle_count":1}},' +
        '{"product":"umbrella","priority":"High","propensity_score":0.8,"estimated_premium":350,' +
        '"eligible":true,' +
        '"supporting_details":{' +
        '"vehicle_count":3,"has_teen_driver":true,"net_worth":"$250,000 - $499,999"},' +
        '"reason":"High net worth / property value"}' +
        '],"current_products":["home"]}}';
    private static final String EMPTY_RECOMMENDATIONS = '{"data":{"recommendations":[],"current_products":[]}}';

    // ────────────────────────────────────────────────────
    // FIX: date format changed from ISO (1970-06-15) to Fenris format (MM/dd/yyyy)
    //      gender and marital_status added to match DTO field expectations
    // ────────────────────────────────────────────────────
    private static final String MOCK_VEHICLES_JSON =
        '[{"vin":"1HGBH41JXMN109186","make":"Honda","model":"CRV","year":"2020","confidence":90,' +
        '"fuel_type":"Gasoline","annual_mileage":12000,"body_type":"SUV","lease_indicator":true},' +
        '{"vin":"5YJSA1E26MF123456","make":"Tesla","model":"Model S","year":"2023","confidence":75}]';

    private static final String MOCK_DRIVERS_JSON =
        '[{"first_name":"John","last_name":"Smith",' +
        '"date_of_birth":"06/15/1970","gender":"Male","marital_status":"Married","member_code":"Primary Household Member"},' +
        '{"first_name":"Jane","last_name":"Smith","middle_name":"M",' +
        '"date_of_birth":"03/22/1985","gender":"Female","marital_status":"Single"}]';

    // Extra variant using ISO date format to verify normalizeDob works in both directions
    private static final String MOCK_DRIVERS_JSON_ISO_DATES =
        '[{"first_name":"John","last_name":"Smith",' +
        '"date_of_birth":"1970-06-15","gender":"Male","marital_status":"Married","member_code":"Primary Household Member"},' +
        '{"first_name":"Jane","last_name":"Smith","middle_name":"M",' +
        '"date_of_birth":"1985-03-22","gender":"Female","marital_status":"Single"}]';

    private static final String MOCK_HOME_SUPPORTING_JSON =
        '{' +
        '"property":{' +
        '"year_built":1996,"living_area_sqft":2345,"lot_size":7536,"bedrooms":4,"bathrooms":3,"partial_bathrooms":1,' +
        '"use_type":"Single Family Residential","construction_type":"Frame","building_condition":"Good","building_quality":"C",' +
        '"roof_type":"Gable","roof_covering":"Composition Shingle","air_conditioning":"Central","basement":"Unfinished Basement",' +
        '"owner_occupied":"Owner-occupied property (SFR/Condo)","garage_num_cars":2' +
        '},' +
        '"valuation":{' +
        '"apn":"12354678","market_value_min":558909,"market_value_max":657562,"last_sale_date":"2019-08-30"' +
        '},' +
        '"mortgage":{"loan_to_value":57.0058,"balance":351113,"lender":"THE MORTGAGE CO","title_company":"Test Title Co"}' +
        '}';

    // ────────────────────────────────────────────────────
    // Mock implementations
    // ────────────────────────────────────────────────────

    /**
     * @description Combined mock that handles both Auth0 token and Athena API callouts
     *              by inspecting the request endpoint to determine which response to return.
     */
    private class AthenaSuccessMock implements HttpCalloutMock {
        /**
         * @description Returns 200 with token or recommendations based on endpoint.
         * @param req the HTTP request to respond to
         * @return HttpResponse the mock HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            if (req.getEndpoint().contains('oauth/token')) {
                res.setStatusCode(200);
                res.setBody(MOCK_AUTH_RESPONSE);
            } else {
                res.setStatusCode(200);
                res.setBody(MOCK_RECOMMENDATIONS_RESPONSE);
            }
            return res;
        }
    }

    /** @description Mock that returns 401 Unauthorized for auth token requests. */
    private class AuthFailMock implements HttpCalloutMock {
        /**
         * @description Returns 401 with access_denied error body.
         * @param req the HTTP request to respond to
         * @return HttpResponse the mock HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(401);
            res.setBody('{"error":"access_denied","error_description":"Unauthorized"}');
            return res;
        }
    }

    /** @description Mock that returns 200 but with no access_token in the body. */
    private class AuthEmptyTokenMock implements HttpCalloutMock {
        /**
         * @description Returns 200 with token_type and expires_in but no access_token.
         * @param req the HTTP request to respond to
         * @return HttpResponse the mock HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            res.setBody('{"token_type":"Bearer","expires_in":86400}');
            return res;
        }
    }

    /** @description Mock that returns 200 for auth but 400 for the recommendations endpoint. */
    private class RecommendationFailMock implements HttpCalloutMock {
        /**
         * @description Returns 200 for auth token, 400 with validation error for recommendations.
         * @param req the HTTP request to respond to
         * @return HttpResponse the mock HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            if (req.getEndpoint().contains('oauth/token')) {
                res.setStatusCode(200);
                res.setBody(MOCK_AUTH_RESPONSE);
            } else {
                res.setStatusCode(400);
                res.setBody('{"errors":[{"code":"VALIDATION_ERROR","message":"current_products must not be empty"}]}');
            }
            return res;
        }
    }

    // ────────────────────────────────────────────────────
    // Test data setup
    // ────────────────────────────────────────────────────

    @TestSetup
    static void setupTestData() {
        Athena_API_Settings__c settings = new Athena_API_Settings__c(
            Base_URL__c = 'https://staging.api.example.com/athena',
            Token_Endpoint__c = 'https://auth.example.com/oauth/token',
            Client_ID__c = 'test_client_id',
            Client_Secret__c = 'test_client_secret',
            Audience__c = 'https://api.example.com'
        );
        insert settings;

        Account acc = RI_TestUtility.createAccount('Athena Test Account');
        acc.ShippingStreet = '456 Oak Ave';
        acc.ShippingCity = 'Miami';
        acc.ShippingStateCode = 'FL';
        acc.ShippingPostalCode = '33101';
        acc.VRNA__Birthdate__c = Date.newInstance(1985, 6, 15);
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        policy.VRNA__Policy_Type__c = 'Homeowners';
        insert policy;
    }

    private static Account getTestAccount() {
        return [SELECT Id, Name FROM Account WHERE Name = 'Athena Test Account' LIMIT 1];
    }

    private static VRNA__Policy__c getTestPolicy() {
        return [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
    }

    // ────────────────────────────────────────────────────
    // RI_AthenaAuthService Tests
    // ────────────────────────────────────────────────────

    @IsTest
    static void authServicessuccess() {
        Test.setMock(HttpCalloutMock.class, new AthenaSuccessMock());

        Test.startTest();
        String token = RI_AthenaAuthService.getAccessToken();
        Test.stopTest();

        System.assertEquals(MOCK_TOKEN, token, 'Token should match the mock response');
    }

    @IsTest
    static void authServiceNon200StatusThrowsException() {
        Test.setMock(HttpCalloutMock.class, new AuthFailMock());
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaAuthService.getAccessToken();
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'AuraHandledException should be thrown for 401 response');
    }

    @IsTest
    static void authServiceEmptyTokenThrowsException() {
        Test.setMock(HttpCalloutMock.class, new AuthEmptyTokenMock());
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaAuthService.getAccessToken();
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'AuraHandledException should be thrown when access_token is missing');
    }

    @IsTest
    static void authServiceMissingSettingsThrowsException() {
        delete [SELECT Id FROM Athena_API_Settings__c];
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaAuthService.getAccessToken();
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'AuraHandledException should be thrown when settings are missing');
    }

    // ────────────────────────────────────────────────────
    // RI_AthenaRecommendationService Tests
    // ────────────────────────────────────────────────────

    @IsTest
    static void recommendationServicessuccess() {
        Test.setMock(HttpCalloutMock.class, new AthenaSuccessMock());

        Test.startTest();
        String response = RI_AthenaRecommendationService.getRecommendations('{"person":{}}', 'sfdc-policy-page');
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assert(response.contains('recommendations'), 'Response should contain recommendations');
    }

    @IsTest
    static void recommendationServiceApiError() {
        Test.setMock(HttpCalloutMock.class, new RecommendationFailMock());
        Boolean exceptionThrown = false;
        String errorMessage;

        Test.startTest();
        try {
            RI_AthenaRecommendationService.getRecommendations('{"person":{}}', 'sfdc-policy-page');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
            errorMessage = e.getMessage();
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'AuraHandledException should be thrown for 400 API response');
        System.assertEquals(
            'Recommendation failed: current_products must not be empty',
            errorMessage,
            'Should extract user-friendly message from API error response'
        );
    }

    @IsTest
    static void recommendationServiceMissingBaseUrl() {
        Athena_API_Settings__c settings = Athena_API_Settings__c.getOrgDefaults();
        settings.Base_URL__c = null;
        update settings;
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaRecommendationService.getRecommendations('{}', 'sfdc-policy-page');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'AuraHandledException should be thrown when Base URL is missing');
    }

    // ────────────────────────────────────────────────────
    // RI_AthenaRecommendationRequestBuilder Tests
    // ────────────────────────────────────────────────────

    @IsTest
    static void requestBuilderwithAccountOnly() {
        Account acc = getTestAccount();

        Test.startTest();
        String payload = RI_AthenaRecommendationRequestBuilder.build(acc.Id);
        Test.stopTest();

        System.assertNotEquals(null, payload, 'Payload should not be null');
        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(payload);
        System.assert(parsed.containsKey('person'), 'Payload should contain person');
        System.assert(parsed.containsKey('address'), 'Payload should contain address');
        System.assert(parsed.containsKey('currentProducts'), 'Payload should contain currentProducts');
        System.assert(parsed.containsKey('customerId'), 'Payload should contain customerId');
        System.assertEquals(
            false,
            parsed.containsKey('policyId'),
            'Payload should NOT contain policyId when not provided'
        );
        System.assertEquals('policy', (String) parsed.get('source'), 'Default source should be policy');
    }

    @IsTest
    static void requestBuilderwithAccountAndPolicy() {
        Account acc = getTestAccount();
        VRNA__Policy__c pol = getTestPolicy();

        Test.startTest();
        String payload = RI_AthenaRecommendationRequestBuilder.build(acc.Id, pol.Id);
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(payload);
        System.assert(parsed.containsKey('policyId'), 'Payload should contain policyId when provided');
        System.assertEquals(String.valueOf(pol.Id), (String) parsed.get('policyId'), 'policyId should match');
        System.assertEquals('policy', (String) parsed.get('source'), 'Default source should be policy');
    }

    @IsTest
    static void requestBuilderincludesSourceNewBusiness() {
        Account acc = getTestAccount();

        Test.startTest();
        String payload = RI_AthenaRecommendationRequestBuilder.build(acc.Id, null, 'newBusiness');
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(payload);
        System.assertEquals('newBusiness', (String) parsed.get('source'), 'Quick Create path should send newBusiness');
    }

    @IsTest
    static void requestBuilderpopulatesPersonAndAddress() {
        Account acc = getTestAccount();

        Test.startTest();
        String payload = RI_AthenaRecommendationRequestBuilder.build(acc.Id);
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(payload);
        Map<String, Object> person = (Map<String, Object>) parsed.get('person');
        System.assertNotEquals(null, person.get('firstName'), 'Person firstName should not be null');
        System.assertNotEquals(null, person.get('lastName'), 'Person lastName should not be null');

        Map<String, Object> address = (Map<String, Object>) parsed.get('address');
        System.assertEquals('Miami', address.get('city'), 'City should be Miami from ShippingCity');
        System.assertEquals('FL', address.get('state'), 'State should be FL from ShippingStateCode');
        System.assertEquals('33101', address.get('zipCode'), 'Zip should match ShippingPostalCode');
    }

    @IsTest
    static void requestBuilderincludesCurrentProducts() {
        Account acc = getTestAccount();

        Test.startTest();
        String payload = RI_AthenaRecommendationRequestBuilder.build(acc.Id);
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(payload);
        List<Object> products = (List<Object>) parsed.get('currentProducts');
        System.assert(products.contains('home'), 'Current products should include "home" for Homeowners policy');
    }

    @IsTest
    static void requestBuilderNullAccountIdThrowsException() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaRecommendationRequestBuilder.build(null);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'AuraHandledException should be thrown for null accountId');
    }

    @IsTest
    static void requestBuilderInvalidAccountIdThrowsException() {
        Id fakeAccountId = Account.SObjectType.getDescribe().getKeyPrefix() + '0'.repeat(12);
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaRecommendationRequestBuilder.build(fakeAccountId);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'AuraHandledException should be thrown for nonexistent account');
    }

    @IsTest
    static void requestBuilderreturnsProducts() {
        Account acc = getTestAccount();

        Test.startTest();
        List<String> products = RI_AthenaRecommendationRequestBuilder.getCurrentProductsForAccount(acc.Id);
        Test.stopTest();

        System.assertNotEquals(null, products, 'Products list should not be null');
        System.assert(products.contains('home'), 'Should contain "home" for Homeowners policy type');
    }

    @IsTest
    static void requestBuildercommercialOnlyreturnsEmpty() {
        Account acc = RI_TestUtility.createAccountCL('Commercial Only Account');
        insert acc;

        VRNA__Policy__c clPolicy = RI_TestUtility.createPolicyCL(acc.Id, 'Written', false);
        insert clPolicy;

        Test.startTest();
        List<String> products = RI_AthenaRecommendationRequestBuilder.getCurrentProductsForAccount(acc.Id);
        Test.stopTest();

        System.assertEquals(0, products.size(), 'Commercial-only account should return no mappable products');
    }

    @IsTest
    static void requestBuildernoPoliciesreturnsEmpty() {
        Account acc = RI_TestUtility.createAccount('No Policies Account');
        insert acc;

        Test.startTest();
        List<String> products = RI_AthenaRecommendationRequestBuilder.getCurrentProductsForAccount(acc.Id);
        Test.stopTest();

        System.assertEquals(0, products.size(), 'Account with no policies should return empty list');
    }

    @IsTest
    static void requestBuilderdeduplicates() {
        Account acc = getTestAccount();

        VRNA__Policy__c secondPolicy = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        secondPolicy.VRNA__Policy_Type__c = 'Homeowners';
        insert secondPolicy;

        Test.startTest();
        List<String> products = RI_AthenaRecommendationRequestBuilder.getCurrentProductsForAccount(acc.Id);
        Test.stopTest();

        Integer homeCount = 0;
        for (String p : products) {
            if (p == 'home') {
                homeCount++;
            }
        }
        System.assertEquals(1, homeCount, 'Duplicate Homeowners policies should produce only one "home" entry');
    }

    // ────────────────────────────────────────────────────
    // RI_AthenaRecommendationController Tests
    // ────────────────────────────────────────────────────

    @IsTest
    static void controllersuccess() {
        Account acc = getTestAccount();
        Test.setMock(HttpCalloutMock.class, new AthenaSuccessMock());

        Test.startTest();
        String result = RI_AthenaRecommendationController.getRecommendations(acc.Id, null, null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(result);
        Map<String, Object> data = (Map<String, Object>) parsed.get('data');
        List<Object> recs = (List<Object>) data.get('recommendations');
        System.assert(recs.size() > 0, 'Should contain at least one recommendation');
    }

    @IsTest
    static void controllerwithPolicyId() {
        Account acc = getTestAccount();
        VRNA__Policy__c pol = getTestPolicy();
        Test.setMock(HttpCalloutMock.class, new AthenaSuccessMock());

        Test.startTest();
        String result = RI_AthenaRecommendationController.getRecommendations(acc.Id, pol.Id, null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.contains('recommendations'), 'Response should contain recommendations');
    }

    @IsTest
    static void controllerNullAccountIdThrowsException() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaRecommendationController.getRecommendations(null, null, null);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'AuraHandledException should be thrown for null accountId');
    }

    @IsTest
    static void controllerApiFailureThrowsException() {
        Account acc = getTestAccount();
        Test.setMock(HttpCalloutMock.class, new RecommendationFailMock());
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaRecommendationController.getRecommendations(acc.Id, null, null);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'AuraHandledException should be thrown for API failure');
    }

    @IsTest
    static void controllercommercialOnlyreturnsEmptyState() {
        Account acc = RI_TestUtility.createAccountCL('CL Account Controller Test');
        insert acc;

        VRNA__Policy__c clPolicy = RI_TestUtility.createPolicyCL(acc.Id, 'Written', false);
        insert clPolicy;

        Test.startTest();
        String result = RI_AthenaRecommendationController.getRecommendations(acc.Id, null, null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(result);
        Map<String, Object> data = (Map<String, Object>) parsed.get('data');
        List<Object> recs = (List<Object>) data.get('recommendations');
        System.assertEquals(0, recs.size(), 'Commercial-only account should return empty recommendations');
    }

    @IsTest
    static void controllernoPoliciesreturnsEmptyState() {
        Account acc = RI_TestUtility.createAccount('No Policies Controller Test');
        insert acc;

        Test.startTest();
        String result = RI_AthenaRecommendationController.getRecommendations(acc.Id, null, null);
        Test.stopTest();

        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(result);
        Map<String, Object> data = (Map<String, Object>) parsed.get('data');
        List<Object> recs = (List<Object>) data.get('recommendations');
        System.assertEquals(
            0,
            recs.size(),
            'Account with no policies should return empty recommendations without API call'
        );
    }

    // ────────────────────────────────────────────────────
    // RI_AthenaQuotingController Tests
    // ────────────────────────────────────────────────────

    @IsTest
    static void quotingControllerSavesVehiclesAndDrivers() {
        Account acc = getTestAccount();

        Test.startTest();
        RI_AthenaQuotingController.saveFenrisAssetsToAccount(acc.Id, MOCK_VEHICLES_JSON, MOCK_DRIVERS_JSON);
        Test.stopTest();

        List<Vehicle__c> vehicles = [
            SELECT Id, VIN__c, Make__c, Model__c, Year__c, Lookup_Source__c
            FROM Vehicle__c
            WHERE Account__c = :acc.Id
        ];
        System.assertEquals(2, vehicles.size(), 'Should create 2 vehicles');
        for (Vehicle__c v : vehicles) {
            System.assertEquals('FENRIS', v.Lookup_Source__c, 'Lookup source should be FENRIS');
        }

        List<Driver__c> drivers = [
            SELECT Id, First_Name__c, Last_Name__c, Lookup_Source__c
            FROM Driver__c
            WHERE Account__c = :acc.Id
        ];
        System.assertEquals(2, drivers.size(), 'Should create 2 drivers');
        for (Driver__c d : drivers) {
            System.assertEquals('FENRIS', d.Lookup_Source__c, 'Lookup source should be FENRIS');
        }
    }

    @IsTest
    static void quotingControllerVehiclesOnly() {
        Account acc = getTestAccount();

        Test.startTest();
        RI_AthenaQuotingController.saveFenrisAssetsToAccount(acc.Id, MOCK_VEHICLES_JSON, null);
        Test.stopTest();

        List<Vehicle__c> vehicles = [SELECT Id FROM Vehicle__c WHERE Account__c = :acc.Id];
        System.assertEquals(2, vehicles.size(), 'Should create 2 vehicles');

        List<Driver__c> drivers = [SELECT Id FROM Driver__c WHERE Account__c = :acc.Id];
        System.assertEquals(0, drivers.size(), 'No drivers should be created when driversJson is null');
    }

    @IsTest
    static void quotingControllerDriversOnly() {
        Account acc = getTestAccount();

        Test.startTest();
        RI_AthenaQuotingController.saveFenrisAssetsToAccount(acc.Id, null, MOCK_DRIVERS_JSON);
        Test.stopTest();

        List<Vehicle__c> vehicles = [SELECT Id FROM Vehicle__c WHERE Account__c = :acc.Id];
        System.assertEquals(0, vehicles.size(), 'No vehicles should be created when vehiclesJson is null');

        List<Driver__c> drivers = [SELECT Id FROM Driver__c WHERE Account__c = :acc.Id];
        System.assertEquals(2, drivers.size(), 'Should create 2 drivers');
    }

    @IsTest
    static void quotingControllerNullAccountThrowsException() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaQuotingController.saveFenrisAssetsToAccount(null, MOCK_VEHICLES_JSON, MOCK_DRIVERS_JSON);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'AuraHandledException should be thrown for null accountId');
    }

    @IsTest
    static void quotingControllerBothNullJsonsHandledGracefully() {
        Account acc = getTestAccount();

        Test.startTest();
        RI_AthenaQuotingController.saveFenrisAssetsToAccount(acc.Id, null, null);
        Test.stopTest();

        List<Vehicle__c> vehicles = [SELECT Id FROM Vehicle__c WHERE Account__c = :acc.Id];
        System.assertEquals(0, vehicles.size(), 'No vehicles when both JSONs are null');

        List<Driver__c> drivers = [SELECT Id FROM Driver__c WHERE Account__c = :acc.Id];
        System.assertEquals(0, drivers.size(), 'No drivers when both JSONs are null');
    }

    @IsTest
    static void quotingControllerEmptyArrayJsonsHandledGracefully() {
        Account acc = getTestAccount();

        Test.startTest();
        RI_AthenaQuotingController.saveFenrisAssetsToAccount(acc.Id, '[]', '[]');
        Test.stopTest();

        List<Vehicle__c> vehicles = [SELECT Id FROM Vehicle__c WHERE Account__c = :acc.Id];
        System.assertEquals(0, vehicles.size(), 'Empty array should not create vehicles');
    }

    @IsTest
    static void quotingControllerDeduplicatesVehiclesByVin() {
        Account acc = getTestAccount();

        Vehicle__c existing = new Vehicle__c(
            Account__c = acc.Id,
            VIN__c = '1HGBH41JXMN109186',
            Make__c = 'OldMake',
            Year__c = '2019',
            Lookup_Source__c = 'Manual'
        );
        insert existing;

        Test.startTest();
        RI_AthenaQuotingController.saveFenrisAssetsToAccount(acc.Id, MOCK_VEHICLES_JSON, null);
        Test.stopTest();

        List<Vehicle__c> vehicles = [
            SELECT Id, VIN__c, Make__c, Year__c, Lookup_Source__c
            FROM Vehicle__c
            WHERE Account__c = :acc.Id
            ORDER BY VIN__c
        ];
        System.assertEquals(2, vehicles.size(), 'Should have 2 vehicles (1 updated + 1 new), not 3');

        Vehicle__c updatedVehicle = null;
        for (Vehicle__c v : vehicles) {
            if (v.VIN__c == '1HGBH41JXMN109186') {
                updatedVehicle = v;
                break;
            }
        }
        System.assertNotEquals(null, updatedVehicle, 'Original vehicle should still exist');
        System.assertEquals('FENRIS', updatedVehicle.Lookup_Source__c, 'Lookup source should be updated to FENRIS');
    }

    @IsTest
    static void quotingControllerDeduplicatesDriversByName() {
        Account acc = getTestAccount();

        // FIX: added Gender__c and Marital_Status__c to match DTO field expectations
        //      so the dedup logic in RI_LookupPersistAutoData can match on all key fields
        Driver__c existing = new Driver__c(
            Account__c = acc.Id,
            First_Name__c = 'John',
            Last_Name__c = 'Smith',
            Gender__c = 'Male',
            Marital_Status__c = 'Married',
            Lookup_Source__c = 'Manual'
        );
        insert existing;

        Test.startTest();
        RI_AthenaQuotingController.saveFenrisAssetsToAccount(acc.Id, null, MOCK_DRIVERS_JSON);
        Test.stopTest();

        List<Driver__c> drivers = [
            SELECT Id, First_Name__c, Last_Name__c, Lookup_Source__c
            FROM Driver__c
            WHERE Account__c = :acc.Id
        ];
        System.assertEquals(2, drivers.size(), 'Should have 2 drivers (1 updated + 1 new), not 3');

        Driver__c updatedDriver = null;
        for (Driver__c d : drivers) {
            if (d.First_Name__c == 'John' && d.Last_Name__c == 'Smith') {
                updatedDriver = d;
                break;
            }
        }
        System.assertNotEquals(null, updatedDriver, 'Original driver should still exist');
        System.assertEquals('FENRIS', updatedDriver.Lookup_Source__c, 'Lookup source should be updated to FENRIS');
    }

    // ────────────────────────────────────────────────────
    // RI_AthenaQuotingController — normalizeDob coverage
    // ────────────────────────────────────────────────────

    @IsTest
    static void quotingControllerAcceptsIsoDatesAndNormalizes() {
        Account acc = getTestAccount();

        // Uses ISO date format (yyyy-MM-dd) — normalizeDob should convert to MM/dd/yyyy
        Test.startTest();
        RI_AthenaQuotingController.saveFenrisAssetsToAccount(acc.Id, null, MOCK_DRIVERS_JSON_ISO_DATES);
        Test.stopTest();

        List<Driver__c> drivers = [SELECT Id FROM Driver__c WHERE Account__c = :acc.Id];
        System.assertEquals(2, drivers.size(), 'Should create 2 drivers from ISO date format input');
    }

    @IsTest
    static void quotingControllerHandlesNullDobGracefully() {
        Account acc = getTestAccount();

        // Drivers with no date_of_birth at all
        String driversNoDob = '[{"first_name":"Alex","last_name":"Jones","gender":"Male","marital_status":"Single"}]';

        Test.startTest();
        RI_AthenaQuotingController.saveFenrisAssetsToAccount(acc.Id, null, driversNoDob);
        Test.stopTest();

        List<Driver__c> drivers = [SELECT Id FROM Driver__c WHERE Account__c = :acc.Id];
        System.assertEquals(1, drivers.size(), 'Should create driver even when date_of_birth is absent');
    }

    // ────────────────────────────────────────────────────
    // Cross-sell Property__c from home supporting_details
    // ────────────────────────────────────────────────────

    @IsTest
    static void saveCrossSellHomePropertyUpsertsPropertyAsset() {
        Account acc = RI_TestUtility.createAccount('CrossSell Property Test');
        acc.ShippingStreet = '18595 Old Aldrin Highway';
        acc.ShippingCity = 'Highlands Ranch';
        acc.ShippingStateCode = 'CO';
        acc.ShippingPostalCode = '80126';
        insert acc;

        Test.startTest();
        RI_AthenaQuotingController.saveCrossSellHomeProperty(acc.Id, null, MOCK_HOME_SUPPORTING_JSON);
        Test.stopTest();

        List<Property__c> props = [
            SELECT
                Id,
                Year_Built__c,
                Square_Footage__c,
                Lot_Size__c,
                Number_of_Bed_Rooms__c,
                Number_of_Full_Baths__c,
                Number_of_Half_Baths__c,
                Lookup_Source__c,
                Assessor_Parcel_Number__c,
                Estimated_Minimum_Market_Value__c,
                Mortgagee_Full_Name__c,
                Mortgagee_Balance__c,
                Number_of_Garage_Spaces__c
            FROM Property__c
            WHERE Account__c = :acc.Id
        ];
        System.assertEquals(1, props.size(), 'One property asset should be created');
        Property__c p = props[0];
        System.assertEquals('1996', p.Year_Built__c);
        System.assertEquals(2, p.Number_of_Garage_Spaces__c);
        System.assertEquals(2345, p.Square_Footage__c);
        System.assertEquals(7536, p.Lot_Size__c);
        System.assertEquals(4, p.Number_of_Bed_Rooms__c);
        System.assertEquals(3, p.Number_of_Full_Baths__c);
        System.assertEquals(1, p.Number_of_Half_Baths__c);
        System.assertEquals('Cross-sell', p.Lookup_Source__c);
        System.assertEquals('12354678', p.Assessor_Parcel_Number__c);
        System.assertEquals(558909, p.Estimated_Minimum_Market_Value__c);
        System.assertEquals('THE MORTGAGE CO', p.Mortgagee_Full_Name__c);
        System.assertEquals(351113, p.Mortgagee_Balance__c);

        RI_AthenaQuotingController.saveCrossSellHomeProperty(acc.Id, null, MOCK_HOME_SUPPORTING_JSON);

        System.assertEquals(
            1,
            [SELECT COUNT() FROM Property__c WHERE Account__c = :acc.Id],
            'Second save should update, not duplicate'
        );
    }

    // ────────────────────────────────────────────────────
    // RI_AthenaRecommendationService.extractUserMessage Tests
    // ────────────────────────────────────────────────────

    @IsTest
    static void extractUserMessageSingleError() {
        String body = '{"errors":[{"code":"VALIDATION_ERROR","message":"state is invalid"}]}';
        String result = RI_AthenaRecommendationService.extractUserMessage(body);
        System.assertEquals('state is invalid', result);
    }

    @IsTest
    static void extractUserMessageMultipleErrors() {
        String body =
            '{"errors":[' +
            '{"code":"VALIDATION_ERROR","message":"state is invalid"},' +
            '{"code":"VALIDATION_ERROR","message":"zip is required"}' +
            ']}';
        String result = RI_AthenaRecommendationService.extractUserMessage(body);
        System.assertEquals('state is invalid; zip is required', result);
    }

    @IsTest
    static void extractUserMessageInvalidJson() {
        String result = RI_AthenaRecommendationService.extractUserMessage('<html>Server Error</html>');
        System.assertEquals(null, result, 'Should return null for non-JSON body');
    }

    @IsTest
    static void extractUserMessageEmptyErrors() {
        String body = '{"errors":[]}';
        String result = RI_AthenaRecommendationService.extractUserMessage(body);
        System.assertEquals(null, result, 'Should return null for empty errors array');
    }

    @IsTest
    static void extractUserMessageNoMessageField() {
        String body = '{"errors":[{"code":"INTERNAL_ERROR"}]}';
        String result = RI_AthenaRecommendationService.extractUserMessage(body);
        System.assertEquals(null, result, 'Should return null when error objects lack message field');
    }

    @IsTest
    static void extractUserMessageNullBody() {
        String result = RI_AthenaRecommendationService.extractUserMessage(null);
        System.assertEquals(null, result, 'Should return null for null body');
    }

    @IsTest
    static void extractUserMessageBlankBody() {
        String result = RI_AthenaRecommendationService.extractUserMessage('');
        System.assertEquals(null, result, 'Should return null for blank body');
    }

    @IsTest
    static void extractUserMessageNoErrorsKey() {
        String body = '{"status":"error","detail":"something went wrong"}';
        String result = RI_AthenaRecommendationService.extractUserMessage(body);
        System.assertEquals(null, result, 'Should return null when errors key is missing');
    }
}
