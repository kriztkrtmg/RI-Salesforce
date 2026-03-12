/**
 * @description Unified test class for all Athena/Fenris Apex classes:
 *              RI_AthenaAuthService, RI_AthenaRecommendationService,
 *              RI_AthenaRecommendationRequestBuilder, RI_AthenaRecommendationController.
 *              Uses inner HttpCalloutMock implementations for Auth0 token and Athena API responses.
 * @group Athena
 * @author Sumee
 * @last modified on  : 03-12-2026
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
        '"talk_track":"Murdock Household","vehicles":[{"year":"2020","make":"Honda","model":"CRV","vin":"1HGBH41JXMN109186","confidence":0.9}],' +
        '"drivers":[{"first_name":"John","last_name":"Smith","age":55,"gender":"Male","marital_status":"Married"}]},' +
        '{"product":"umbrella","priority":"High","propensity_score":0.8,"estimated_premium":350,' +
        '"vehicle_count":3,"has_teen_driver":true,"net_worth":"$250,000 - $499,999",' +
        '"reason":"High net worth / property value"}' +
        '],"current_products":["home"]}}';
    private static final String EMPTY_RECOMMENDATIONS = '{"data":{"recommendations":[],"current_products":[]}}';

    // ────────────────────────────────────────────────────
    // Mock implementations
    // ────────────────────────────────────────────────────

    /**
     * @description Combined mock that handles both Auth0 token and Athena API callouts
     *              by inspecting the request endpoint to determine which response to return.
     */
    private class AthenaSuccessMock implements HttpCalloutMock {
        /** @description Returns 200 with token or recommendations based on endpoint. */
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
        /** @description Returns 401 with access_denied error body. */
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
        /** @description Returns 200 with token_type and expires_in but no access_token. */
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
        /** @description Returns 200 for auth token, 400 with validation error for recommendations. */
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
        String response = RI_AthenaRecommendationService.getRecommendations('{"person":{}}');
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assert(response.contains('recommendations'), 'Response should contain recommendations');
    }

    @IsTest
    static void recommendationServiceApiError() {
        Test.setMock(HttpCalloutMock.class, new RecommendationFailMock());
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaRecommendationService.getRecommendations('{"person":{}}');
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'AuraHandledException should be thrown for 400 API response');
    }

    @IsTest
    static void recommendationServiceMissingBaseUrl() {
        Athena_API_Settings__c settings = Athena_API_Settings__c.getOrgDefaults();
        settings.Base_URL__c = null;
        update settings;
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaRecommendationService.getRecommendations('{}');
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
        String result = RI_AthenaRecommendationController.getRecommendations(acc.Id, null);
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
        String result = RI_AthenaRecommendationController.getRecommendations(acc.Id, pol.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.contains('recommendations'), 'Response should contain recommendations');
    }

    @IsTest
    static void controllerNullAccountIdThrowsException() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RI_AthenaRecommendationController.getRecommendations(null, null);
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
            RI_AthenaRecommendationController.getRecommendations(acc.Id, null);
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
        String result = RI_AthenaRecommendationController.getRecommendations(acc.Id, null);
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
        String result = RI_AthenaRecommendationController.getRecommendations(acc.Id, null);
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
}
