@IsTest
private class RI_SubmissionRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/submissions';

    @TestSetup
    static void setup() {
        RI_SubmissionApi_TestData.adminUser();
    }

    private static String bodyFor(RI_SubmissionDTO dto) {
        return JSON.serialize(dto);
    }

    private static void setRestContext(String method, String uri, String body) {
        RestRequest req = new RestRequest();
        req.httpMethod = method;
        req.requestURI = uri;
        if (body != null) {
            req.requestBody = Blob.valueOf(body);
        }
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    @IsTest
    static void postAcceptsAndEnqueues() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-a', 'acc-a');
            setRestContext('POST', BASE_PATH, bodyFor(dto));

            Test.startTest();
            RI_SubmissionWebhookQueueable.testMock = new RI_SubmissionApi_MockOk();
            RI_SubmissionRestApi.handlePost();
            Test.stopTest();

            System.assertEquals(206, RestContext.response.statusCode, 'expected partial-success accepted response');
            List<Quote_Request__c> envelopes = [
                SELECT Id, Submission_Id__c, Ingest_Status__c
                FROM Quote_Request__c
                WHERE Submission_Id__c = 'sub-a'
            ];
            System.assertEquals(1, envelopes.size());
            List<Account> accts = [SELECT Id FROM Account WHERE Legacy_AccountId__c = 'acc-a'];
            System.assertEquals(1, accts.size());
        }
    }

    @IsTest
    static void postReplayReturnsCached() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-b', 'acc-b');
            setRestContext('POST', BASE_PATH, bodyFor(dto));
            Test.startTest();
            RI_SubmissionWebhookQueueable.testMock = new RI_SubmissionApi_MockOk();
            RI_SubmissionRestApi.handlePost();
            Test.stopTest();

            // Force cached branch: mark envelope completed then replay.
            Quote_Request__c env = [SELECT Id FROM Quote_Request__c WHERE Submission_Id__c = 'sub-b' LIMIT 1];
            env.Ingest_Status__c = 'completed';
            update env;

            setRestContext('POST', BASE_PATH, bodyFor(dto));
            RI_SubmissionRestApi.handlePost();
            System.assertEquals(200, RestContext.response.statusCode, 'replay should be OK (200)');
            String responseBody = RestContext.response.responseBody.toString();
            System.assert(responseBody.contains('"cached":true'), responseBody);
        }
    }

    @IsTest
    static void postRejectsInvalidJson() {
        setRestContext('POST', BASE_PATH, '{ not-json');
        RI_SubmissionRestApi.handlePost();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void postRejectsMissingAccount() {
        RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-c', 'acc-c');
        dto.account = null;
        setRestContext('POST', BASE_PATH, bodyFor(dto));
        RI_SubmissionRestApi.handlePost();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void getReturnsEnvelope() {
        Quote_Request__c env = new Quote_Request__c(
            Submission_Id__c = 'sub-x',
            Ingest_Status__c = 'completed',
            Ingest_Result_JSON__c = '[{"policyIndex":0,"status":"ok"}]'
        );
        insert env;

        setRestContext('GET', BASE_PATH + '/sub-x', null);
        RI_SubmissionRestApi.handleGet();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('"submissionId":"sub-x"'), body);
        System.assert(body.contains('"ingestStatus":"completed"'), body);
    }

    @IsTest
    static void getMissingIdReturns400() {
        setRestContext('GET', BASE_PATH, null);
        RI_SubmissionRestApi.handleGet();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void getUnknownIdReturns404() {
        setRestContext('GET', BASE_PATH + '/unknown', null);
        RI_SubmissionRestApi.handleGet();
        System.assertEquals(404, RestContext.response.statusCode);
    }

    @IsTest
    static void normalizeReservedKeysRenamesConflicts() {
        String raw = '{"a":{"currency":"USD","limit":100,"use":"x"}}';
        String out = RI_SubmissionRestApi.normalizeReservedKeys(raw);
        System.assert(out.contains('"currencyIso":"USD"'), out);
        System.assert(out.contains('"limit_x":100'), out);
        System.assert(out.contains('"use_x":"x"'), out);
    }
}
