@isTest
private class RI_PolicyShortLinkUpdateHelper_TEST {
    @TestSetup
    static void setup() {
        // Create custom setting
        RI_Tiny_URL__c settings = new RI_Tiny_URL__c(
            URL__c = 'https://api.tinyurl.com/create',
            API_Token__c = 'test-token'
        );
        insert settings;
    }

    // Mock HTTP Response for successful call
    private class TinyUrlCalloutMock implements HttpCalloutMock {
        /**
         * @description Respond to the HTTP request
         * @param req The HTTP request
         * @return The HTTP response
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(
                '{"data":{"domain":"rngds.info","alias":"abc123","tiny_url":"https://rngds.info/abc123","url":"https://customer.renegadeinsurance.com/app/renewal-summary/a0WPY000005Ve4N2AS"},"code":0,"errors":[]}'
            );
            res.setStatusCode(200);
            return res;
        }
    }

    @isTest
    static void testUpdatePoliciesWithRenewalSummaryShortLink() {
        // Step 1: Create test data

        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        VRNA__Policy__c priorExpiredPolicy = RI_TestUtility.createWrittenPolicy(account.Id, false);
        insert priorExpiredPolicy;

        VRNA__Policy__c policy = RI_TestUtility.createWrittenPolicy(account.Id, false);
        policy.VRNA__Prior_Expired_Policy__c = priorExpiredPolicy.Id;
        insert policy;

        // Step 2: Set mock callout
        Test.setMock(HttpCalloutMock.class, new TinyUrlCalloutMock());

        // Step 3: Call @future method in test context
        Test.startTest();
        RI_PolicyShortLinkUpdateHelper.updatePoliciesWithRenewalSummaryShortLink(new List<VRNA__Policy__c>{ policy });
        Test.stopTest(); // This ensures the @future method is run

        // Step 4: Query and assert the updated record
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Customer_Renewal_Short_Url__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
            LIMIT 1
        ];

        System.assertNotEquals(null, updatedPolicy.Customer_Renewal_Short_Url__c, 'Short URL should be populated');
        System.assertEquals(
            'https://rngds.info/abc123',
            updatedPolicy.Customer_Renewal_Short_Url__c,
            'Short URL should be populated'
        );
    }

    @isTest
    static void testUpdateWithEmptyPolicyList() {
        Test.startTest();
        RI_PolicyShortLinkUpdateHelper.updatePoliciesWithRenewalSummaryShortLink(new List<VRNA__Policy__c>());
        Test.stopTest();
        List<VRNA__Policy__c> allPolicies = [SELECT Id, Customer_Renewal_Short_Url__c FROM VRNA__Policy__c];
        System.assertEquals(
            0,
            allPolicies.size(),
            'No policy records should be created or modified when an empty list is passed'
        );
    }

    @isTest
    static void testCalloutFailureHandling() {
        // Step 1: Insert test policy
        VRNA__Policy__c policy = new VRNA__Policy__c(Name = 'Policy With Error');
        insert policy;

        // Step 2: Set mock that throws an error
        Test.setMock(HttpCalloutMock.class, new MockFailingTinyUrlCallout());

        // Step 3: Execute
        Test.startTest();
        RI_PolicyShortLinkUpdateHelper.updatePoliciesWithRenewalSummaryShortLink(new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        // Step 4: Verify no short URL is populated
        VRNA__Policy__c updated = [SELECT Customer_Renewal_Short_Url__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(
            null,
            updated.Customer_Renewal_Short_Url__c,
            'Short URL should not be set when callout fails'
        );
    }

    // Helper mock to simulate a failed callout
    private class MockFailingTinyUrlCallout implements HttpCalloutMock {
        /**
         * @description Respond to the HTTP request
         * @param req The HTTP request
         * @return The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('{"error": "Internal Server Error"}');
            return res;
        }
    }
}
