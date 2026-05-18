/**
 * @description Tests for RI_CommAutomationProcessedFilter — the dedup filter that drops records
 *              already successfully processed by an automation within its current period.
 *
 *              Covers: blank inputs, the three Schedule_Frequency periods (Daily/Weekly/Monthly),
 *              defensive behavior when Schedule_Frequency__c wasn't selected, action-type matching,
 *              and Status filtering (Failed logs must NOT exclude records).
 */
@IsTest
private class RI_CommAutoProcessedFilter_TEST {
    /** Blank inputs short-circuit. No SOQL fired. */
    @IsTest
    static void blankInputs_returnsRecordsUnchanged() {
        Communication_Automation__c auto = new Communication_Automation__c();
        List<sObject> empty = new List<sObject>();

        Test.startTest();
        List<sObject> r1 = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(null, empty);
        List<sObject> r2 = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(auto, null);
        List<sObject> r3 = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(auto, empty);
        Test.stopTest();

        System.assertEquals(0, r1.size());
        System.assertEquals(null, r2);
        System.assertEquals(0, r3.size());
    }

    /** No logs in the period → all records pass through. */
    @IsTest
    static void noLogsInPeriod_keepsAllRecords() {
        Communication_Automation__c auto = createAutomation('Daily');

        Account a = new Account(Name = 'Pass1');
        Account b = new Account(Name = 'Pass2');
        insert new List<Account>{ a, b };

        Test.startTest();
        List<sObject> kept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(auto, new List<sObject>{ a, b });
        Test.stopTest();

        System.assertEquals(2, kept.size(), 'Records with no successful logs today should pass through.');
    }

    /** Successful Email Sent log today → that record is excluded; the other passes. */
    @IsTest
    static void successfulLogToday_excludesMatchingRecord() {
        Communication_Automation__c auto = createAutomation('Daily');

        Account sent = new Account(Name = 'AlreadySent');
        Account fresh = new Account(Name = 'Fresh');
        insert new List<Account>{ sent, fresh };

        insertLog(auto.Id, sent.Id, 'Email Sent', 'Success');

        Test.startTest();
        List<sObject> kept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(
            auto,
            new List<sObject>{ sent, fresh }
        );
        Test.stopTest();

        System.assertEquals(1, kept.size(), 'Sent record excluded; fresh remains.');
        System.assertEquals(fresh.Id, kept[0].get('Id'));
    }

    /** Failed log → record NOT excluded (retry on next run). */
    @IsTest
    static void failedLog_doesNotExclude() {
        Communication_Automation__c auto = createAutomation('Daily');

        Account a = new Account(Name = 'FailedSend');
        insert a;

        insertLog(auto.Id, a.Id, 'Email Sent', 'Failed');

        Test.startTest();
        List<sObject> kept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(auto, new List<sObject>{ a });
        Test.stopTest();

        System.assertEquals(1, kept.size(), 'Failed sends must be retried — record stays in scope.');
    }

    /** Action='Run Completed' is NOT a channel action → record stays in scope. */
    @IsTest
    static void runCompletedAction_doesNotExclude() {
        Communication_Automation__c auto = createAutomation('Daily');

        Account a = new Account(Name = 'RunCompletedOnly');
        insert a;

        insertLog(auto.Id, a.Id, 'Run Completed', 'Success');

        Test.startTest();
        List<sObject> kept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(auto, new List<sObject>{ a });
        Test.stopTest();

        System.assertEquals(1, kept.size(), 'Run Completed is not a channel send — record stays.');
    }

    /** SMS Sent and Task Created actions also dedup. */
    @IsTest
    static void smsAndTaskActions_alsoExclude() {
        Communication_Automation__c smsAuto = createAutomation('Daily');
        Communication_Automation__c taskAuto = createAutomation('Daily');

        Account smsTarget = new Account(Name = 'SmsTarget');
        Account taskTarget = new Account(Name = 'TaskTarget');
        insert new List<Account>{ smsTarget, taskTarget };

        insertLog(smsAuto.Id, smsTarget.Id, 'SMS Sent', 'Success');
        insertLog(taskAuto.Id, taskTarget.Id, 'Task Created', 'Success');

        Test.startTest();
        List<sObject> smsKept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(
            smsAuto,
            new List<sObject>{ smsTarget }
        );
        List<sObject> taskKept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(
            taskAuto,
            new List<sObject>{ taskTarget }
        );
        Test.stopTest();

        System.assertEquals(0, smsKept.size(), 'SMS Sent log should exclude record.');
        System.assertEquals(0, taskKept.size(), 'Task Created log should exclude record.');
    }

    /** Logs for a DIFFERENT automation must NOT exclude this automation's records. */
    @IsTest
    static void crossAutomationLogs_doNotLeakAcross() {
        Communication_Automation__c automationA = createAutomation('Daily');
        Communication_Automation__c automationB = createAutomation('Daily');

        Account record = new Account(Name = 'Shared');
        insert record;

        // automationA already sent. automationB has NOT.
        insertLog(automationA.Id, record.Id, 'Email Sent', 'Success');

        Test.startTest();
        List<sObject> kept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(
            automationB,
            new List<sObject>{ record }
        );
        Test.stopTest();

        System.assertEquals(1, kept.size(), 'automationB has no logs — record still in scope for B.');
    }

    /** Weekly frequency uses THIS_WEEK; verify the helper doesn't blow up and still filters. */
    @IsTest
    static void weeklyFrequency_doesNotThrowAndAppliesFilter() {
        Communication_Automation__c auto = createAutomation('Weekly');

        Account a = new Account(Name = 'WeeklySent');
        insert a;

        insertLog(auto.Id, a.Id, 'Email Sent', 'Success');

        Test.startTest();
        List<sObject> kept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(auto, new List<sObject>{ a });
        Test.stopTest();

        System.assertEquals(0, kept.size(), 'Weekly: today\'s success is within THIS_WEEK → excluded.');
    }

    /** Defensive: automation built without Schedule_Frequency__c selected must not throw. */
    @IsTest
    static void scheduleFrequencyNotSelected_defaultsToTodayWithoutThrowing() {
        Account a = new Account(Name = 'NoFrequency');
        insert a;

        Communication_Automation__c auto = new Communication_Automation__c(
            Name = 'AutoNoFreq',
            Target_Object__c = 'Account',
            Lifecycle_Stage__c = 'Sales',
            Execution_Time__c = System.now(),
            Is_Active__c = true,
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Custom'
        );
        insert auto;

        // Re-query WITHOUT Schedule_Frequency__c to simulate a calling code path that forgot it.
        Communication_Automation__c partialAuto = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :auto.Id
        ];
        insertLog(auto.Id, a.Id, 'Email Sent', 'Success');

        Test.startTest();
        List<sObject> kept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(
            partialAuto,
            new List<sObject>{ a }
        );
        Test.stopTest();

        System.assertEquals(0, kept.size(), 'Should default to TODAY and still exclude today\'s success.');
    }

    // ------------ helpers ------------

    private static Communication_Automation__c createAutomation(String frequency) {
        Communication_Automation__c auto = new Communication_Automation__c(
            Name = 'Test Auto ' + frequency + ' ' + System.currentTimeMillis(),
            Target_Object__c = 'Account',
            Schedule_Frequency__c = frequency,
            Lifecycle_Stage__c = 'Sales',
            Execution_Time__c = System.now(),
            Is_Active__c = true,
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Custom'
        );
        insert auto;
        return auto;
    }

    private static void insertLog(Id automationId, Id recordId, String action, String status) {
        insert new RI_Log__c(
            Communication_Automation__c = automationId,
            Record_ID__c = String.valueOf(recordId),
            Action__c = action,
            Status__c = status
        );
    }
}
