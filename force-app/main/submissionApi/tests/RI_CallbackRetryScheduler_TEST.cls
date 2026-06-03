@IsTest
private class RI_CallbackRetryScheduler_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static RI_Callback__c insertCallback(String status, Datetime nextRetry, Integer attempt) {
        RI_Callback__c cb = new RI_Callback__c(
            Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
            URL__c = 'https://example.com/webhook',
            Status__c = status,
            Attempt_Number__c = attempt,
            Next_Retry_At__c = nextRetry
        );
        insert cb;
        return cb;
    }

    @IsTest
    static void runOnceEnqueuesDueRows() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Datetime past = Datetime.now().addMinutes(-5);
            insertCallback('failed', past, 2);
            insertCallback('failed', past.addSeconds(-30), 2);

            Test.startTest();
            Integer enqueued = RI_CallbackRetryScheduler.runOnce();
            Test.stopTest();

            // RI_CallbackDispatcher.enqueue is a no-op in test context, but the
            // scheduler's count reflects rows that WOULD have been enqueued.
            System.assertEquals(2, enqueued);
        }
    }

    @IsTest
    static void runOnceIgnoresFutureRows() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            insertCallback('failed', Datetime.now().addMinutes(10), 2);

            Test.startTest();
            Integer enqueued = RI_CallbackRetryScheduler.runOnce();
            Test.stopTest();

            System.assertEquals(0, enqueued, 'rows due in the future are skipped');
        }
    }

    @IsTest
    static void runOnceIgnoresNonFailedRows() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Datetime past = Datetime.now().addMinutes(-5);
            insertCallback('pending', past, 1);
            insertCallback('delivered', past, 3);
            insertCallback('abandoned', past, 5);

            Test.startTest();
            Integer enqueued = RI_CallbackRetryScheduler.runOnce();
            Test.stopTest();

            System.assertEquals(0, enqueued, 'only failed rows are picked up');
        }
    }

    @IsTest
    static void scheduleExecutesRunOnce() {
        // Direct invocation of the Schedulable's execute method — proves
        // there's no NPE in the schedule wiring without needing a cron.
        System.runAs(RI_CapApi_TestData.adminUser()) {
            new RI_CallbackRetryScheduler().execute(null);
            // No exception = pass.
        }
    }
}
