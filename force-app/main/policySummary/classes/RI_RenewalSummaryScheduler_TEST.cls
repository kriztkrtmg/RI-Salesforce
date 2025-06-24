@IsTest
private class RI_RenewalSummaryScheduler_TEST {
    private class CompositeCalloutMock implements HttpCalloutMock {
        private String policyId;
        public CompositeCalloutMock(String policyId) {
            this.policyId = policyId;
        }
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            if (req.getEndpoint().contains('/token')) {
                res.setStatusCode(200);
                res.setBody(
                    '{"status":200,"message":"Token generated successfully","timestamp":"2025-05-09T14:46:55.770009Z","data":{"access_token":"dummy_token","token_type":"bearer"}}'
                );
            } else if (req.getEndpoint().contains('/policydifferences') || req.getEndpoint().contains('/compare')) {
                res.setStatusCode(200);
                res.setBody(
                    '{"status":200,"message":"Summary already exists","timestamp":"2025-05-08T17:21:27.227851Z","data":{"policy_id":"' +
                        policyId +
                        '","comparison_id":"18ea5bfa-82b7-4ca5-a71e-17f94a1983ae","comparison_result":"Policy 429268923 (Allstate)"}}'
                );
            } else {
                res.setStatusCode(400);
                res.setBody('{"error":"Unexpected endpoint"}');
            }
            return res;
        }
    }

    private class CompositeCalloutFailedMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(400);
            res.setBody('{"error":"Unexpected endpoint"}');
            return res;
        }
    }

    @IsTest
    static void testBatchExecutionRenewal() {
        Account account = RI_TestUtility.createAccount('Test Account');

        RI_Kaleidoscope_Creds__c setting = new RI_Kaleidoscope_Creds__c(
            url__c = 'https://api.example.com',
            username__c = 'user',
            password__c = 'user'
        );
        insert setting;

        VRNA__Policy__c priorPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert priorPolicy;

        VRNA__Policy__c currentPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        currentPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
        insert currentPolicy;
        // Register the composite mock
        Test.setMock(HttpCalloutMock.class, new CompositeCalloutMock(currentPolicy.Id));
        Test.startTest();
        Set<Id> policyIds = new Set<Id>{ currentPolicy.Id };
        RI_RenewalSummaryScheduler scheduler = new RI_RenewalSummaryScheduler(policyIds, 'RENEWAL');
        Database.executeBatch(scheduler, 1);
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Renewal_Summary__c FROM VRNA__Policy__c WHERE Id = :currentPolicy.Id];
        System.assertEquals(
            'Policy 429268923 (Allstate)',
            updatedPolicy.Renewal_Summary__c,
            'Renewal Summary should be set'
        );
    }

    @IsTest
    static void testBatchExecutionCompare() {
        Account account = RI_TestUtility.createAccount('Test Account');

        RI_Kaleidoscope_Creds__c setting = new RI_Kaleidoscope_Creds__c(
            url__c = 'https://api.example.com',
            username__c = 'user',
            password__c = 'user'
        );
        insert setting;

        VRNA__Policy__c priorPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert priorPolicy;

        VRNA__Policy__c currentPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        currentPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
        insert currentPolicy;
        // Register the composite mock
        Test.setMock(HttpCalloutMock.class, new CompositeCalloutMock(currentPolicy.Id));
        Test.startTest();
        Set<Id> policyIds = new Set<Id>{ currentPolicy.Id };
        RI_RenewalSummaryScheduler scheduler = new RI_RenewalSummaryScheduler(policyIds, 'COMPARE');
        Database.executeBatch(scheduler, 1);
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [
            SELECT Comparison_Summary__c
            FROM VRNA__Policy__c
            WHERE Id = :currentPolicy.Id
        ];
        System.assertEquals(
            'Policy 429268923 (Allstate)',
            updatedPolicy.Comparison_Summary__c,
            'Comparison Summary should be set'
        );
    }

    @IsTest
    static void testBatchFailedExecution() {
        // Register the composite mock
        Test.setMock(HttpCalloutMock.class, new CompositeCalloutFailedMock());

        Account account = RI_TestUtility.createAccount('Test Account');

        RI_Kaleidoscope_Creds__c setting = new RI_Kaleidoscope_Creds__c(
            url__c = 'https://api.example.com',
            username__c = 'user',
            password__c = 'user'
        );
        insert setting;

        VRNA__Policy__c priorPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert priorPolicy;

        VRNA__Policy__c currentPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        currentPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
        insert currentPolicy;

        Test.startTest();
        Set<Id> policyIds = new Set<Id>{ currentPolicy.Id };
        RI_RenewalSummaryScheduler scheduler = new RI_RenewalSummaryScheduler(policyIds, 'RENEWAL');
        Database.executeBatch(scheduler, 1);
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Renewal_Summary__c FROM VRNA__Policy__c WHERE Id = :currentPolicy.Id];
        System.assertEquals(null, updatedPolicy.Renewal_Summary__c, 'Renewal Summary should not be set');
    }

    @IsTest
    static void testSchedulerExecution() {
        RI_Kaleidoscope_Creds__c setting = new RI_Kaleidoscope_Creds__c(
            url__c = 'https://api.example.com',
            username__c = 'user',
            password__c = 'user'
        );

        insert setting;
        VRNA__Policy__c priorPolicy = new VRNA__Policy__c(Name = 'Old Policy');
        insert priorPolicy;

        VRNA__Policy__c currentPolicy = new VRNA__Policy__c(
            Name = 'New Policy',
            VRNA__Prior_Expired_Policy__c = priorPolicy.Id
        );
        insert currentPolicy;

        Test.setMock(HttpCalloutMock.class, new CompositeCalloutMock(currentPolicy.Id));

        Test.startTest();
        Set<Id> policyIds = new Set<Id>{ currentPolicy.Id };
        String jobId = System.schedule(
            'Test Renewal Summary Job',
            '0 0 0 1 1 ? 2050',
            new RI_RenewalSummaryScheduler(policyIds, 'RENEWAL')
        );
        Test.stopTest();

        System.assertNotEquals(null, jobId, 'Scheduled job should have a job ID');
    }
}
