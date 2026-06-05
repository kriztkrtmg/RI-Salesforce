/**
 * @description Tests for RI_AutomationCatchupBackfill — the one-time migration helper
 *              that populates Communication_Automation__c.Catchup_Baseline_Time__c and
 *              RI_Log__c.Anchor_Date_Value__c for the lifecycle-automation catch-up
 *              window rollout.
 */
@IsTest
public class RI_AutomationCatchupBackfill_TEST {
    @testSetup
    static void setup() {
        // Active automation that HAS already fired (Last_Execution_Time__c set).
        Communication_Automation__c active = RI_TestUtility.createCommunicationAutomation(
            'Backfill Active',
            'VRNA__Policy__c'
        );
        active.Is_Active__c = true;
        active.Schedule_Frequency__c = 'Daily';
        active.Biz_Days_From_Anchor__c = 0;
        // The Lifecycle_Stage_Mapping__c needed for the RI_Log__c backfill assertion below.
        active.Lifecycle_Stage__c = 'Retention';
        active.Period__c = 'Expiring';
        active.Sub_Menu__c = 'Personal';
        insert active;
        // Stamp Last_Execution_Time__c AFTER insert so RI_CommAutomationSaveHelper-style
        // pathway is not triggered (direct DML on the SObject only).
        active.Last_Execution_Time__c = DateTime.now().addDays(-1);
        active.Catchup_Baseline_Time__c = null;
        update active;

        // Inactive automation — backfill must leave Catchup_Baseline_Time__c null.
        Communication_Automation__c paused = RI_TestUtility.createCommunicationAutomation(
            'Backfill Paused',
            'VRNA__Policy__c'
        );
        paused.Schedule_Frequency__c = 'Daily';
        paused.Biz_Days_From_Anchor__c = 0;
        insert paused;
        paused.Is_Active__c = false;
        paused.Last_Execution_Time__c = DateTime.now().addDays(-30);
        paused.Catchup_Baseline_Time__c = null;
        update paused;

        // Active automation that has NEVER fired.
        Communication_Automation__c fresh = RI_TestUtility.createCommunicationAutomation(
            'Backfill Fresh',
            'VRNA__Policy__c'
        );
        fresh.Schedule_Frequency__c = 'Daily';
        fresh.Biz_Days_From_Anchor__c = 0;
        insert fresh;
        fresh.Is_Active__c = true;
        fresh.Last_Execution_Time__c = null;
        fresh.Catchup_Baseline_Time__c = null;
        update fresh;
    }

    @IsTest
    static void run_backfillsActiveAutomationBaselineFromLastExecution() {
        Communication_Automation__c active = [
            SELECT Id, Last_Execution_Time__c
            FROM Communication_Automation__c
            WHERE Name = 'Backfill Active'
            LIMIT 1
        ];

        Test.startTest();
        RI_AutomationCatchupBackfill.run();
        Test.stopTest();

        Communication_Automation__c reloaded = [
            SELECT Catchup_Baseline_Time__c
            FROM Communication_Automation__c
            WHERE Id = :active.Id
        ];
        System.assertEquals(
            active.Last_Execution_Time__c,
            reloaded.Catchup_Baseline_Time__c,
            'Active automation baseline must equal Last_Execution_Time__c'
        );
    }

    @IsTest
    static void run_leavesInactiveAutomationBaselineNull() {
        Communication_Automation__c paused = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Backfill Paused'
            LIMIT 1
        ];

        Test.startTest();
        RI_AutomationCatchupBackfill.run();
        Test.stopTest();

        Communication_Automation__c reloaded = [
            SELECT Catchup_Baseline_Time__c
            FROM Communication_Automation__c
            WHERE Id = :paused.Id
        ];
        System.assertEquals(
            null,
            reloaded.Catchup_Baseline_Time__c,
            'Inactive automation baseline must stay null so restart sets it fresh'
        );
    }

    @IsTest
    static void run_setsActiveFreshAutomationBaselineToNow() {
        Communication_Automation__c fresh = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Backfill Fresh'
            LIMIT 1
        ];

        Test.startTest();
        RI_AutomationCatchupBackfill.run();
        Test.stopTest();

        Communication_Automation__c reloaded = [
            SELECT Catchup_Baseline_Time__c
            FROM Communication_Automation__c
            WHERE Id = :fresh.Id
        ];
        System.assertNotEquals(
            null,
            reloaded.Catchup_Baseline_Time__c,
            'Active automation with no prior fire must have baseline set to now()'
        );
        System.assert(
            reloaded.Catchup_Baseline_Time__c.getTime() > DateTime.now().addMinutes(-5).getTime(),
            'Baseline should be ~now() for an active automation never fired'
        );
    }

    @IsTest
    static void run_backfillsRecentRILogAnchorValues() {
        Communication_Automation__c active = [
            SELECT Id, Lifecycle_Stage__c, Period__c, Sub_Menu__c, Target_Object__c
            FROM Communication_Automation__c
            WHERE Name = 'Backfill Active'
            LIMIT 1
        ];

        // Seed a Lifecycle_Stage_Mapping__c matching the active automation so the
        // backfill can resolve the anchor field.
        seedMapping(active);
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        // Build a target Policy with a known anchor value.
        Account acct = new Account(Name = 'AnchorBackfill Account');
        insert acct;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Active', false);
        policy.Cancellation_Notice_Received_Date__c = Date.today();
        insert policy;

        // Insert a Success log row with Anchor_Date_Value__c = null.
        insert new RI_Log__c(
            Communication_Automation__c = active.Id,
            Status__c = 'Success',
            Action__c = 'Email Sent',
            Record_ID__c = (String) policy.Id,
            Anchor_Date_Value__c = null
        );

        Test.startTest();
        RI_AutomationCatchupBackfill.run();
        Test.stopTest();

        RI_Log__c log = [
            SELECT Anchor_Date_Value__c
            FROM RI_Log__c
            WHERE Record_ID__c = :policy.Id
            LIMIT 1
        ];
        System.assertEquals(
            Date.today(),
            log.Anchor_Date_Value__c,
            'Backfill must populate anchor value from target record'
        );
    }

    // ------------ helpers ------------

    private static void seedMapping(Communication_Automation__c a) {
        insert new Lifecycle_Stage_Mapping__c(
            Mapping_Key__c = a.Lifecycle_Stage__c +
                '|' +
                a.Period__c +
                '|' +
                (a.Sub_Menu__c == null ? '' : a.Sub_Menu__c) +
                '|' +
                a.Target_Object__c,
            Lifecycle_Stage__c = a.Lifecycle_Stage__c,
            Period__c = a.Period__c,
            Sub_Menu__c = a.Sub_Menu__c,
            Target_Object__c = a.Target_Object__c,
            Anchor_Date_Field__c = 'Cancellation_Notice_Received_Date__c',
            Anchor_Date_Label__c = 'Cancellation Notice Received Date',
            Direction__c = 'BEFORE',
            Is_Active__c = true
        );
    }
}
