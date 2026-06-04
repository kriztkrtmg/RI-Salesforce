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

    // ────────────────────────────────────────────────────────────────────
    //  Anchor-keyed dedup branch (filterByAnchorValue)
    // ────────────────────────────────────────────────────────────────────

    /**
     * Anchor branch dedups on (Communication_Automation__c, Record_ID__c, Anchor_Date_Value__c).
     * To prove ANCHOR (not period) is the discriminant we seed both A and B with logs today, but
     * with anchor values that only match A's current scope-time anchor. Period branch would drop
     * BOTH; anchor branch must drop only A.
     */
    @IsTest
    static void anchorBranch_dedupsByAnchorValue() {
        enableCatchupFlag();
        Communication_Automation__c auto = buildBizDaysAutomationWithMapping();

        Id idA = makeFakeId(VRNA__Policy__c.SObjectType, 1);
        Id idB = makeFakeId(VRNA__Policy__c.SObjectType, 2);
        Date today = Date.today();
        Date yesterday = today.addDays(-1);
        Date longAgo = today.addDays(-30);

        SObject a = makeFakePolicy(idA, today);
        SObject b = makeFakePolicy(idB, yesterday);

        // Both have logs TODAY (so a naive period filter would drop both).
        // A's log anchor matches A's current anchor (today) → A is dedup-matched.
        // B's log anchor is from a DIFFERENT prior anchor cycle (30 days ago) → B should NOT be dedup-matched.
        insertAnchorLog(auto.Id, idA, 'Email Sent', 'Success', today);
        insertAnchorLog(auto.Id, idB, 'Email Sent', 'Success', longAgo);

        Test.startTest();
        List<sObject> kept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(auto, new List<sObject>{ a, b });
        Test.stopTest();

        System.assertEquals(
            1,
            kept.size(),
            'Anchor branch must drop only A (matching anchor); B kept despite period-day log.'
        );
        System.assertEquals(idB, kept[0].get('Id'), 'Kept record must be B (different anchor value).');
    }

    /**
     * Feature flag OFF → falls back to filterByPeriod (legacy behavior).
     * Same setup as anchor test but with the flag OFF — the period-based filter
     * still drops record A because it has a Success row TODAY (regardless of anchor).
     */
    @IsTest
    static void flagOff_fallsBackToPeriodBranch() {
        // Flag intentionally NOT enabled.
        Communication_Automation__c auto = buildBizDaysAutomationWithMapping();

        // For the period branch we need real records (it uses Id equality only, no anchor).
        // Use real Policy records so we can insert RI_Log__c with a real Record_ID__c.
        Account acct = new Account(Name = 'AnchorFlagOff Account');
        insert acct;
        VRNA__Policy__c polA = RI_TestUtility.createPolicy(acct.Id, 'Active', false);
        VRNA__Policy__c polB = RI_TestUtility.createPolicy(acct.Id, 'Active', false);
        insert new List<VRNA__Policy__c>{ polA, polB };

        insertLog(auto.Id, polA.Id, 'Email Sent', 'Success');

        Test.startTest();
        List<sObject> kept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(
            auto,
            new List<sObject>{ polA, polB }
        );
        Test.stopTest();

        System.assertEquals(1, kept.size(), 'Period branch should drop polA (already sent today).');
        System.assertEquals(polB.Id, kept[0].get('Id'));
    }

    /**
     * Anchor branch: records with NULL anchor value must stay in scope (defensive).
     * The dedup key requires a non-null anchor; missing anchor → kept.
     */
    @IsTest
    static void anchorBranch_nullAnchorRecordStaysInScope() {
        enableCatchupFlag();
        Communication_Automation__c auto = buildBizDaysAutomationWithMapping();

        Id idC = makeFakeId(VRNA__Policy__c.SObjectType, 3);
        // Build a fake Policy where the anchor field is explicitly null.
        SObject c = makeFakePolicy(idC, null);

        Test.startTest();
        List<sObject> kept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(auto, new List<sObject>{ c });
        Test.stopTest();

        System.assertEquals(1, kept.size(), 'Null-anchor record must stay in scope (no dedup key derivable).');
        System.assertEquals(idC, kept[0].get('Id'));
    }

    /**
     * Anchor branch: when no Lifecycle_Stage_Mapping__c resolves, gracefully fall
     * back to the period branch instead of throwing or returning everything.
     */
    @IsTest
    static void anchorBranch_mappingResolutionFailureFallsBackToPeriod() {
        enableCatchupFlag();
        // Build a biz-days automation whose Sub_Menu__c won't match any mapping row.
        Communication_Automation__c auto = RI_TestUtility.createCommunicationAutomation(
            'NoMappingAuto',
            'VRNA__Policy__c'
        );
        auto.Lifecycle_Stage__c = 'Retention';
        auto.Period__c = 'Expiring';
        // Real picklist value, but no Lifecycle_Stage_Mapping__c row seeded for this combo
        // → findMappingForAutomation returns null → graceful fallback to period branch.
        auto.Sub_Menu__c = 'Commercial';
        auto.Schedule_Frequency__c = 'Daily';
        auto.Biz_Days_From_Anchor__c = 30;
        insert auto;
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        // Insert no mapping for this combo → resolution should fail.
        Account acct = new Account(Name = 'NoMappingAccount');
        insert acct;
        VRNA__Policy__c polA = RI_TestUtility.createPolicy(acct.Id, 'Active', false);
        VRNA__Policy__c polB = RI_TestUtility.createPolicy(acct.Id, 'Active', false);
        insert new List<VRNA__Policy__c>{ polA, polB };

        // Period branch source-of-truth log: drops polA.
        insertLog(auto.Id, polA.Id, 'Email Sent', 'Success');

        // Re-query so we have a fresh automation with all needed fields populated.
        Communication_Automation__c fresh = [
            SELECT
                Id,
                Lifecycle_Stage__c,
                Period__c,
                Sub_Menu__c,
                Target_Object__c,
                Schedule_Frequency__c,
                Biz_Days_From_Anchor__c
            FROM Communication_Automation__c
            WHERE Id = :auto.Id
        ];

        Test.startTest();
        List<sObject> kept = RI_CommAutomationProcessedFilter.filterAlreadyProcessed(
            fresh,
            new List<sObject>{ polA, polB }
        );
        Test.stopTest();

        System.assertEquals(1, kept.size(), 'Mapping miss → fall back to period; polA dropped.');
        System.assertEquals(polB.Id, kept[0].get('Id'));
    }

    // ------------ helpers ------------

    private static void enableCatchupFlag() {
        Automation_Catchup_Settings__c s = Automation_Catchup_Settings__c.getOrgDefaults();
        if (s == null || s.Id == null) {
            s = new Automation_Catchup_Settings__c(SetupOwnerId = UserInfo.getOrganizationId());
        }
        s.Enable_Anchor_Catchup__c = true;
        upsert s;
    }

    /**
     * Builds a Daily biz-days automation + seeds a Lifecycle_Stage_Mapping__c with
     * a known anchor field. The anchor field name MUST match what makeFakePolicy
     * populates (Cancellation_Notice_Received_Date__c — a real Policy date field).
     */
    private static Communication_Automation__c buildBizDaysAutomationWithMapping() {
        // Seed mapping first so the cache (when cleared) picks it up.
        seedMapping(
            'Retention',
            'Expiring',
            'Personal',
            'VRNA__Policy__c',
            'Cancellation_Notice_Received_Date__c',
            'BEFORE'
        );
        Communication_Automation__c auto = RI_TestUtility.createCommunicationAutomation(
            'BizDaysAuto',
            'VRNA__Policy__c'
        );
        auto.Lifecycle_Stage__c = 'Retention';
        auto.Period__c = 'Expiring';
        auto.Sub_Menu__c = 'Personal';
        auto.Schedule_Frequency__c = 'Daily';
        auto.Biz_Days_From_Anchor__c = 30;
        insert auto;
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        // Re-query so the in-memory automation has all relevant fields populated for filterAlreadyProcessed.
        return [
            SELECT
                Id,
                Lifecycle_Stage__c,
                Period__c,
                Sub_Menu__c,
                Target_Object__c,
                Schedule_Frequency__c,
                Biz_Days_From_Anchor__c
            FROM Communication_Automation__c
            WHERE Id = :auto.Id
        ];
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

    private static void insertAnchorLog(Id automationId, Id recordId, String action, String status, Date anchorValue) {
        insert new RI_Log__c(
            Communication_Automation__c = automationId,
            Record_ID__c = String.valueOf(recordId),
            Action__c = action,
            Status__c = status,
            Anchor_Date_Value__c = anchorValue
        );
    }

    private static Id makeFakeId(Schema.SObjectType sot, Integer index) {
        // 15-char Salesforce Id = 3-char key prefix + 12-char body.
        String prefix = sot.getDescribe().getKeyPrefix();
        String suffix = String.valueOf(index).leftPad(12, '0');
        return (Id) (prefix + suffix);
    }

    /**
     * Builds an in-memory VRNA__Policy__c with the given Id and
     * Cancellation_Notice_Received_Date__c via JSON deserialization (works around
     * Apex's restriction on setting Id directly on freshly-instantiated SObjects).
     */
    private static SObject makeFakePolicy(Id recordId, Date anchorValue) {
        Map<String, Object> data = new Map<String, Object>{ 'Id' => String.valueOf(recordId) };
        if (anchorValue != null) {
            data.put('Cancellation_Notice_Received_Date__c', String.valueOf(anchorValue));
        }
        return (SObject) JSON.deserialize(JSON.serialize(data), VRNA__Policy__c.class);
    }
}
