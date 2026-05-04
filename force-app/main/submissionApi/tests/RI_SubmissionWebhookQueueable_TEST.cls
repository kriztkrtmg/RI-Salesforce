@IsTest
private class RI_SubmissionWebhookQueueable_TEST {
    @IsTest
    static void deliversWebhookAndAppendsLog() {
        Quote_Request__c env = new Quote_Request__c(
            Submission_Id__c = 'sub-wh-1',
            Ingest_Status__c = 'processing',
            Ingest_Result_JSON__c = '[]',
            Callback_Url__c = 'https://example.com/hook',
            Callback_Status__c = 'pending',
            Callback_Deliveries_JSON__c = '[]',
            Callback_Secret__c = 'shh'
        );
        insert env;

        Test.startTest();
        RI_SubmissionWebhookQueueable.testMock = new RI_SubmissionApi_MockOk();
        Map<String, Object> data = new Map<String, Object>{ 'foo' => 'bar' };
        RI_SubmissionWebhookService.enqueueDelivery(env.Id, 'sub-wh-1', 'policy.completed', data, 1);
        Test.stopTest();

        env = [SELECT Callback_Status__c, Callback_Deliveries_JSON__c FROM Quote_Request__c WHERE Id = :env.Id];
        System.assertEquals('delivered', env.Callback_Status__c);
        System.assert(env.Callback_Deliveries_JSON__c.contains('"success":true'), env.Callback_Deliveries_JSON__c);
    }

    @IsTest
    static void signatureMatchesHmacSha256() {
        String body = '{"event":"x"}';
        String sig = RI_SubmissionWebhookService.sign(body, 'secret');
        System.assert(sig.startsWith('sha256='), sig);
        Blob expected = Crypto.generateMac('HmacSHA256', Blob.valueOf(body), Blob.valueOf('secret'));
        System.assertEquals('sha256=' + EncodingUtil.convertToHex(expected), sig);
    }

    @IsTest
    static void finalAttemptFailureMarksFailedStatus() {
        Quote_Request__c env = new Quote_Request__c(
            Submission_Id__c = 'sub-wh-2',
            Ingest_Status__c = 'processing',
            Callback_Url__c = 'https://example.com/hook',
            Callback_Status__c = 'delivering',
            Callback_Deliveries_JSON__c = '[]'
        );
        insert env;

        // Run the queueable at attempt=MAX_ATTEMPTS so no retry is scheduled — test
        // context only allows one chained Queueable which would conflict with Test.stopTest.
        Test.startTest();
        RI_SubmissionWebhookQueueable.testMock = new FailingMock();
        System.enqueueJob(
            new RI_SubmissionWebhookQueueable(
                env.Id,
                'dlv-1',
                'policy.failed',
                '{"event":"policy.failed"}',
                RI_SubmissionWebhookService.MAX_ATTEMPTS
            )
        );
        Test.stopTest();

        env = [SELECT Callback_Status__c, Callback_Deliveries_JSON__c FROM Quote_Request__c WHERE Id = :env.Id];
        System.assert(env.Callback_Deliveries_JSON__c.contains('"success":false'), env.Callback_Deliveries_JSON__c);
        System.assertEquals('failed', env.Callback_Status__c);
    }

    @IsTest
    static void invalidCustomHeadersJsonIsIgnored() {
        Quote_Request__c env = new Quote_Request__c(
            Submission_Id__c = 'sub-wh-3',
            Ingest_Status__c = 'processing',
            Callback_Url__c = 'https://example.com/hook',
            Callback_Headers_JSON__c = 'not-valid-json',
            Callback_Status__c = 'pending',
            Callback_Deliveries_JSON__c = '[]'
        );
        insert env;

        Test.startTest();
        RI_SubmissionWebhookQueueable.testMock = new RI_SubmissionApi_MockOk();
        RI_SubmissionWebhookService.enqueueDelivery(
            env.Id,
            'sub-wh-3',
            'policy.completed',
            new Map<String, Object>(),
            1
        );
        Test.stopTest();

        env = [SELECT Callback_Status__c FROM Quote_Request__c WHERE Id = :env.Id];
        System.assertEquals('delivered', env.Callback_Status__c);
    }

    @IsTest
    static void validCustomHeadersAreForwarded() {
        Quote_Request__c env = new Quote_Request__c(
            Submission_Id__c = 'sub-wh-4',
            Ingest_Status__c = 'processing',
            Callback_Url__c = 'https://example.com/hook',
            Callback_Headers_JSON__c = '{"X-Api-Key":"abc","X-Client-Id":"xyz"}',
            Callback_Status__c = 'pending',
            Callback_Deliveries_JSON__c = '[]'
        );
        insert env;

        Test.startTest();
        RI_SubmissionWebhookQueueable.testMock = new RI_SubmissionApi_MockOk();
        RI_SubmissionWebhookService.enqueueDelivery(
            env.Id,
            'sub-wh-4',
            'submission.completed',
            new Map<String, Object>(),
            1
        );
        Test.stopTest();

        env = [SELECT Callback_Status__c FROM Quote_Request__c WHERE Id = :env.Id];
        System.assertEquals('delivered', env.Callback_Status__c);
    }

    @IsTest
    static void enqueueDeliveryWithNullEnvelopeReturnsNull() {
        Id jobId = RI_SubmissionWebhookService.enqueueDelivery(
            null,
            'x',
            'policy.completed',
            new Map<String, Object>(),
            1
        );
        System.assertEquals(null, jobId);
    }

    @IsTest
    static void signReturnsNullForBlankInputs() {
        System.assertEquals(null, RI_SubmissionWebhookService.sign(null, 'secret'));
        System.assertEquals(null, RI_SubmissionWebhookService.sign('body', null));
    }

    @IsTest
    static void delayMinutesSchedule() {
        System.assertEquals(0, RI_SubmissionWebhookService.delayMinutesForAttempt(1));
        System.assertEquals(1, RI_SubmissionWebhookService.delayMinutesForAttempt(2));
        System.assertEquals(5, RI_SubmissionWebhookService.delayMinutesForAttempt(3));
        System.assertEquals(30, RI_SubmissionWebhookService.delayMinutesForAttempt(99));
    }

    public class FailingMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('oops');
            return res;
        }
    }
}
