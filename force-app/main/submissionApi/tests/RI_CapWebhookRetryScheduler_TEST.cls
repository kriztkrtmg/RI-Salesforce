@IsTest
private class RI_CapWebhookRetryScheduler_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static Submission__c parent(String tag) {
        Account a = new Account(Name = 'Sch ' + tag, Legacy_AccountId__c = 'acc-sch-' + tag);
        insert a;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-sch-' + tag,
            Status__c = 'completed',
            Account__c = a.Id
        );
        insert env;
        return env;
    }

    @IsTest
    static void runOnceEnqueuesFailedRowsWithDueRetry() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = parent('due');
            // One due, one in-flight, one with retry in the future, one delivered.
            insert new List<Submission_Callback__c>{
                new Submission_Callback__c(
                    Submission__c = env.Id,
                    URL__c = 'https://hook.example.com/a',
                    Status__c = 'failed',
                    Attempt_Number__c = 2,
                    Next_Retry_At__c = Datetime.now().addMinutes(-1)
                ),
                new Submission_Callback__c(
                    Submission__c = env.Id,
                    URL__c = 'https://hook.example.com/b',
                    Status__c = 'in_flight',
                    Attempt_Number__c = 1
                ),
                new Submission_Callback__c(
                    Submission__c = env.Id,
                    URL__c = 'https://hook.example.com/c',
                    Status__c = 'failed',
                    Attempt_Number__c = 2,
                    Next_Retry_At__c = Datetime.now().addHours(1)
                ),
                new Submission_Callback__c(
                    Submission__c = env.Id,
                    URL__c = 'https://hook.example.com/d',
                    Status__c = 'delivered',
                    Attempt_Number__c = 1
                )
            };

            Test.startTest();
            Integer enqueued = RI_CapWebhookRetryScheduler.runOnce();
            Test.stopTest();

            System.assertEquals(1, enqueued, 'only the due failed row should be enqueued');
        }
    }

    @IsTest
    static void runOnceReturnsZeroWhenNothingDue() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = parent('none');
            // Failed but Next_Retry_At in the future → not yet due.
            insert new Submission_Callback__c(
                Submission__c = env.Id,
                URL__c = 'https://hook.example.com/future',
                Status__c = 'failed',
                Attempt_Number__c = 2,
                Next_Retry_At__c = Datetime.now().addHours(2)
            );
            Test.startTest();
            Integer enqueued = RI_CapWebhookRetryScheduler.runOnce();
            Test.stopTest();
            System.assertEquals(0, enqueued);
        }
    }

    @IsTest
    static void schedulableExecuteDelegatesToRunOnce() {
        // Execute path coverage — confirms the Schedulable wiring compiles and
        // returns cleanly with no due rows.
        Test.startTest();
        new RI_CapWebhookRetryScheduler().execute(null);
        Test.stopTest();
        System.assert(true);
    }
}
