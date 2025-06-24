@IsTest
private class RI_PolicySummaryScheduler_TEST {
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
            } else if (req.getEndpoint().contains('/summary')) {
                res.setStatusCode(200);
                res.setBody(
                    '{"status":200,"message":"Summary already exists","timestamp":"2025-05-08T17:21:27.227851Z","data":{"policy_id":"' +
                        policyId +
                        '","summary_id":"18ea5bfa-82b7-4ca5-a71e-17f94a1983ae","human_summary":"<p>Policy 429268923 (Allstate)</p>"}}'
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
    static void testBatchExecution() {
        // Create all required test data before Test.startTest()
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        policy.VRNA__Effective_Date__c = Date.today().addDays(-10);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(355);
        policy.VRNA__Policy_Type__c = 'Personal Auto';
        insert policy;

        VRNA__Change_Request_Endorsement__c policyChange = RI_TestUtility.createEndorsement(policy.Id);
        policyChange.VRNA__Endorsement_Effective_Date__c = Date.today().addDays(5);
        insert policyChange;

        VRNA__PL_Vehicle__c vehicle = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
        insert vehicle;

        VRNA__PL_Schedule__c schedule = RI_TestUtility.createPLDriverSchedule(policy.Id, null);
        schedule.RecordTypeId = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
            .get('PL Drivers')
            .getRecordTypeId();
        insert schedule;

        VRNA__PL_Coverage_Options__c coverage = RI_TestUtility.createAutoCoverage(policy.Id, 75000, 150000, 75000);
        insert coverage;

        RI_Kaleidoscope_Creds__c setting = new RI_Kaleidoscope_Creds__c(
            url__c = 'https://api.example.com',
            username__c = 'user',
            password__c = 'user'
        );
        insert setting;
        // Register the mock
        Test.setMock(HttpCalloutMock.class, new CompositeCalloutMock(policy.Id));

        Test.startTest();
        Set<Id> policyIds = new Set<Id>{ policy.Id };
        RI_PolicySummaryScheduler scheduler = new RI_PolicySummaryScheduler(policyIds);
        Database.executeBatch(scheduler, 1);
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Policy_Summary__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(
            '<p>Policy 429268923 (Allstate)</p>',
            updatedPolicy.Policy_Summary__c,
            'Policy Summary should be set'
        );
    }

    @IsTest
    static void testFailedBatchExecution() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        policy.VRNA__Policy_Type__c = 'Personal Auto';
        insert policy;

        RI_Kaleidoscope_Creds__c setting = new RI_Kaleidoscope_Creds__c(
            url__c = 'https://api.example.com',
            username__c = 'user',
            password__c = 'user'
        );
        insert setting;
        // Register the mock
        Test.setMock(HttpCalloutMock.class, new CompositeCalloutFailedMock());

        Test.startTest();
        Set<Id> policyIds = new Set<Id>{ policy.Id };
        RI_PolicySummaryScheduler scheduler = new RI_PolicySummaryScheduler(policyIds);
        Database.executeBatch(scheduler, 1);
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Policy_Summary__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(null, updatedPolicy.Policy_Summary__c, 'Policy Summary should not be set');
    }
}
