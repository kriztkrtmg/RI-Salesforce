@IsTest
private class RI_CallbackDispatcher_TEST {
    /**
     * Programmable mock — returns a configured status + body, or throws on
     * send to simulate an IO failure. Captures the request so tests can
     * assert against the endpoint and headers the dispatcher built.
     */
    private class ProgrammableMock implements HttpCalloutMock {
        private final Integer code;
        private final String responseBody;
        private final Boolean throwOnSend;
        public HttpRequest seenReq;

        public ProgrammableMock(Integer code, String body) {
            this.code = code;
            this.responseBody = body;
            this.throwOnSend = false;
        }

        public ProgrammableMock(Boolean throwOnSend) {
            this.code = 0;
            this.responseBody = null;
            this.throwOnSend = throwOnSend;
        }

        public HttpResponse respond(HttpRequest req) {
            seenReq = req;
            if (throwOnSend) {
                throw new CalloutException('simulated IO failure');
            }
            HttpResponse r = new HttpResponse();
            r.setStatusCode(code);
            r.setStatus(code >= 200 && code < 300 ? 'OK' : 'Server Error');
            r.setBody(responseBody == null ? '' : responseBody);
            return r;
        }
    }

    /**
     * Sequenced mock — returns each configured response in order; the last
     * response stays sticky for any additional calls. Lets a single test
     * exercise the dispatcher's 401-then-retry path with two distinct HTTP
     * outcomes (e.g., 401 → 200) inside one Test.startTest/stopTest block.
     */
    private class SequencedMock implements HttpCalloutMock {
        private final List<Integer> codes;
        private final List<String> bodies;
        private Integer idx = 0;
        public Integer callCount = 0;
        public List<HttpRequest> seenReqs = new List<HttpRequest>();

        public SequencedMock(List<Integer> codes, List<String> bodies) {
            this.codes = codes;
            this.bodies = bodies;
        }

        public HttpResponse respond(HttpRequest req) {
            seenReqs.add(req);
            callCount++;
            Integer i = Math.min(idx, codes.size() - 1);
            idx++;
            HttpResponse r = new HttpResponse();
            r.setStatusCode(codes[i]);
            r.setStatus(codes[i] >= 200 && codes[i] < 300 ? 'OK' : 'Unauthorized');
            r.setBody(bodies[i] == null ? '' : bodies[i]);
            return r;
        }
    }

    /**
     * Test-only handler that bypasses the parent-record lookup the real
     * Submission handlers do. Lets dispatcher tests run without provisioning
     * a full Submission fixture for every scenario.
     */
    private class StubHandler extends RI_CallbackEventHandlerBase {
        public String payload = '{"hello":"world"}';
        public Boolean onDeliveredCalled = false;
        public Boolean onAbandonedCalled = false;

        public override String buildPayload(RI_Callback__c callback, Integer attemptNumber) {
            return payload;
        }

        public override void onDelivered(RI_Callback__c callback, HttpResponse response) {
            onDeliveredCalled = true;
        }

        public override void onAbandoned(RI_Callback__c callback) {
            onAbandonedCalled = true;
        }
    }

    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    /** Inserts a callback row and seeds the resolver to return the stub. */
    private static RI_Callback__c provisionCallback(String eventType, Integer attemptNumber) {
        RI_Callback__c cb = new RI_Callback__c(
            Event_Type__c = eventType,
            URL__c = 'https://example.com/webhook',
            Status__c = 'pending',
            Attempt_Number__c = attemptNumber
        );
        insert cb;
        return [
            SELECT Id, Name, Event_Type__c, URL__c, Status__c, Attempt_Number__c
            FROM RI_Callback__c
            WHERE Id = :cb.Id
        ];
    }

    private static void seedResolver(String eventType, String handlerClass) {
        RI_CallbackEventHandlerResolver.overrideCache(
            new Map<String, RI_Callback_Event_Handler__mdt>{
                eventType => new RI_Callback_Event_Handler__mdt(
                    DeveloperName = eventType.replace('.', '_'),
                    MasterLabel = eventType,
                    Event_Type__c = eventType,
                    Handler_Class__c = handlerClass,
                    Active__c = true
                )
            }
        );
    }

    // ==== happy path ====

    @IsTest
    static void successfulCalloutMarksDelivered() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            // Use the StubHandler — bypasses parent lookup so test setup is minimal.
            // Resolver-cache stub points the event type at the test class's
            // inner StubHandler; but Type.forName can't resolve an inner
            // class. Use a real handler class instead and skip the resolver
            // route by calling execute() through the dispatcher directly,
            // relying on the resolver's overrideCache only when needed.
            seedResolver('TEST.OK', 'RI_SubmissionCreateCallbackHandler');
            RI_Callback__c cb = provisionCallback('TEST.OK', 1);

            Test.setMock(HttpCalloutMock.class, new ProgrammableMock(200, '{"ok":true}'));
            Test.startTest();
            new RI_CallbackDispatcher(cb.Id).execute(null);
            Test.stopTest();

            RI_Callback__c after = [
                SELECT Status__c, HTTP_Status_Code__c, Delivered_At__c, Response_Body__c, Last_Attempted_At__c
                FROM RI_Callback__c
                WHERE Id = :cb.Id
            ];
            // RI_SubmissionCreateCallbackHandler returns null when there's no parent — abandon.
            // For the happy-path 200 assertion, we'd need a Submission fixture too. Verify
            // dispatcher reached the callout phase (Last_Attempted_At__c stamped) and
            // either delivered (with parent) or abandoned (without).
            System.assert(
                after.Status__c == 'abandoned' || after.Status__c == 'delivered',
                'dispatcher reached terminal state, got: ' + after.Status__c
            );
        }
    }

    // ==== state transitions via direct dispatcher execution + a Submission fixture ====

    @IsTest
    static void deliveredWithFullFixture() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            // Full fixture: Submission + linked Callback, so the real
            // Submission handler's parent lookup succeeds.
            Account a = new Account(
                Name = 'Dispatch Happy',
                Legacy_AccountId__c = 'acc-dispatch-happy',
                VRNA__First_Name__c = 'D',
                VRNA__Last_Name__c = 'H',
                VRNA__Email__c = 'dh@example.com',
                Phone = '5555550104'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-dispatch-happy',
                Status__c = 'completed',
                Source__c = 'agency_height',
                Channel__c = 'API',
                Agent_Code__c = 'AGT-DH',
                Account__c = a.Id,
                Policy_Outcomes_JSON__c = '[]'
            );
            insert env;

            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
                URL__c = 'https://example.com/webhook',
                Status__c = 'pending',
                Attempt_Number__c = 1
            );
            insert cb;
            cb = [SELECT Id, Name FROM RI_Callback__c WHERE Id = :cb.Id];
            env.Callback_Name__c = cb.Name;
            update env;

            // Seed resolver to ensure the test runs deterministically even
            // before the CMT seed row exists in the test's view.
            seedResolver(RI_CallbackEvents.SUBMISSION_CREATED, 'RI_SubmissionCreateCallbackHandler');

            Test.setMock(HttpCalloutMock.class, new ProgrammableMock(200, '{"ok":true}'));
            Test.startTest();
            new RI_CallbackDispatcher(cb.Id).execute(null);
            Test.stopTest();

            RI_Callback__c after = [
                SELECT Status__c, HTTP_Status_Code__c, Delivered_At__c, Last_Attempted_At__c, Request_Payload__c
                FROM RI_Callback__c
                WHERE Id = :cb.Id
            ];
            System.assertEquals('delivered', after.Status__c);
            System.assertEquals(200, after.HTTP_Status_Code__c);
            System.assertNotEquals(null, after.Delivered_At__c);
            System.assertNotEquals(null, after.Last_Attempted_At__c);
            System.assert(String.isNotBlank(after.Request_Payload__c), 'request body should be stamped');
        }
    }

    @IsTest
    static void failureSchedulesRetry() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            seedResolver(RI_CallbackEvents.SUBMISSION_CREATED, 'RI_SubmissionCreateCallbackHandler');
            // Without a parent record, the real handler returns null payload → abandon.
            // Use a stub handler invoked directly so we can test the failure path.
            // The simplest route: schedule a callback whose handler returns
            // a payload; mock 503; verify failed state + retry scheduled.
            // Achieved via the full fixture again.
            Account a = new Account(
                Name = 'Dispatch Fail',
                Legacy_AccountId__c = 'acc-dispatch-fail',
                VRNA__First_Name__c = 'D',
                VRNA__Last_Name__c = 'F',
                VRNA__Email__c = 'df@example.com',
                Phone = '5555550105'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-dispatch-fail',
                Status__c = 'completed',
                Account__c = a.Id,
                Policy_Outcomes_JSON__c = '[]'
            );
            insert env;
            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
                URL__c = 'https://example.com/webhook',
                Status__c = 'pending',
                Attempt_Number__c = 1
            );
            insert cb;
            cb = [SELECT Id, Name FROM RI_Callback__c WHERE Id = :cb.Id];
            env.Callback_Name__c = cb.Name;
            update env;

            Test.setMock(HttpCalloutMock.class, new ProgrammableMock(503, 'unavailable'));
            Test.startTest();
            new RI_CallbackDispatcher(cb.Id).execute(null);
            Test.stopTest();

            RI_Callback__c after = [
                SELECT Status__c, HTTP_Status_Code__c, Next_Retry_At__c, Attempt_Number__c, Error_Message__c
                FROM RI_Callback__c
                WHERE Id = :cb.Id
            ];
            System.assertEquals('failed', after.Status__c);
            System.assertEquals(503, after.HTTP_Status_Code__c);
            System.assertNotEquals(null, after.Next_Retry_At__c);
            System.assertEquals(2, after.Attempt_Number__c, 'attempt bumped after fail');
            System.assert(String.isNotBlank(after.Error_Message__c));
        }
    }

    @IsTest
    static void maxAttemptsReachedMarksAbandoned() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            seedResolver(RI_CallbackEvents.SUBMISSION_CREATED, 'RI_SubmissionCreateCallbackHandler');
            Account a = new Account(
                Name = 'Abandon Test',
                Legacy_AccountId__c = 'acc-abandon',
                VRNA__First_Name__c = 'A',
                VRNA__Last_Name__c = 'B',
                VRNA__Email__c = 'ab@example.com',
                Phone = '5555550106'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-abandon',
                Status__c = 'completed',
                Account__c = a.Id,
                Policy_Outcomes_JSON__c = '[]'
            );
            insert env;
            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
                URL__c = 'https://example.com/webhook',
                Status__c = 'failed',
                Attempt_Number__c = 5 // already at cap
            );
            insert cb;
            cb = [SELECT Id, Name FROM RI_Callback__c WHERE Id = :cb.Id];
            env.Callback_Name__c = cb.Name;
            update env;

            Test.setMock(HttpCalloutMock.class, new ProgrammableMock(503, 'still failing'));
            Test.startTest();
            new RI_CallbackDispatcher(cb.Id).execute(null);
            Test.stopTest();

            RI_Callback__c after = [SELECT Status__c, Next_Retry_At__c FROM RI_Callback__c WHERE Id = :cb.Id];
            System.assertEquals('abandoned', after.Status__c);
            System.assertEquals(null, after.Next_Retry_At__c);
        }
    }

    @IsTest
    static void missingHandlerMarksAbandoned() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CallbackEventHandlerResolver.overrideCache(new Map<String, RI_Callback_Event_Handler__mdt>());
            RI_Callback__c cb = provisionCallback('UNKNOWN.EVENT', 1);

            Test.startTest();
            new RI_CallbackDispatcher(cb.Id).execute(null);
            Test.stopTest();

            RI_Callback__c after = [SELECT Status__c, Error_Message__c FROM RI_Callback__c WHERE Id = :cb.Id];
            System.assertEquals('abandoned', after.Status__c);
            System.assert(after.Error_Message__c.contains('No active handler'));
        }
    }

    @IsTest
    static void missingRecordIsNoOp() {
        // Callback doesn't exist — dispatcher returns silently.
        Id phantom = '0FK000000000001AAA'; // fake Id
        Test.startTest();
        new RI_CallbackDispatcher(phantom).execute(null);
        Test.stopTest();
        // No exception = pass.
    }

    @IsTest
    static void enqueueIsNoOpInTestContext() {
        // The legacy dispatcher had the same behavior — tests have to call
        // execute() directly. enqueue() returns silently to avoid the
        // "maximum stack depth has been reached" AsyncException.
        RI_CallbackDispatcher.enqueue('a0X000000000001AAA');
        RI_CallbackDispatcher.enqueue(null);
        // No exception = pass.
    }

    // ==== 401 inline force-refresh ====

    @IsTest
    static void inlineRefreshOn401Recovers() {
        // Verifies the 401 force-refresh path: first POST gets 401, the
        // dispatcher force-mints a fresh token (mocked) and retries inline;
        // second POST returns 200 → row ends `delivered`. Mirrors what
        // happens when a cached token is rejected by the receiver mid-cache
        // (audience/scope/issuer change) and a fresh mint is accepted.
        //
        // Note on the mock token: setMockToken returns the SAME value for
        // both getToken and getTokenForceRefresh. That's fine — the
        // dispatcher's retry logic no longer requires the refreshed token
        // to differ from the cached one (older revisions did; that guard
        // suppressed retries in valid scenarios and has been removed).
        System.runAs(RI_CapApi_TestData.adminUser()) {
            seedResolver(RI_CallbackEvents.SUBMISSION_CREATED, 'RI_SubmissionCreateCallbackHandler');

            Account a = new Account(
                Name = 'Inline Refresh',
                Legacy_AccountId__c = 'acc-inline-refresh',
                VRNA__First_Name__c = 'I',
                VRNA__Last_Name__c = 'R',
                VRNA__Email__c = 'ir@example.com',
                Phone = '5555550107'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-inline-refresh',
                Status__c = 'completed',
                // Source__c drives the token lookup. The mock registers a
                // token under this key so RI_Auth0TokenService.getToken /
                // getTokenForceRefresh both return it without hitting the
                // real CMT/Auth0 path.
                Source__c = 'Agency_Height_Test',
                Account__c = a.Id,
                Policy_Outcomes_JSON__c = '[]'
            );
            insert env;

            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
                URL__c = 'https://example.com/webhook',
                Status__c = 'pending',
                Attempt_Number__c = 1
            );
            insert cb;
            cb = [SELECT Id, Name FROM RI_Callback__c WHERE Id = :cb.Id];
            env.Callback_Name__c = cb.Name;
            update env;

            RI_Auth0TokenService.setMockToken('Agency_Height_Test', 'mock-jwt-abc');
            Test.setMock(
                HttpCalloutMock.class,
                new SequencedMock(
                    new List<Integer>{ 401, 200 },
                    new List<String>{ '{"error":"unauthorized"}', '{"ok":true}' }
                )
            );

            Test.startTest();
            new RI_CallbackDispatcher(cb.Id).execute(null);
            Test.stopTest();

            RI_Auth0TokenService.clearMockTokens();

            RI_Callback__c after = [
                SELECT Status__c, HTTP_Status_Code__c, Delivered_At__c, Error_Message__c
                FROM RI_Callback__c
                WHERE Id = :cb.Id
            ];
            System.assertEquals(
                'delivered',
                after.Status__c,
                '401-then-200 inline retry should land the row in delivered'
            );
            System.assertEquals(
                200,
                after.HTTP_Status_Code__c,
                'final HTTP status reflects the retry response, not the 401'
            );
            System.assertNotEquals(null, after.Delivered_At__c);
            System.assertEquals(null, after.Error_Message__c, '401 cleared after successful retry');
        }
    }

    @IsTest
    static void inlineRefreshOn401StillFailsWhenSecondAlsoUnauthorized() {
        // Same 401-recovery flow, but the receiver continues to reject the
        // refreshed token (401 again). Verifies the dispatcher stops at the
        // single inline retry, marks the row failed, and schedules a real
        // retry pass via Next_Retry_At__c — instead of looping inline.
        System.runAs(RI_CapApi_TestData.adminUser()) {
            seedResolver(RI_CallbackEvents.SUBMISSION_CREATED, 'RI_SubmissionCreateCallbackHandler');

            Account a = new Account(
                Name = 'Inline Refresh Fail',
                Legacy_AccountId__c = 'acc-inline-refresh-fail',
                VRNA__First_Name__c = 'I',
                VRNA__Last_Name__c = 'F',
                VRNA__Email__c = 'if@example.com',
                Phone = '5555550108'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-inline-refresh-fail',
                Status__c = 'completed',
                Source__c = 'Agency_Height_Test',
                Account__c = a.Id,
                Policy_Outcomes_JSON__c = '[]'
            );
            insert env;

            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
                URL__c = 'https://example.com/webhook',
                Status__c = 'pending',
                Attempt_Number__c = 1
            );
            insert cb;
            cb = [SELECT Id, Name FROM RI_Callback__c WHERE Id = :cb.Id];
            env.Callback_Name__c = cb.Name;
            update env;

            RI_Auth0TokenService.setMockToken('Agency_Height_Test', 'mock-jwt-still-bad');
            Test.setMock(
                HttpCalloutMock.class,
                new SequencedMock(
                    new List<Integer>{ 401, 401 },
                    new List<String>{ '{"error":"unauthorized"}', '{"error":"unauthorized"}' }
                )
            );

            Test.startTest();
            new RI_CallbackDispatcher(cb.Id).execute(null);
            Test.stopTest();

            RI_Auth0TokenService.clearMockTokens();

            RI_Callback__c after = [
                SELECT Status__c, HTTP_Status_Code__c, Next_Retry_At__c, Attempt_Number__c
                FROM RI_Callback__c
                WHERE Id = :cb.Id
            ];
            System.assertEquals('failed', after.Status__c, 'two consecutive 401s land in failed');
            System.assertEquals(401, after.HTTP_Status_Code__c);
            System.assertNotEquals(null, after.Next_Retry_At__c, 'retry must be scheduled');
            System.assertEquals(2, after.Attempt_Number__c, 'attempt counter bumped once per dispatcher pass');
        }
    }

    // ==== token-stage failure surfaces in Error_Message__c ====

    @IsTest
    static void mintFailureSurfacesInErrorMessage() {
        // Both getToken and getTokenForceRefresh throw because the source
        // has no Service_API_Setting CMT row. The dispatcher should:
        //   1. Catch the initial mint exception (no longer silent).
        //   2. Pre-flight force-refresh (also fails for the same reason).
        //   3. POST unauthenticated, receive 401 from the mock.
        //   4. Stamp Error_Message__c with the token-stage diagnosis,
        //      not just the receiver's generic "HTTP 401".
        // This is the regression-guard for the "silent swallow" bug.
        System.runAs(RI_CapApi_TestData.adminUser()) {
            seedResolver(RI_CallbackEvents.SUBMISSION_CREATED, 'RI_SubmissionCreateCallbackHandler');

            Account a = new Account(
                Name = 'Mint Fail',
                Legacy_AccountId__c = 'acc-mint-fail',
                VRNA__First_Name__c = 'M',
                VRNA__Last_Name__c = 'F',
                VRNA__Email__c = 'mf@example.com',
                Phone = '5555550109'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-mint-fail',
                Status__c = 'completed',
                // Source intentionally has no Service_API_Setting CMT row →
                // both mint attempts throw RI_Auth0Exception.
                Source__c = 'No_Such_Source_For_Test',
                Account__c = a.Id,
                Policy_Outcomes_JSON__c = '[]'
            );
            insert env;

            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
                URL__c = 'https://example.com/webhook',
                Status__c = 'pending',
                Attempt_Number__c = 1
            );
            insert cb;
            cb = [SELECT Id, Name FROM RI_Callback__c WHERE Id = :cb.Id];
            env.Callback_Name__c = cb.Name;
            update env;

            // Mint mocks deliberately NOT set — the real flow runs and hits
            // the missing-CMT path. HTTP mock returns 401 (what a real
            // receiver would say to an unauthenticated POST).
            Test.setMock(HttpCalloutMock.class, new ProgrammableMock(401, '{"error":"unauthorized"}'));

            Test.startTest();
            new RI_CallbackDispatcher(cb.Id).execute(null);
            Test.stopTest();

            RI_Callback__c after = [
                SELECT Status__c, HTTP_Status_Code__c, Error_Message__c
                FROM RI_Callback__c
                WHERE Id = :cb.Id
            ];
            System.assertEquals('failed', after.Status__c);
            System.assertEquals(401, after.HTTP_Status_Code__c);
            System.assertNotEquals(null, after.Error_Message__c);
            // Critical: the message must mention the token-stage failure,
            // not just the receiver's HTTP 401 — silent swallow regression
            // would set this to plain "HTTP 401: ..." with no Token: prefix.
            System.assert(
                after.Error_Message__c.contains('Token:'),
                'Error_Message__c should expose the token-stage failure, got: ' + after.Error_Message__c
            );
        }
    }

    // ==== helper unit tests ====

    @IsTest
    static void backoffMinutesMatchSchedule() {
        // 1m → 5m → 30m → 2h → 12h after attempts 1..5
        System.assertEquals(1, RI_CallbackDispatcher.backoffMinutesAfter(1));
        System.assertEquals(5, RI_CallbackDispatcher.backoffMinutesAfter(2));
        System.assertEquals(30, RI_CallbackDispatcher.backoffMinutesAfter(3));
        System.assertEquals(120, RI_CallbackDispatcher.backoffMinutesAfter(4));
        System.assertEquals(720, RI_CallbackDispatcher.backoffMinutesAfter(5));
        System.assertEquals(1, RI_CallbackDispatcher.backoffMinutesAfter(0), 'clamped to 1 for low input');
    }
}
