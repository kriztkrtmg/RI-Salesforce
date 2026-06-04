/**
 * @description Test class for RI_CommAutomationLoggingHelper — Task 11 of the
 *              automation catch-up window plan. Verifies that the write side
 *              of the anchor-keyed dedup ledger populates
 *              RI_Log__c.Anchor_Date_Value__c on successful Email / Task / SMS
 *              send logs when the automation has Biz_Days_From_Anchor__c set,
 *              and leaves it null otherwise (legacy automations + skip-reason
 *              rows from logRunSummaryPerRecord).
 * @author Kishan
 * @date 2026-06-03
 */
@IsTest
private class RI_CommAutomationLoggingHelper_TEST {
    // ---------------------------------------------------------------------
    //  Test setup — one account (anchor host), one policy, one mapping per
    //  combination tested in the @IsTest methods below.  Each test inserts
    //  its own automation so it can dial Biz_Days_From_Anchor__c independently.
    // ---------------------------------------------------------------------
    @TestSetup
    static void setupTestData() {
        Account acc = RI_TestUtility.createAccount('Anchor Log Test Account');
        insert acc;

        VRNA__Policy__c pol = RI_TestUtility.createPolicy(acc.Id, 'Active', false);
        insert pol;

        // Mapping used by Email + SMS tests (Account target object).
        seedMapping('New Business', 'Onboarding', null, 'Account', 'CreatedDate', 'FROM');
        // Mapping used by Task test (Policy target object, anchor reachable
        // via a date field on Policy — VRNA__Effective_Date__c is a Date
        // field; we use CreatedDate here to keep the assertion simple).
        seedMapping('New Business', 'Onboarding', null, 'VRNA__Policy__c', 'CreatedDate', 'FROM');
    }

    // ---------------------------------------------------------------------
    //  Email channel — biz-days configured: anchor written.
    // ---------------------------------------------------------------------
    @IsTest
    static void logEmailResults_writesAnchorDateValue_whenBizDaysConfigured() {
        Account acc = [SELECT Id, CreatedDate FROM Account LIMIT 1];
        Date expectedAnchor = acc.CreatedDate.date();

        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Email Anchor Test',
            'Account'
        );
        automation.Biz_Days_From_Anchor__c = 0;
        insert automation;
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Messaging.SendEmailResult[] results = sendOneTestEmail();
        Map<String, sObject> targetRecords = new Map<String, sObject>{ String.valueOf(acc.Id) => acc };

        Test.startTest();
        RI_CommAutomationLoggingHelper.logEmailResults(results, automation, targetRecords);
        Test.stopTest();

        RI_Log__c log = [
            SELECT Id, Anchor_Date_Value__c, Action__c, Status__c, Record_ID__c
            FROM RI_Log__c
            WHERE Communication_Automation__c = :automation.Id AND Action__c = 'Email Sent'
            LIMIT 1
        ];
        Assert.areEqual(
            expectedAnchor,
            log.Anchor_Date_Value__c,
            'Anchor_Date_Value__c must equal target.CreatedDate.date()'
        );
        Assert.areEqual(String.valueOf(acc.Id), log.Record_ID__c, 'Record_ID__c must be the target record Id');
    }

    // ---------------------------------------------------------------------
    //  Email channel — legacy (no biz-days): anchor stays null.
    // ---------------------------------------------------------------------
    @IsTest
    static void logEmailResults_leavesAnchorNull_whenBizDaysNotConfigured() {
        Account acc = [SELECT Id, CreatedDate FROM Account LIMIT 1];

        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Email Legacy NoAnchor',
            'Account'
        );
        automation.Biz_Days_From_Anchor__c = null;
        insert automation;
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Messaging.SendEmailResult[] results = sendOneTestEmail();
        Map<String, sObject> targetRecords = new Map<String, sObject>{ String.valueOf(acc.Id) => acc };

        Test.startTest();
        RI_CommAutomationLoggingHelper.logEmailResults(results, automation, targetRecords);
        Test.stopTest();

        RI_Log__c log = [
            SELECT Id, Anchor_Date_Value__c
            FROM RI_Log__c
            WHERE Communication_Automation__c = :automation.Id AND Action__c = 'Email Sent'
            LIMIT 1
        ];
        Assert.areEqual(null, log.Anchor_Date_Value__c, 'Legacy automation must NOT write an anchor value');
    }

    // ---------------------------------------------------------------------
    //  Task channel — biz-days configured: anchor written.
    // ---------------------------------------------------------------------
    @IsTest
    static void logTaskResults_writesAnchorDateValue_whenBizDaysConfigured() {
        VRNA__Policy__c pol = [SELECT Id, CreatedDate FROM VRNA__Policy__c LIMIT 1];
        Date expectedAnchor = pol.CreatedDate.date();

        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Task Anchor Test',
            'VRNA__Policy__c'
        );
        automation.Biz_Days_From_Anchor__c = 0;
        insert automation;
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        // Insert a real Task so we have a real SaveResult to feed the helper.
        Task t = new Task(Subject = 'Anchor Task', WhatId = pol.Id, Status = 'Not Started', Priority = 'Normal');
        Database.SaveResult sr = Database.insert(t, false);

        List<Task> tasks = new List<Task>{ t };
        List<Database.SaveResult> saveResults = new List<Database.SaveResult>{ sr };

        Test.startTest();
        RI_CommAutomationLoggingHelper.logTaskResults(tasks, saveResults, automation);
        Test.stopTest();

        RI_Log__c log = [
            SELECT Id, Anchor_Date_Value__c, Action__c, Status__c, Record_ID__c, Policy__c
            FROM RI_Log__c
            WHERE Communication_Automation__c = :automation.Id AND Action__c = 'Task Created'
            LIMIT 1
        ];
        Assert.areEqual(
            expectedAnchor,
            log.Anchor_Date_Value__c,
            'Anchor_Date_Value__c must equal target.CreatedDate.date()'
        );
        Assert.areEqual(pol.Id, log.Policy__c, 'Policy__c lookup must still be populated');
    }

    // ---------------------------------------------------------------------
    //  SMS channel — biz-days configured: anchor written.
    // ---------------------------------------------------------------------
    @IsTest
    static void logSMSResults_writesAnchorDateValue_whenBizDaysConfigured() {
        Account acc = [SELECT Id, CreatedDate FROM Account LIMIT 1];
        Date expectedAnchor = acc.CreatedDate.date();

        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'SMS Anchor Test',
            'Account'
        );
        automation.Biz_Days_From_Anchor__c = 0;
        insert automation;
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        List<RI_CommAutomationSMSHelper.SMSDetailWrapper> wrappers = new List<RI_CommAutomationSMSHelper.SMSDetailWrapper>{
            new RI_CommAutomationSMSHelper.SMSDetailWrapper(null, acc.Id)
        };

        Test.startTest();
        RI_CommAutomationLoggingHelper.logSMSResults(wrappers, automation, 1);
        Test.stopTest();

        RI_Log__c log = [
            SELECT Id, Anchor_Date_Value__c, Action__c, Status__c, Record_ID__c, Account__c
            FROM RI_Log__c
            WHERE Communication_Automation__c = :automation.Id AND Action__c = 'SMS Sent'
            LIMIT 1
        ];
        Assert.areEqual(
            expectedAnchor,
            log.Anchor_Date_Value__c,
            'Anchor_Date_Value__c must equal target.CreatedDate.date()'
        );
        Assert.areEqual(acc.Id, log.Account__c, 'Account__c lookup must still be populated');
    }

    // ---------------------------------------------------------------------
    //  Skip-reason rows (logRunSummaryPerRecord) must NEVER carry an anchor
    //  value, even when the automation has biz-days configured.
    // ---------------------------------------------------------------------
    @IsTest
    static void logRunSummaryPerRecord_leavesAnchorNull_evenWhenBizDaysConfigured() {
        Account acc = [SELECT Id, CreatedDate FROM Account LIMIT 1];

        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Skip Reason Anchor Test',
            'Account'
        );
        automation.Biz_Days_From_Anchor__c = 0;
        insert automation;
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Map<String, sObject> targetRecordsMap = new Map<String, sObject>{ String.valueOf(acc.Id) => acc };
        List<RI_CommAutomationProcessingHelper.RecordSkipInfo> skips = new List<RI_CommAutomationProcessingHelper.RecordSkipInfo>{
            new RI_CommAutomationProcessingHelper.RecordSkipInfo(String.valueOf(acc.Id), 'No recipient')
        };

        Test.startTest();
        RI_CommAutomationLoggingHelper.logRunSummaryPerRecord(automation, skips, targetRecordsMap);
        Test.stopTest();

        RI_Log__c log = [
            SELECT Id, Anchor_Date_Value__c, Action__c
            FROM RI_Log__c
            WHERE Communication_Automation__c = :automation.Id AND Action__c = 'No communication'
            LIMIT 1
        ];
        Assert.areEqual(
            null,
            log.Anchor_Date_Value__c,
            'Skip-reason rows must never carry an anchor value (spec §6.1)'
        );
    }

    // ---------------------------------------------------------------------
    //  Helpers
    // ---------------------------------------------------------------------

    /**
     * @description Builds a single Messaging.SingleEmailMessage and invokes
     *              Messaging.sendEmail to obtain a real SendEmailResult[].
     *              In test context delivery is mocked so the result list is
     *              safe to feed back into logEmailResults.
     */
    private static Messaging.SendEmailResult[] sendOneTestEmail() {
        Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
        msg.setToAddresses(new List<String>{ 'anchor-log-test@example.com' });
        msg.setSubject('Anchor Log Test');
        msg.setPlainTextBody('body');
        return Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ msg }, false);
    }

    private static void seedMapping(
        String stage,
        String period,
        String subMenu,
        String target,
        String anchor,
        String direction
    ) {
        insert new Lifecycle_Stage_Mapping__c(
            Mapping_Key__c = stage + '|' + period + '|' + (subMenu == null ? '' : subMenu) + '|' + target,
            Lifecycle_Stage__c = stage,
            Period__c = period,
            Sub_Menu__c = subMenu,
            Target_Object__c = target,
            Anchor_Date_Field__c = anchor,
            Anchor_Date_Label__c = anchor,
            Direction__c = direction,
            Is_Active__c = true
        );
    }
}
