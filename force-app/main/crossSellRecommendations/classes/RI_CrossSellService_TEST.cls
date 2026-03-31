@IsTest
private class RI_CrossSellService_TEST {
    private static final String MOCK_RESPONSE =
        '{"recommendations":[' +
        '{"coverage_type":"AUTO","priority":"HIGH","likelihood_to_convert":90,"estimated_monthly_premium":2400,"estimated_annual_savings":1440,"best_time_to_act":"AT_RENEWAL","days_until_best_time":45,"reasoning":"Customer has Home but no Auto.","vehicles":[],"drivers":[]},' +
        '{"coverage_type":"FLOOD","priority":"CRITICAL","likelihood_to_convert":85,"estimated_monthly_premium":800,"estimated_annual_savings":480,"best_time_to_act":"IMMEDIATELY","days_until_best_time":0,"reasoning":"In flood zone.","vehicles":[],"drivers":[]},' +
        '{"coverage_type":"UMBRELLA","priority":"MEDIUM","likelihood_to_convert":60,"estimated_monthly_premium":400,"estimated_annual_savings":200,"best_time_to_act":"AT_NEXT_CONTACT","days_until_best_time":30,"reasoning":"High net worth.","vehicles":[],"drivers":[]}' +
        ']}';

    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            Account acc = RI_TestUtility.createAccount('CrossSellTest');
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
        Account acc = [SELECT Id FROM Account WHERE Name = 'CrossSellTest' LIMIT 1];

        System.runAs(u) {
            Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, MOCK_RESPONSE));

            Test.startTest();
            List<RI_CrossSellDTO.Recommendation> recs = RI_CrossSellService.getRecommendations(acc.Id);
            Test.stopTest();

            System.assertEquals(3, recs.size(), 'Should return 3 recommendations');
            System.assertEquals('CRITICAL', recs[0].priority, 'First should be CRITICAL priority');
            System.assertEquals('HIGH', recs[1].priority, 'Second should be HIGH priority');
            System.assertEquals('MEDIUM', recs[2].priority, 'Third should be MEDIUM priority');
        }
    }

    @IsTest
    static void testGetRecommendations_InvalidAccountId() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];

        System.runAs(u) {
            Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, MOCK_RESPONSE));

            Test.startTest();
            try {
                Id fakeAccountId = RI_TestUtility.getFakeId(Account.SObjectType);
                RI_CrossSellService.getRecommendations(fakeAccountId);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage().contains('Account not found'), 'Should mention account not found');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetExistingPolicyTypes() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        Account acc = [SELECT Id FROM Account WHERE Name = 'CrossSellTest' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            List<String> policyTypes = RI_CrossSellService.getExistingPolicyTypes(acc.Id);
            Test.stopTest();

            System.assert(policyTypes.contains('Homeowners'), 'Should contain Homeowners');
        }
    }

    @IsTest
    static void testSortByPriority() {
        List<RI_CrossSellDTO.Recommendation> recs = new List<RI_CrossSellDTO.Recommendation>();

        RI_CrossSellDTO.Recommendation low = new RI_CrossSellDTO.Recommendation();
        low.priority = 'LOW';
        low.coverage_type = 'UMBRELLA';
        recs.add(low);

        RI_CrossSellDTO.Recommendation critical = new RI_CrossSellDTO.Recommendation();
        critical.priority = 'CRITICAL';
        critical.coverage_type = 'FLOOD';
        recs.add(critical);

        RI_CrossSellDTO.Recommendation high = new RI_CrossSellDTO.Recommendation();
        high.priority = 'HIGH';
        high.coverage_type = 'AUTO';
        recs.add(high);

        Test.startTest();
        List<RI_CrossSellDTO.Recommendation> sorted = RI_CrossSellService.sortByPriority(recs);
        Test.stopTest();

        System.assertEquals('CRITICAL', sorted[0].priority, 'First should be CRITICAL');
        System.assertEquals('HIGH', sorted[1].priority, 'Second should be HIGH');
        System.assertEquals('LOW', sorted[2].priority, 'Third should be LOW');
    }

    @IsTest
    static void testBuildRequest() {
        Account acc = new Account();
        acc.Id = RI_TestUtility.getFakeId(Account.SObjectType);
        acc.BillingState = 'FL';
        acc.BillingPostalCode = '33101';

        List<String> policyTypes = new List<String>{ 'Homeowners', 'Personal Auto' };

        Test.startTest();
        RI_CrossSellDTO.RecommendationRequest request = RI_CrossSellService.buildRequest(acc, policyTypes);
        Test.stopTest();

        System.assertEquals(acc.Id, request.account_id, 'Account ID should match');
        System.assertEquals(2, request.existing_policies.size(), 'Should have 2 policy types');
        System.assertEquals('FL', request.demographics.state, 'State should be FL');
        System.assertEquals('33101', request.demographics.zip, 'Zip should be 33101');
    }

    // TC-029 — Cancelled/lapsed policies must NOT be included in existing_policies
    @IsTest
    static void testGetExistingPolicyTypes_ExcludesCancelledPolicies() {
        User adminUser = RI_TestUtility.createAdminUser();
        Account acc;
        System.runAs(adminUser) {
            acc = RI_TestUtility.createAccount('CrossSellCancelledTest');
            acc.BillingState = 'FL';
            acc.BillingStateCode = 'FL';
            acc.BillingPostalCode = '33101';
            insert acc;

            // Active policy — should be included
            VRNA__Policy__c activePolicy = RI_TestUtility.createPolicy(acc.Id, 'Active', false);
            activePolicy.VRNA__Policy_Type__c = 'Homeowners';
            insert activePolicy;

            // Cancelled policy — should be excluded
            VRNA__Policy__c cancelledPolicy = RI_TestUtility.createPolicy(acc.Id, 'Cancelled', false);
            cancelledPolicy.VRNA__Policy_Type__c = 'Personal Auto';
            insert cancelledPolicy;
        }

        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        System.runAs(u) {
            Test.startTest();
            List<String> policyTypes = RI_CrossSellService.getExistingPolicyTypes(acc.Id);
            Test.stopTest();

            System.assert(policyTypes.contains('Homeowners'), 'Active Homeowners policy should be included');
            System.assert(
                !policyTypes.contains('Personal Auto'),
                'Cancelled Personal Auto policy must NOT be included'
            );
            System.assertEquals(1, policyTypes.size(), 'Only 1 active policy type should be returned');
        }
    }

    // TC-054 — Account with zero policies returns empty list without exception
    @IsTest
    static void testGetExistingPolicyTypes_NoPolicies() {
        User adminUser = RI_TestUtility.createAdminUser();
        Account acc;
        System.runAs(adminUser) {
            acc = RI_TestUtility.createAccount('CrossSellNoPoliciesTest');
            acc.BillingState = 'TX';
            acc.BillingStateCode = 'TX';
            acc.BillingPostalCode = '75001';
            insert acc;
            // Intentionally no policies created
        }

        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        System.runAs(u) {
            Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, '{"recommendations":[]}'));

            Test.startTest();
            List<String> policyTypes = RI_CrossSellService.getExistingPolicyTypes(acc.Id);
            Test.stopTest();

            System.assertNotEquals(null, policyTypes, 'Result should not be null for account with no policies');
            System.assertEquals(0, policyTypes.size(), 'Empty list expected for account with no policies');
        }
    }

    // TC — Shipping address used as fallback when billing address is blank
    @IsTest
    static void testBuildRequest_ShippingAddressFallback() {
        Account acc = new Account();
        acc.Id = RI_TestUtility.getFakeId(Account.SObjectType);
        // Billing blank
        acc.BillingState = null;
        acc.BillingPostalCode = null;
        // Shipping populated
        acc.ShippingState = 'TX';
        acc.ShippingPostalCode = '75001';

        List<String> policyTypes = new List<String>{ 'Personal Auto' };

        Test.startTest();
        RI_CrossSellDTO.RecommendationRequest request = RI_CrossSellService.buildRequest(acc, policyTypes);
        Test.stopTest();

        System.assertEquals('TX', request.demographics.state, 'Should fall back to ShippingState');
        System.assertEquals('75001', request.demographics.zip, 'Should fall back to ShippingPostalCode');
    }

    // TC-010 — API returning empty recommendations list returns empty Java list (not null)
    @IsTest
    static void testGetRecommendations_ApiReturnsEmptyList() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        Account acc = [SELECT Id FROM Account WHERE Name = 'CrossSellTest' LIMIT 1];

        System.runAs(u) {
            Test.setMock(HttpCalloutMock.class, new CrossSellMock(200, '{"recommendations":[]}'));

            Test.startTest();
            List<RI_CrossSellDTO.Recommendation> recs = RI_CrossSellService.getRecommendations(acc.Id);
            Test.stopTest();

            System.assertNotEquals(null, recs, 'Result must never be null — use empty list instead');
            System.assertEquals(0, recs.size(), 'Should return empty list when API returns zero recommendations');
        }
    }

    // TC — Unknown priority values sort last without exception
    @IsTest
    static void testSortByPriority_UnknownPriorityGoesLast() {
        List<RI_CrossSellDTO.Recommendation> recs = new List<RI_CrossSellDTO.Recommendation>();

        RI_CrossSellDTO.Recommendation unknown = new RI_CrossSellDTO.Recommendation();
        unknown.priority = 'UNKNOWN_FUTURE_VALUE';
        unknown.coverage_type = 'CYBER';
        recs.add(unknown);

        RI_CrossSellDTO.Recommendation critical = new RI_CrossSellDTO.Recommendation();
        critical.priority = 'CRITICAL';
        critical.coverage_type = 'FLOOD';
        recs.add(critical);

        Test.startTest();
        List<RI_CrossSellDTO.Recommendation> sorted = RI_CrossSellService.sortByPriority(recs);
        Test.stopTest();

        System.assertEquals('CRITICAL', sorted[0].priority, 'CRITICAL should sort first');
        System.assertEquals('UNKNOWN_FUTURE_VALUE', sorted[1].priority, 'Unknown priority should sort last');
    }

    // TC — Duplicate policy types on the same account are deduplicated
    @IsTest
    static void testGetExistingPolicyTypes_DeduplicatesPolicyTypes() {
        User adminUser = RI_TestUtility.createAdminUser();
        Account acc;
        System.runAs(adminUser) {
            acc = RI_TestUtility.createAccount('CrossSellDupePolicyTest');
            acc.BillingState = 'FL';
            acc.BillingStateCode = 'FL';
            acc.BillingPostalCode = '33101';
            insert acc;

            // Two active Homeowners policies on same account
            VRNA__Policy__c p1 = RI_TestUtility.createPolicy(acc.Id, 'Active', false);
            p1.VRNA__Policy_Type__c = 'Homeowners';
            VRNA__Policy__c p2 = RI_TestUtility.createPolicy(acc.Id, 'Active', false);
            p2.VRNA__Policy_Type__c = 'Homeowners';
            insert new List<VRNA__Policy__c>{ p1, p2 };
        }

        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND IsActive = TRUE LIMIT 1];
        System.runAs(u) {
            Test.startTest();
            List<String> policyTypes = RI_CrossSellService.getExistingPolicyTypes(acc.Id);
            Test.stopTest();

            System.assertEquals(1, policyTypes.size(), 'Duplicate policy types should be deduplicated to 1');
            System.assertEquals('Homeowners', policyTypes[0], 'Should contain Homeowners exactly once');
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
