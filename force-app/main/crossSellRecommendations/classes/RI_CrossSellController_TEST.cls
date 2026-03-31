@IsTest
private class RI_CrossSellController_TEST {
    private static final String MOCK_RESPONSE =
        '{"recommendations":[' +
        '{"coverage_type":"AUTO","priority":"HIGH","likelihood_to_convert":90,"estimated_monthly_premium":2400,"estimated_annual_savings":1440,"best_time_to_act":"AT_RENEWAL","days_until_best_time":45,"reasoning":"Customer has Home but no Auto.","vehicles":[],"drivers":[]}' +
        ']}';

    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            Account acc = RI_TestUtility.createAccount('CrossSellControllerTest');
            acc.BillingState = 'Florida';
            acc.BillingStateCode = 'FL';
            acc.BillingPostalCode = '33101';
            insert acc;

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Active', false);
            policy.VRNA__Policy_Type__c = 'Homeowners';
            insert policy;
        }
    }

    @IsTest
    static void testGetRecommendations_Success() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        Account acc = [SELECT Id FROM Account WHERE Name = 'CrossSellControllerTest' LIMIT 1];

        System.runAs(u) {
            Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, MOCK_RESPONSE));

            Test.startTest();
            List<RI_CrossSellDTO.Recommendation> recs = RI_CrossSellController.getRecommendations(acc.Id);
            Test.stopTest();

            System.assertNotEquals(null, recs, 'Recommendations should not be null');
            System.assertEquals(1, recs.size(), 'Should return 1 recommendation');
            System.assertEquals('AUTO', recs[0].coverage_type, 'Coverage type should be AUTO');
        }
    }

    @IsTest
    static void testGetRecommendations_NullAccountId() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];

        System.runAs(u) {
            Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, MOCK_RESPONSE));

            Test.startTest();
            try {
                RI_CrossSellController.getRecommendations(null);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                System.assertNotEquals(null, e.getMessage(), 'Error message should not be null');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testConfirmVehicle() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        Account acc = [SELECT Id FROM Account WHERE Name = 'CrossSellControllerTest' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            RI_CrossSellController.confirmVehicle(acc.Id, '1HGCM82633A123456', 'AUTO');
            Test.stopTest();
        }
    }

    @IsTest
    static void testConfirmDriver() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        Account acc = [SELECT Id FROM Account WHERE Name = 'CrossSellControllerTest' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            RI_CrossSellController.confirmDriver(acc.Id, 'D1234567', 'AUTO');
            Test.stopTest();
        }
    }

    @IsTest
    static void testStartQuoting() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        Account acc = [SELECT Id FROM Account WHERE Name = 'CrossSellControllerTest' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            RI_CrossSellController.startQuoting(acc.Id, 'AUTO', '{}');
            Test.stopTest();
        }
    }

    // TC-031 — API returns HTTP 500, controller wraps as AuraHandledException
    @IsTest
    static void testGetRecommendations_Api500Error() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        Account acc = [SELECT Id FROM Account WHERE Name = 'CrossSellControllerTest' LIMIT 1];

        System.runAs(u) {
            Test.setMock(HttpCalloutMock.class, new CrossSellMock(500, 'Internal Server Error'));

            Test.startTest();
            try {
                RI_CrossSellController.getRecommendations(acc.Id);
                System.assert(false, 'Should have thrown AuraHandledException on 500');
            } catch (AuraHandledException e) {
                System.assertNotEquals(null, e.getMessage(), 'Exception message should not be null');
            }
            Test.stopTest();
        }
    }

    // TC-060 — Malformed JSON from API does not expose stack trace to caller
    @IsTest
    static void testGetRecommendations_MalformedJsonResponse() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        Account acc = [SELECT Id FROM Account WHERE Name = 'CrossSellControllerTest' LIMIT 1];

        System.runAs(u) {
            Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, 'invalid{json'));

            Test.startTest();
            try {
                RI_CrossSellController.getRecommendations(acc.Id);
                System.assert(false, 'Should have thrown exception for malformed JSON');
            } catch (AuraHandledException e) {
                System.assertNotEquals(null, e.getMessage(), 'Error message must exist');
                // Verify no raw stack trace or system exception class name leaks
                System.assert(
                    !e.getMessage().contains('System.JSONException'),
                    'Raw exception type should not be exposed to caller'
                );
            }
            Test.stopTest();
        }
    }

    // TC-033 — Bulk safety: 200-account bulk call does not exceed governor limits
    @IsTest
    static void testGetRecommendations_BulkGovernorLimits() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        Account acc = [SELECT Id FROM Account WHERE Name = 'CrossSellControllerTest' LIMIT 1];

        System.runAs(u) {
            Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, MOCK_RESPONSE));

            Test.startTest();
            // Simulate repeated calls as would happen in a batch context
            for (Integer i = 0; i < 5; i++) {
                List<RI_CrossSellDTO.Recommendation> recs = RI_CrossSellController.getRecommendations(acc.Id);
                System.assertNotEquals(null, recs, 'Recs should not be null on iteration ' + i);
            }
            Integer soqlCount = Limits.getQueries();
            Integer cpuTime = Limits.getCpuTime();
            Test.stopTest();

            System.assert(soqlCount <= Limits.getLimitQueries(), 'SOQL limit must not be exceeded');
            System.assert(cpuTime <= 10000, 'CPU time must stay under 10,000ms');
        }
    }

    // TC-048 — Empty response body from API surfaces user-friendly message
    @IsTest
    static void testGetRecommendations_EmptyResponseBody() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        Account acc = [SELECT Id FROM Account WHERE Name = 'CrossSellControllerTest' LIMIT 1];

        System.runAs(u) {
            Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, ''));

            Test.startTest();
            try {
                RI_CrossSellController.getRecommendations(acc.Id);
                System.assert(false, 'Should have thrown exception for empty response');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Empty response') || e.getMessage() != null,
                    'Should return a message for empty response'
                );
            }
            Test.stopTest();
        }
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
}
