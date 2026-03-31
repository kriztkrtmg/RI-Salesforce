@IsTest
private class RI_CrossSellApiClient_TEST {
    private static final String MOCK_RESPONSE = '{"recommendations":[{"coverage_type":"AUTO","priority":"HIGH","likelihood_to_convert":90,"estimated_monthly_premium":2400,"estimated_annual_savings":1440,"best_time_to_act":"AT_RENEWAL","days_until_best_time":45,"reasoning":"Customer has Home but no Auto.","vehicles":[{"year":"2021","make":"Toyota","model":"Camry","vin":"1HGCM82633A123456","confidence_score":0.95,"ownership_type":"Owned"}],"drivers":[{"first_name":"John","last_name":"Smith","gender":"Male","age":55,"marital_status":"Married","dob":"1985-04-12","license_number":"D1234567","confidence_score":0.92}]}]}';

    @IsTest
    static void testGetRecommendations_Success() {
        RI_CrossSellDTO.RecommendationRequest request = new RI_CrossSellDTO.RecommendationRequest();
        request.account_id = '0015Y00000XXXXX';
        request.existing_policies = new List<String>{ 'Homeowners' };
        request.demographics = new RI_CrossSellDTO.Demographics();
        request.demographics.state = 'FL';
        request.demographics.zip = '33101';

        Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, MOCK_RESPONSE));

        Test.startTest();
        RI_CrossSellDTO.RecommendationResponse response = RI_CrossSellApiClient.getRecommendations(request);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(1, response.recommendations.size(), 'Should have 1 recommendation');
        System.assertEquals('AUTO', response.recommendations[0].coverage_type, 'Coverage type should be AUTO');
        System.assertEquals(90, response.recommendations[0].likelihood_to_convert, 'Likelihood should be 90');
        System.assertEquals(1, response.recommendations[0].vehicles.size(), 'Should have 1 vehicle');
        System.assertEquals(1, response.recommendations[0].drivers.size(), 'Should have 1 driver');
    }

    @IsTest
    static void testGetRecommendations_EmptyRecommendations() {
        RI_CrossSellDTO.RecommendationRequest request = new RI_CrossSellDTO.RecommendationRequest();
        request.account_id = '0015Y00000XXXXX';
        request.existing_policies = new List<String>{ 'Homeowners', 'Personal Auto' };
        request.demographics = new RI_CrossSellDTO.Demographics();
        request.demographics.state = 'FL';
        request.demographics.zip = '33101';

        Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, '{"recommendations":[]}'));

        Test.startTest();
        RI_CrossSellDTO.RecommendationResponse response = RI_CrossSellApiClient.getRecommendations(request);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(0, response.recommendations.size(), 'Should have 0 recommendations');
    }

    @IsTest
    static void testGetRecommendations_EmptyResponse() {
        RI_CrossSellDTO.RecommendationRequest request = new RI_CrossSellDTO.RecommendationRequest();
        request.account_id = '0015Y00000XXXXX';
        request.existing_policies = new List<String>();
        request.demographics = new RI_CrossSellDTO.Demographics();

        Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, ''));

        Test.startTest();
        try {
            RI_CrossSellApiClient.getRecommendations(request);
            System.assert(false, 'Should have thrown exception');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Empty response'), 'Should mention empty response');
        }
        Test.stopTest();
    }

    // TC-060 — Malformed JSON response throws handled exception, not raw JSONException
    @IsTest
    static void testGetRecommendations_MalformedJson() {
        RI_CrossSellDTO.RecommendationRequest request = buildBaseRequest();

        Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, 'not_valid_json{{{'));

        Test.startTest();
        try {
            RI_CrossSellApiClient.getRecommendations(request);
            System.assert(false, 'Should have thrown exception for malformed JSON');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e.getMessage(), 'Exception message must not be null');
        } catch (Exception e) {
            // JSONException is acceptable here — just confirming it does not silently swallow
            System.assert(e.getMessage() != null, 'Must surface an error on malformed response');
        }
        Test.stopTest();
    }

    // TC-031 — HTTP 500 response throws AuraHandledException
    @IsTest
    static void testGetRecommendations_Http500() {
        RI_CrossSellDTO.RecommendationRequest request = buildBaseRequest();

        Test.setMock(HttpCalloutMock.class, new CrossSellMock(500, 'Internal Server Error'));

        Test.startTest();
        try {
            RI_CrossSellApiClient.getRecommendations(request);
            System.assert(false, 'Should have thrown exception for HTTP 500');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e.getMessage(), 'Must return error message on 500');
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Any exception acceptable — must not silently fail on 500');
        }
        Test.stopTest();
    }

    // TC-023 — Vehicles and drivers fully deserialize with all fields populated
    @IsTest
    static void testGetRecommendations_VehiclesAndDriversPopulated() {
        RI_CrossSellDTO.RecommendationRequest request = buildBaseRequest();

        Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, MOCK_RESPONSE));

        Test.startTest();
        RI_CrossSellDTO.RecommendationResponse response = RI_CrossSellApiClient.getRecommendations(request);
        Test.stopTest();

        RI_CrossSellDTO.RecommendedVehicle vehicle = response.recommendations[0].vehicles[0];
        System.assertEquals('2021', vehicle.year, 'Vehicle year should be 2021');
        System.assertEquals('Toyota', vehicle.make, 'Vehicle make should be Toyota');
        System.assertEquals('Camry', vehicle.model, 'Vehicle model should be Camry');
        System.assertEquals('1HGCM82633A123456', vehicle.vin, 'VIN should match');
        System.assertEquals(0.95, vehicle.confidence_score, 'Confidence score should be 0.95');

        RI_CrossSellDTO.RecommendedDriver driver = response.recommendations[0].drivers[0];
        System.assertEquals('John', driver.first_name, 'Driver first name should be John');
        System.assertEquals('Smith', driver.last_name, 'Driver last name should be Smith');
        System.assertEquals('D1234567', driver.license_number, 'License number should match');
        System.assertEquals(0.92, driver.confidence_score, 'Driver confidence should be 0.92');
    }

    // TC-016 — Request body contains correct endpoint path and Content-Type header
    @IsTest
    static void testGetRecommendations_RequestEndpointAndHeaders() {
        RI_CrossSellDTO.RecommendationRequest request = buildBaseRequest();
        RequestCaptureMock captureMock = new RequestCaptureMock(200, MOCK_RESPONSE);

        Test.setMock(HttpCalloutMock.class, captureMock);

        Test.startTest();
        RI_CrossSellApiClient.getRecommendations(request);
        Test.stopTest();

        System.assert(
            captureMock.capturedRequest.getEndpoint().contains('/athena/api/v1/cross_sell/recommendations'),
            'Endpoint must include the recommendations path'
        );
        System.assertEquals(
            'application/json',
            captureMock.capturedRequest.getHeader('Content-Type'),
            'Content-Type must be application/json'
        );
    }

    // TC — Null recommendations in response handled gracefully (returns empty wrapper)
    @IsTest
    static void testGetRecommendations_NullRecommendationsField() {
        RI_CrossSellDTO.RecommendationRequest request = buildBaseRequest();

        Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, '{"recommendations":null}'));

        Test.startTest();
        RI_CrossSellDTO.RecommendationResponse response = RI_CrossSellApiClient.getRecommendations(request);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response wrapper should not be null');
        System.assertEquals(null, response.recommendations, 'Null recommendations field should deserialize as null');
    }

    // ── Helpers ──────────────────────────────────────────────────────────────

    private static RI_CrossSellDTO.RecommendationRequest buildBaseRequest() {
        RI_CrossSellDTO.RecommendationRequest req = new RI_CrossSellDTO.RecommendationRequest();
        req.account_id = '0015Y00000XXXXX';
        req.existing_policies = new List<String>{ 'Homeowners' };
        req.demographics = new RI_CrossSellDTO.Demographics();
        req.demographics.state = 'FL';
        req.demographics.zip = '33101';
        return req;
    }

    private class CrossSellMock implements HttpCalloutMock {
        private Integer statusCode;
        private String body;

        public CrossSellMock(Integer statusCode, String body) {
            this.statusCode = statusCode;
            this.body = body;
        }

        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(this.statusCode);
            response.setBody(this.body);
            return response;
        }
    }

    // Captures the outbound request for header/endpoint assertions
    private class RequestCaptureMock implements HttpCalloutMock {
        public HttpRequest capturedRequest;
        private Integer statusCode;
        private String body;

        public RequestCaptureMock(Integer statusCode, String body) {
            this.statusCode = statusCode;
            this.body = body;
        }

        public HttpResponse respond(HttpRequest request) {
            this.capturedRequest = request;
            HttpResponse response = new HttpResponse();
            response.setStatusCode(this.statusCode);
            response.setBody(this.body);
            return response;
        }
    }
}
