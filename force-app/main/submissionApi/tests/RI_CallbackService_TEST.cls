@IsTest
private class RI_CallbackService_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static Submission__c insertSubmission() {
        Account a = new Account(
            Name = 'Service Test',
            Legacy_AccountId__c = 'acc-svc-test',
            VRNA__First_Name__c = 'Svc',
            VRNA__Last_Name__c = 'Test',
            VRNA__Email__c = 'svc-test@example.com',
            Phone = '5555550101'
        );
        insert a;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-svc',
            Status__c = 'completed',
            Source__c = 'agency_height',
            Channel__c = 'API',
            Agent_Code__c = 'AGT-SVC',
            Account__c = a.Id,
            Policy_Outcomes_JSON__c = '[]'
        );
        insert env;
        return env;
    }

    @IsTest
    static void scheduleInsertsCallbackAndBackLinksParent() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = insertSubmission();
            RI_Callback__c cb = RI_CallbackService.schedule(
                RI_CallbackEvents.SUBMISSION_CREATED,
                env.Id,
                'https://example.com/webhook'
            );
            System.assertNotEquals(null, cb, 'callback row should be inserted');
            System.assertEquals(RI_CallbackEvents.SUBMISSION_CREATED, cb.Event_Type__c);
            System.assertEquals('pending', cb.Status__c);
            System.assert(String.isNotBlank(cb.Name), 'auto-number Name should be populated');

            Submission__c reloaded = [SELECT Callback_Name__c FROM Submission__c WHERE Id = :env.Id];
            System.assertEquals(cb.Name, reloaded.Callback_Name__c, 'parent should be back-linked');
        }
    }

    @IsTest
    static void scheduleReturnsNullForBlankInputs() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = insertSubmission();
            System.assertEquals(null, RI_CallbackService.schedule('', env.Id, 'https://x'));
            System.assertEquals(
                null,
                RI_CallbackService.schedule(RI_CallbackEvents.SUBMISSION_CREATED, null, 'https://x')
            );
            System.assertEquals(null, RI_CallbackService.schedule(RI_CallbackEvents.SUBMISSION_CREATED, env.Id, ''));
        }
    }

    @IsTest
    static void scheduleReturnsNullWhenNoAdapterForParent() {
        // Account has no registered adapter — schedule should bail cleanly.
        Account a = new Account(Name = 'No Adapter');
        insert a;
        System.runAs(RI_CapApi_TestData.adminUser()) {
            System.assertEquals(
                null,
                RI_CallbackService.schedule('ACCOUNT.CREATE', a.Id, 'https://x'),
                'parent type with no registered adapter must return null, not throw'
            );
        }
    }

    @IsTest
    static void enqueueForParentNoOpWhenNoCallbackLinked() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = insertSubmission();
            // Parent has no Callback_Name__c set → no-op.
            Test.startTest();
            RI_CallbackService.enqueueForParent(env.Id);
            Test.stopTest();
            // No assertion needed beyond "doesn't throw"; the dispatcher
            // would be a no-op anyway under Test.isRunningTest().
        }
    }

    @IsTest
    static void enqueueByCallbackNameNoOpForUnknownName() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Test.startTest();
            RI_CallbackService.enqueueByCallbackName('CBK-NOPE');
            Test.stopTest();
        }
    }

    @IsTest
    static void loadForParentReturnsLightweightProjection() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = insertSubmission();
            RI_Callback__c cb = RI_CallbackService.schedule(
                RI_CallbackEvents.SUBMISSION_CREATED,
                env.Id,
                'https://example.com/webhook'
            );

            List<Map<String, Object>> rows = RI_CallbackService.loadForParent(env.Id);
            System.assertNotEquals(null, rows);
            System.assertEquals(1, rows.size());
            Map<String, Object> entry = rows[0];
            System.assertEquals(cb.Id, entry.get('callbackId'));
            System.assertEquals(cb.Name, entry.get('callbackName'));
            System.assertEquals(RI_CallbackEvents.SUBMISSION_CREATED, entry.get('eventType'));
            System.assertEquals('https://example.com/webhook', entry.get('url'));
            System.assertEquals('pending', entry.get('status'));
        }
    }

    @IsTest
    static void loadForParentReturnsNullWhenNoCallbackLinked() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = insertSubmission();
            System.assertEquals(null, RI_CallbackService.loadForParent(env.Id));
        }
    }

    @IsTest
    static void loadByCallbackNameReturnsNullForBlankInput() {
        System.assertEquals(null, RI_CallbackService.loadByCallbackName(null));
        System.assertEquals(null, RI_CallbackService.loadByCallbackName(''));
    }
}
