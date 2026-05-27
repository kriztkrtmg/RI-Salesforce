@IsTest
private class RI_CapCallbackService_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    /**
     * Creates a Submission__c parent that subsequent callback rows can hang off.
     * Uses a unique Natural_Key_Hash__c so multiple tests can run in parallel.
     */
    private static Submission__c freshSubmission(String hashSuffix) {
        Account a = new Account(Name = 'CB Test ' + hashSuffix, Legacy_AccountId__c = 'acc-cb-' + hashSuffix);
        insert a;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-cb-' + hashSuffix,
            Status__c = 'processing',
            Account__c = a.Id
        );
        insert env;
        return env;
    }

    // -------- schedulePending --------------------------------------------------

    @IsTest
    static void schedulePendingReturnsNullWhenSubmissionIdBlank() {
        Test.startTest();
        Id result = RI_CapCallbackService.schedulePending(null, 'https://x.example.com');
        Test.stopTest();
        System.assertEquals(null, result);
    }

    @IsTest
    static void schedulePendingReturnsNullWhenCallbackUrlBlank() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = freshSubmission('no-url');
            Test.startTest();
            Id result = RI_CapCallbackService.schedulePending(env.Id, null);
            Test.stopTest();
            System.assertEquals(null, result);
        }
    }

    @IsTest
    static void schedulePendingInsertsRowWithDefaults() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = freshSubmission('schedule');

            Test.startTest();
            Id cbId = RI_CapCallbackService.schedulePending(env.Id, 'https://x.example.com/hook');
            Test.stopTest();

            Submission_Callback__c row = [
                SELECT Status__c, Attempt_Number__c, URL__c
                FROM Submission_Callback__c
                WHERE Id = :cbId
            ];
            System.assertEquals('pending', row.Status__c);
            System.assertEquals(1, row.Attempt_Number__c);
            System.assertEquals('https://x.example.com/hook', row.URL__c);
        }
    }

    // -------- load --------------------------------------------------

    @IsTest
    static void loadReturnsNullWhenSubmissionIdBlank() {
        Test.startTest();
        List<Map<String, Object>> result = RI_CapCallbackService.load(null);
        Test.stopTest();
        System.assertEquals(null, result);
    }

    @IsTest
    static void loadReturnsNullWhenNoCallbacks() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = freshSubmission('none');
            Test.startTest();
            List<Map<String, Object>> result = RI_CapCallbackService.load(env.Id);
            Test.stopTest();
            System.assertEquals(null, result);
        }
    }

    @IsTest
    static void loadReturnsSummariesSortedByAttemptDesc() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = freshSubmission('multi');

            insert new List<Submission_Callback__c>{
                new Submission_Callback__c(
                    Submission__c = env.Id,
                    URL__c = 'https://x.example.com/1',
                    Status__c = 'delivered',
                    Attempt_Number__c = 1,
                    HTTP_Status_Code__c = 200
                ),
                new Submission_Callback__c(
                    Submission__c = env.Id,
                    URL__c = 'https://x.example.com/2',
                    Status__c = 'failed',
                    Attempt_Number__c = 2,
                    HTTP_Status_Code__c = 500,
                    Error_Message__c = 'timeout'
                ),
                new Submission_Callback__c(
                    Submission__c = env.Id,
                    URL__c = 'https://x.example.com/3',
                    Status__c = 'pending',
                    Attempt_Number__c = 3
                )
            };

            Test.startTest();
            List<Map<String, Object>> rows = RI_CapCallbackService.load(env.Id);
            Test.stopTest();

            System.assertEquals(3, rows.size());
            System.assertEquals(3, rows[0].get('attemptNumber'), 'latest attempt first');
            System.assertEquals(2, rows[1].get('attemptNumber'));
            System.assertEquals(1, rows[2].get('attemptNumber'));
            System.assertEquals('pending', rows[0].get('status'));
            System.assertEquals('failed', rows[1].get('status'));
            System.assertEquals('timeout', rows[1].get('errorMessage'));
            System.assertEquals(500, rows[1].get('httpStatusCode'));
        }
    }

    @IsTest
    static void loadOmitsHeavyPayloadFields() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = freshSubmission('omit');
            insert new Submission_Callback__c(
                Submission__c = env.Id,
                URL__c = 'https://x.example.com/h',
                Status__c = 'delivered',
                Attempt_Number__c = 1,
                Request_Payload__c = '{"large":"payload"}',
                Response_Body__c = '{"large":"response"}'
            );

            Test.startTest();
            List<Map<String, Object>> rows = RI_CapCallbackService.load(env.Id);
            Test.stopTest();

            System.assertEquals(1, rows.size());
            Map<String, Object> r = rows[0];
            System.assert(!r.containsKey('requestPayload'), 'request payload should not be surfaced');
            System.assert(!r.containsKey('responseBody'), 'response body should not be surfaced');
            // Sanity: the rest is present
            System.assert(r.containsKey('callbackId'));
            System.assert(r.containsKey('url'));
            System.assert(r.containsKey('status'));
        }
    }
}
