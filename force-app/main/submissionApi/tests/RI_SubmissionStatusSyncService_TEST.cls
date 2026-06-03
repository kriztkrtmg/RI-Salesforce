/**
 * @description Tests for RI_SubmissionStatusSyncService — the trigger
 *              orchestrator that maps RI_Submission_Policy_Status__c.Status__c
 *              transitions to outbound callback events.
 *
 *              CMT rows can't be inserted in tests, so each test seeds the
 *              RI_SubmissionStatusMapSelector @TestVisible cache directly.
 */
@IsTest
private class RI_SubmissionStatusSyncService_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static void seedMappings() {
        RI_SubmissionStatusMapSelector.clearCache();
        Map<String, RI_Submission_Status_Map__mdt> seed = new Map<String, RI_Submission_Status_Map__mdt>();
        seed.put(
            'Unclaimed',
            new RI_Submission_Status_Map__mdt(
                RI_Submission_Status__c = 'Unclaimed',
                Event_Type__c = null,
                Active__c = true
            )
        );
        seed.put(
            'Claimed',
            new RI_Submission_Status_Map__mdt(
                RI_Submission_Status__c = 'Claimed',
                Event_Type__c = RI_CallbackEvents.SUBMISSION_CLAIMED,
                Active__c = true
            )
        );
        seed.put(
            'Quotes Sent',
            new RI_Submission_Status_Map__mdt(
                RI_Submission_Status__c = 'Quotes Sent',
                Event_Type__c = RI_CallbackEvents.SUBMISSION_QUOTE_SENT,
                Active__c = true
            )
        );
        seed.put(
            'Lost',
            new RI_Submission_Status_Map__mdt(
                RI_Submission_Status__c = 'Lost',
                Event_Type__c = RI_CallbackEvents.SUBMISSION_LOST,
                Active__c = true
            )
        );
        RI_SubmissionStatusMapSelector.cache = seed;
    }

    private static Submission__c buildSubmissionWithCallback(String callbackUrl) {
        Account a = new Account(
            Name = 'Status Sync Acct',
            VRNA__First_Name__c = 'Sync',
            VRNA__Last_Name__c = 'Test',
            VRNA__Email__c = 'sync@example.com',
            Phone = '5555550111'
        );
        insert a;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-sync-' + Crypto.getRandomLong(),
            Status__c = 'completed',
            Source__c = 'agency_height',
            Channel__c = 'API',
            Agent_Code__c = 'AGT-SYNC',
            Account__c = a.Id,
            Policy_Outcomes_JSON__c = '[]',
            External_Submission_Id__c = 'AH-XSUB-001'
        );
        insert env;
        if (String.isNotBlank(callbackUrl)) {
            // Pre-register a callback so the URL backtrace finds it.
            RI_CallbackService.schedule(RI_CallbackEvents.SUBMISSION_CREATED, env.Id, callbackUrl);
        }
        return env;
    }

    private static VRNA__Policy__c buildPolicy(Id accountId) {
        VRNA__Policy__c p = new VRNA__Policy__c(
            VRNA__Account__c = accountId,
            VRNA__Stop_Validation__c = true,
            VRNA__Primary_Producer__c = UserInfo.getUserId(),
            VRNA__Policy_Number__c = 'POL-' + Crypto.getRandomLong(),
            VRNA__Status__c = 'Pre-Qualification'
        );
        insert p;
        return p;
    }

    private static RI_Submission_Policy_Status__c buildLink(
        Submission__c env,
        VRNA__Policy__c policy,
        String xPolicyId
    ) {
        RI_Submission_Policy_Status__c link = new RI_Submission_Policy_Status__c(
            Submission__c = env.Id,
            Policy__c = policy.Id,
            External_Submission_Id__c = env.External_Submission_Id__c,
            External_Policy_Id__c = xPolicyId,
            Status__c = 'Unclaimed'
        );
        insert link;
        return link;
    }

    @IsTest
    static void transitionToClaimedMutatesExistingCallback() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            seedMappings();
            Submission__c env = buildSubmissionWithCallback('https://example.com/cap-status');
            VRNA__Policy__c p = buildPolicy(env.Account__c);
            RI_Submission_Policy_Status__c link = buildLink(env, p, 'AH-POL-001');

            // Exactly one callback row exists pre-transition (the SUBMISSION.CREATED registration).
            Integer before = [SELECT COUNT() FROM RI_Callback__c];
            System.assertEquals(1, before, 'POST registration created exactly one callback row');

            Test.startTest();
            link.Status__c = 'Claimed';
            update link;
            Test.stopTest();

            // Still exactly one row — the transition MUTATED it, didn't insert another.
            Integer after = [SELECT COUNT() FROM RI_Callback__c];
            System.assertEquals(before, after, 'no new RI_Callback__c row should be created on transition');

            // That single row's Event_Type__c is now CLAIMED.
            List<RI_Callback__c> rows = [
                SELECT Event_Type__c, URL__c, Attempt_Number__c
                FROM RI_Callback__c
            ];
            System.assertEquals(1, rows.size());
            System.assertEquals(RI_CallbackEvents.SUBMISSION_CLAIMED, rows[0].Event_Type__c);
            System.assertEquals(
                'https://example.com/cap-status',
                rows[0].URL__c,
                'URL is preserved across event mutations'
            );
            System.assertEquals(1, rows[0].Attempt_Number__c, 'attempt counter is reset on each new event');
        }
    }

    @IsTest
    static void unchangedStatusDoesNotMutateCallback() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            seedMappings();
            Submission__c env = buildSubmissionWithCallback('https://example.com/cap-status');
            VRNA__Policy__c p = buildPolicy(env.Account__c);
            RI_Submission_Policy_Status__c link = buildLink(env, p, 'AH-POL-002');

            // Snapshot the registration row's Event_Type__c — it should NOT change.
            RI_Callback__c initial = [SELECT Id, Event_Type__c FROM RI_Callback__c LIMIT 1];

            Test.startTest();
            // touch a different field — Status__c untouched
            link.External_Policy_Id__c = 'AH-POL-002-updated';
            update link;
            Test.stopTest();

            RI_Callback__c after = [SELECT Event_Type__c FROM RI_Callback__c WHERE Id = :initial.Id];
            System.assertEquals(
                initial.Event_Type__c,
                after.Event_Type__c,
                'callback Event_Type__c should not change when Status__c is unchanged'
            );
        }
    }

    @IsTest
    static void noCallbackRegisteredSkipsDispatch() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            seedMappings();
            // Submission with NO callback registered
            Submission__c env = buildSubmissionWithCallback(null);
            VRNA__Policy__c p = buildPolicy(env.Account__c);
            RI_Submission_Policy_Status__c link = buildLink(env, p, 'AH-POL-003');

            Integer before = [SELECT COUNT() FROM RI_Callback__c];
            System.assertEquals(0, before, 'no callback registered when callbackUrl is absent');

            Test.startTest();
            link.Status__c = 'Claimed';
            update link;
            Test.stopTest();

            Integer after = [SELECT COUNT() FROM RI_Callback__c];
            System.assertEquals(before, after, 'no callback row should be created when none was registered');
        }
    }

    @IsTest
    static void unmappedStatusSkipsDispatch() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            // Empty mapping table.
            RI_SubmissionStatusMapSelector.clearCache();
            RI_SubmissionStatusMapSelector.cache = new Map<String, RI_Submission_Status_Map__mdt>();

            Submission__c env = buildSubmissionWithCallback('https://example.com/cap-status');
            VRNA__Policy__c p = buildPolicy(env.Account__c);
            RI_Submission_Policy_Status__c link = buildLink(env, p, 'AH-POL-004');

            Integer before = [SELECT COUNT() FROM RI_Callback__c];

            Test.startTest();
            link.Status__c = 'Claimed';
            update link;
            Test.stopTest();

            Integer after = [SELECT COUNT() FROM RI_Callback__c];
            System.assertEquals(before, after, 'no callback row when mapping is missing');
        }
    }

    @IsTest
    static void skipOutboundCallbackFlagSuppressesDispatch() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            seedMappings();
            Submission__c env = buildSubmissionWithCallback('https://example.com/cap-status');
            VRNA__Policy__c p = buildPolicy(env.Account__c);
            RI_Submission_Policy_Status__c link = buildLink(env, p, 'AH-POL-005');

            Integer before = [SELECT COUNT() FROM RI_Callback__c];

            Test.startTest();
            RI_SubmissionStatusSyncService.skipOutboundCallback = true;
            try {
                link.Status__c = 'Lost';
                update link;
            } finally {
                RI_SubmissionStatusSyncService.skipOutboundCallback = false;
            }
            Test.stopTest();

            Integer after = [SELECT COUNT() FROM RI_Callback__c];
            System.assertEquals(before, after, 'skipOutboundCallback should suppress outbound dispatch');
        }
    }

    @IsTest
    static void recordTransitionByPolicyIdUpdatesLink() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            seedMappings();
            Submission__c env = buildSubmissionWithCallback('https://example.com/cap-status');
            VRNA__Policy__c p = buildPolicy(env.Account__c);
            buildLink(env, p, 'AH-POL-006');

            Test.startTest();
            RI_SubmissionStatusSyncService.recordTransition(p.Id, 'Quotes Sent');
            Test.stopTest();

            RI_Submission_Policy_Status__c reloaded = [
                SELECT Status__c
                FROM RI_Submission_Policy_Status__c
                WHERE Policy__c = :p.Id
                LIMIT 1
            ];
            System.assertEquals('Quotes Sent', reloaded.Status__c);
        }
    }

    @IsTest
    static void recordTransitionThrowsWhenNoLink() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            seedMappings();
            Account a = new Account(
                Name = 'NoLink',
                VRNA__First_Name__c = 'No',
                VRNA__Last_Name__c = 'Link',
                VRNA__Email__c = 'nolink@example.com',
                Phone = '5555550112'
            );
            insert a;
            VRNA__Policy__c orphan = buildPolicy(a.Id);

            Boolean threw = false;
            try {
                RI_SubmissionStatusSyncService.recordTransition(orphan.Id, 'Claimed');
            } catch (AuraHandledException e) {
                threw = true;
            }
            System.assert(threw, 'recordTransition should throw AuraHandledException when no link exists');
        }
    }
}
