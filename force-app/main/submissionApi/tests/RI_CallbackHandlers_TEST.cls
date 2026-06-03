@IsTest
private class RI_CallbackHandlers_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    /**
     * Inserts Account + Submission__c + RI_Callback__c and wires the parent's
     * Callback_Name__c to the callback's auto-number Name. Returns the
     * (reloaded) callback so tests can hand it straight to a handler.
     */
    private static RI_Callback__c provisionFixture(String eventType, String submissionStatus) {
        Account a = new Account(
            Name = 'Callback Test',
            Legacy_AccountId__c = 'acc-cb-' + eventType.toLowerCase().replace('.', '-'),
            VRNA__First_Name__c = 'Callback',
            VRNA__Last_Name__c = 'Test',
            VRNA__Email__c = 'cb-test+' + eventType + '@example.com',
            Phone = '5555550100'
        );
        insert a;

        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-' + eventType,
            Status__c = submissionStatus,
            Source__c = 'agency_height',
            Channel__c = 'API',
            Agent_Code__c = 'AGT-CB',
            Submitted_At__c = Datetime.now(),
            Account__c = a.Id,
            Policy_Outcomes_JSON__c = '[{"policyIndex":0,"status":"ok"}]'
        );
        insert env;

        RI_Callback__c cb = new RI_Callback__c(
            Event_Type__c = eventType,
            URL__c = 'https://example.com/webhook',
            Status__c = 'pending',
            Attempt_Number__c = 1
        );
        insert cb;

        // Re-query to populate the auto-numbered Name, then back-link the parent.
        cb = [SELECT Id, Name, Event_Type__c FROM RI_Callback__c WHERE Id = :cb.Id];
        env.Callback_Name__c = cb.Name;
        update env;
        return cb;
    }

    // ==== RI_SubmissionCreateCallbackHandler ====

    @IsTest
    static void createHandlerBuildsLegacyParityPayload() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_Callback__c cb = provisionFixture(RI_CallbackEvents.SUBMISSION_CREATED, 'completed');

            String body = new RI_SubmissionCreateCallbackHandler().buildPayload(cb, 1);
            System.assertNotEquals(null, body, 'payload should serialize');

            Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(body);
            // Legacy-parity wire shape — receivers see the same `event` field
            // the old RI_CapWebhookPayloadBuilder emitted.
            System.assertEquals('submission.completed', parsed.get('event'));
            System.assertEquals('completed', parsed.get('status'));
            System.assertEquals('agency_height', parsed.get('source'));
            System.assertEquals('API', parsed.get('channel'));
            System.assertEquals('AGT-CB', parsed.get('agentCode'));
            System.assertEquals(1, parsed.get('attemptNumber'));
            System.assertNotEquals(null, parsed.get('submissionId'));
            System.assertNotEquals(null, parsed.get('accountId'));
            System.assertNotEquals(null, parsed.get('timestamp'));
            // CREATE intentionally omits `eventType` for legacy parity.
            System.assertEquals(null, parsed.get('eventType'));
            // policyOutcomes is the parsed JSON list, not the raw string.
            System.assert(parsed.get('policyOutcomes') instanceof List<Object>, 'policyOutcomes should be parsed list');
        }
    }

    @IsTest
    static void createHandlerReturnsNullForBlankCallback() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            System.assertEquals(null, new RI_SubmissionCreateCallbackHandler().buildPayload(null, 1));
            // Empty Name → return null (auto-number missing means we can't reverse-lookup).
            System.assertEquals(null, new RI_SubmissionCreateCallbackHandler().buildPayload(new RI_Callback__c(), 1));
        }
    }

    @IsTest
    static void createHandlerReturnsNullWhenParentMissing() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
                URL__c = 'https://example.com/webhook',
                Status__c = 'pending',
                Attempt_Number__c = 1
            );
            insert cb;
            cb = [SELECT Id, Name, Event_Type__c FROM RI_Callback__c WHERE Id = :cb.Id];
            // No Submission has Callback_Name__c = cb.Name → handler returns null
            // so the dispatcher can mark the row abandoned with a clear reason.
            System.assertEquals(null, new RI_SubmissionCreateCallbackHandler().buildPayload(cb, 1));
        }
    }

    // ==== RI_SubmissionUpdateCallbackHandler ====

    @IsTest
    static void updateHandlerEmitsEventTypeField() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_Callback__c cb = provisionFixture(RI_CallbackEvents.SUBMISSION_UPDATED, 'completed');

            String body = new RI_SubmissionUpdateCallbackHandler().buildPayload(cb, 2);
            System.assertNotEquals(null, body);

            Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(body);
            System.assertEquals('submission.updated', parsed.get('event'));
            // UPDATE carries the explicit eventType for receivers that distinguish.
            System.assertEquals(RI_CallbackEvents.SUBMISSION_UPDATED, parsed.get('eventType'));
            System.assertEquals(2, parsed.get('attemptNumber'));
            System.assertNotEquals(null, parsed.get('submissionId'));
        }
    }

    @IsTest
    static void updateHandlerReturnsNullForBlankCallback() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            System.assertEquals(null, new RI_SubmissionUpdateCallbackHandler().buildPayload(null, 1));
        }
    }

    // ==== RI_SubmissionDeleteCallbackHandler ====

    @IsTest
    static void deleteHandlerEmitsFullPayloadWhenParentExists() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_Callback__c cb = provisionFixture(RI_CallbackEvents.SUBMISSION_DELETED, 'completed');

            String body = new RI_SubmissionDeleteCallbackHandler().buildPayload(cb, 1);
            System.assertNotEquals(null, body);

            Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(body);
            System.assertEquals('submission.deleted', parsed.get('event'));
            System.assertEquals(RI_CallbackEvents.SUBMISSION_DELETED, parsed.get('eventType'));
            System.assertNotEquals(null, parsed.get('submissionId'));
            System.assertNotEquals(null, parsed.get('accountId'));
            // Full-payload branch doesn't surface callbackName (parent identity
            // is enough). callbackName is the minimal-payload escape hatch.
            System.assertEquals(null, parsed.get('callbackName'));
        }
    }

    @IsTest
    static void deleteHandlerFallsBackToMinimalPayloadWhenParentMissing() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            // Simulate the natural DELETE flow: parent already gone by dispatch time.
            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = RI_CallbackEvents.SUBMISSION_DELETED,
                URL__c = 'https://example.com/webhook',
                Status__c = 'pending',
                Attempt_Number__c = 1
            );
            insert cb;
            cb = [SELECT Id, Name, Event_Type__c FROM RI_Callback__c WHERE Id = :cb.Id];

            String body = new RI_SubmissionDeleteCallbackHandler().buildPayload(cb, 1);
            System.assertNotEquals(null, body);

            Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(body);
            System.assertEquals('submission.deleted', parsed.get('event'));
            System.assertEquals(RI_CallbackEvents.SUBMISSION_DELETED, parsed.get('eventType'));
            // Minimal-payload branch: parent identity is gone, callbackName is
            // the receiver's only correlation key.
            System.assertEquals(cb.Name, parsed.get('callbackName'));
            System.assertEquals(null, parsed.get('submissionId'));
            System.assertEquals(null, parsed.get('accountId'));
        }
    }

    @IsTest
    static void deleteHandlerReturnsNullForBlankCallback() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            System.assertEquals(null, new RI_SubmissionDeleteCallbackHandler().buildPayload(null, 1));
        }
    }

    // ==== resolveNamedCredential (all 3 handlers share the same shape) ====

    @IsTest
    static void resolveNamedCredentialReturnsRoutedValue() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_Callback__c cb = provisionFixture(RI_CallbackEvents.SUBMISSION_CREATED, 'completed');
            // Stub the router so we don't need a real CMT row.
            RI_CallbackRouter.overrideCache(
                new Map<String, RI_Callback_Source_Routing__mdt>{
                    'agency_height' => new RI_Callback_Source_Routing__mdt(
                        DeveloperName = 'Agency_Height',
                        MasterLabel = 'agency_height',
                        Source__c = 'agency_height',
                        Named_Credential__c = 'Agency_Height_Webhook',
                        Active__c = true
                    )
                }
            );
            String nc = new RI_SubmissionCreateCallbackHandler().resolveNamedCredential(cb);
            System.assertEquals('Agency_Height_Webhook', nc);
        }
    }

    @IsTest
    static void resolveNamedCredentialReturnsNullWhenNoRouting() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_Callback__c cb = provisionFixture(RI_CallbackEvents.SUBMISSION_UPDATED, 'completed');
            // No CMT mapping for this source.
            RI_CallbackRouter.overrideCache(new Map<String, RI_Callback_Source_Routing__mdt>());
            System.assertEquals(
                null,
                new RI_SubmissionUpdateCallbackHandler().resolveNamedCredential(cb),
                'no mapping -> null -> dispatcher falls back to no-auth callout'
            );
        }
    }

    @IsTest
    static void resolveNamedCredentialReturnsNullWhenParentMissing() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            // Parent already gone (the natural DELETE flow).
            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = RI_CallbackEvents.SUBMISSION_DELETED,
                URL__c = 'https://example.com/webhook',
                Status__c = 'pending',
                Attempt_Number__c = 1
            );
            insert cb;
            cb = [SELECT Id, Name, Event_Type__c FROM RI_Callback__c WHERE Id = :cb.Id];
            System.assertEquals(null, new RI_SubmissionDeleteCallbackHandler().resolveNamedCredential(cb));
        }
    }

    @IsTest
    static void resolveNamedCredentialReturnsNullForBlankCallback() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            System.assertEquals(null, new RI_SubmissionCreateCallbackHandler().resolveNamedCredential(null));
            System.assertEquals(
                null,
                new RI_SubmissionCreateCallbackHandler().resolveNamedCredential(new RI_Callback__c())
            );
        }
    }

    // ==== RI_CallbackEventHandlerBase no-op hooks ====

    @IsTest
    static void baseClassNoOpHooksDoNotThrow() {
        // The base class supplies no-op defaults for onDelivered and
        // onAbandoned; covering them via a concrete subclass that doesn't
        // override them. Each test method gets a fresh static context so
        // the base-class branches are exercised here.
        RI_SubmissionCreateCallbackHandler handler = new RI_SubmissionCreateCallbackHandler();
        RI_Callback__c stub = new RI_Callback__c();
        handler.onDelivered(stub, null);
        handler.onAbandoned(stub);
    }

    @IsTest
    static void baseClassResolveNamedCredentialDefaultsToNull() {
        // All three submission handlers override resolveNamedCredential, so
        // the base's default isn't exercised by them. A test-only stub
        // covers it — and asserts the documented "no NC -> no auth" default
        // for unknown event types.
        TestOnlyStubHandler handler = new TestOnlyStubHandler();
        System.assertEquals(null, handler.resolveNamedCredential(new RI_Callback__c()));
    }

    /**
     * Test-only concrete handler that extends RI_CallbackEventHandlerBase
     * WITHOUT overriding resolveNamedCredential / onDelivered / onAbandoned.
     * Exists solely to give those base-class defaults a code path to run on.
     */
    private class TestOnlyStubHandler extends RI_CallbackEventHandlerBase {
        public override String buildPayload(RI_Callback__c callback, Integer attemptNumber) {
            return null;
        }
    }
}
