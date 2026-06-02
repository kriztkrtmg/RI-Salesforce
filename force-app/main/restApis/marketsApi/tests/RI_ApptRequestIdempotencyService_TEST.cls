/**
 * @description Unit tests for RI_ApptRequestIdempotencyService: composite-key building,
 *              order-insensitive body hashing, and the FIRST_CALL / REPLAY / CONFLICT decisions.
 *              The check() path queries Request__c by External_Request_Id__c, so DML-backed tests
 *              defensively skip when the appointment schema is absent.
 */
@IsTest
private class RI_ApptRequestIdempotencyService_TEST {
    @IsTest
    static void buildCompositeKey_scopesPerSource() {
        System.assertEquals(
            'Agency Height::abc',
            RI_ApptRequestIdempotencyService.buildCompositeKey('Agency Height', 'abc')
        );
        System.assertEquals(
            'Renegade::abc',
            RI_ApptRequestIdempotencyService.buildCompositeKey('Renegade', 'abc'),
            'same partner key under a different source yields a different composite key'
        );
    }

    @IsTest
    static void buildCompositeKey_blankExternalId_null() {
        System.assertEquals(null, RI_ApptRequestIdempotencyService.buildCompositeKey('Agency Height', ''));
    }

    @IsTest
    static void computeBodyHash_orderInsensitive() {
        String a = '{"source":"Agency Height","agentId":"x","expectedPoliciesBoundPerMonth":8}';
        String b = '{"expectedPoliciesBoundPerMonth":8,"agentId":"x","source":"Agency Height"}';
        System.assertEquals(
            RI_ApptRequestIdempotencyService.computeBodyHash(a),
            RI_ApptRequestIdempotencyService.computeBodyHash(b),
            'reordered keys hash identically'
        );
    }

    @IsTest
    static void computeBodyHash_differsOnContentChange() {
        String a = '{"expectedPoliciesBoundPerMonth":8}';
        String b = '{"expectedPoliciesBoundPerMonth":9}';
        System.assertNotEquals(
            RI_ApptRequestIdempotencyService.computeBodyHash(a),
            RI_ApptRequestIdempotencyService.computeBodyHash(b)
        );
    }

    @IsTest
    static void check_blankKey_firstCall() {
        RI_ApptRequestIdempotencyService.CheckResult result = RI_ApptRequestIdempotencyService.check(null, 'hash');
        System.assertEquals(RI_ApptRequestIdempotencyService.Outcome.FIRST_CALL, result.outcome);
    }

    @IsTest
    static void check_noMatch_firstCall() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        RI_ApptRequestIdempotencyService.CheckResult result = RI_ApptRequestIdempotencyService.check(
            'Agency Height::never-seen',
            'hash'
        );
        System.assertEquals(RI_ApptRequestIdempotencyService.Outcome.FIRST_CALL, result.outcome);
    }

    @IsTest
    static void check_sameHash_replay_differentHash_conflict() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;

        // Carrier_Name__c must resolve to a real Account: the RI_Request before-insert trigger
        // populates Appointment_Requirement__c from the carrier for Carrier Appointment requests.
        // Agent__c / State_Applied_For__c / Target_LOB__c are intentionally left blank so the
        // Request_Appointment_Pre_Validation flow (which requires all four) does not fire here.
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');

        Request__c existing = new Request__c();
        existing.Request_Type__c = 'Carrier Appointment';
        existing.Request_Subtype__c = 'Appointment';
        existing.Carrier_Name__c = carrier.Id;
        existing.External_Request_Id__c = 'Agency Height::key-1';
        existing.Idempotency_Body_Hash__c = 'hash-aaa';
        insert existing;

        RI_ApptRequestIdempotencyService.CheckResult replay = RI_ApptRequestIdempotencyService.check(
            'Agency Height::key-1',
            'hash-aaa'
        );
        System.assertEquals(
            RI_ApptRequestIdempotencyService.Outcome.REPLAY,
            replay.outcome,
            'same key + same hash is a replay'
        );
        System.assertEquals(existing.Id, replay.existing.Id);

        Boolean conflicted = false;
        try {
            RI_ApptRequestIdempotencyService.check('Agency Height::key-1', 'hash-bbb');
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            conflicted = true;
            System.assertEquals(RI_ApiErrorCode.CONFLICT, ve.httpCode);
        }
        System.assert(conflicted, 'same key + different hash conflicts (409)');
    }
}
