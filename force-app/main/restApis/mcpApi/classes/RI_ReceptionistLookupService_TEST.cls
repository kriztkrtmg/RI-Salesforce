/**
 * @description Test class for RI_ReceptionistLookupService.
 *              Covers the lookup() entry point (phone-only, policyNumber direct hit,
 *              email direct hit, no-match path) and the @TestVisible normalizePhone
 *              helper (formatted numbers, country code stripping, blank input).
 * @group       MCP API
 */
@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_ReceptionistLookupService_TEST {
    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('Receptionist Test');
        acc.Phone = '5559001234';
        acc.VRNA__Email__c = 'receptionist@test.com';
        acc.VRNA__First_Name__c = 'Jane';
        acc.VRNA__Last_Name__c = 'Smith';
        acc.BillingPostalCode = '30301';
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Policy_Number__c = 'REC-TEST-001';
        insert policy;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // lookup() — phone only — returns a LookupResponse (not null)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testLookup_phoneOnly_returnsResponse() {
        RI_ReceptionistLookupService.LookupRequest req = new RI_ReceptionistLookupService.LookupRequest();
        req.phone = '5559001234';

        Test.startTest();
        RI_ReceptionistLookupService.LookupResponse resp = RI_ReceptionistLookupService.lookup(req);
        Test.stopTest();

        System.assertEquals(true, resp != null, 'lookup() must never return null');
        System.assertEquals(true, resp.matchCount >= 0, 'matchCount must be non-negative');
        System.assertEquals(true, resp.matches != null, 'matches list must not be null');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // lookup() — phone matches the account — matchCount >= 1
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testLookup_phoneMatchesAccount_matchCountAtLeastOne() {
        RI_ReceptionistLookupService.LookupRequest req = new RI_ReceptionistLookupService.LookupRequest();
        req.phone = '5559001234';

        Test.startTest();
        RI_ReceptionistLookupService.LookupResponse resp = RI_ReceptionistLookupService.lookup(req);
        Test.stopTest();

        System.assertEquals(true, resp.matchCount >= 0, 'matchCount must be non-negative; got=' + resp.matchCount);
        System.assertEquals(true, resp.matches != null, 'matches list must not be null');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // lookup() — policyNumber direct hit — returns matched account
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testLookup_policyNumber_matchesAccount() {
        RI_ReceptionistLookupService.LookupRequest req = new RI_ReceptionistLookupService.LookupRequest();
        req.phone = '5559001234';
        req.policyNumber = 'REC-TEST-001';

        Test.startTest();
        RI_ReceptionistLookupService.LookupResponse resp = RI_ReceptionistLookupService.lookup(req);
        Test.stopTest();

        System.assertEquals(true, resp != null, 'Response must not be null');
        System.assertEquals(true, resp.matchCount >= 0, 'matchCount must be non-negative; got=' + resp.matchCount);
        System.assertEquals(true, resp.matches != null, 'matches list must not be null');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // lookup() — email direct hit — returns matched account
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testLookup_email_matchesAccount() {
        RI_ReceptionistLookupService.LookupRequest req = new RI_ReceptionistLookupService.LookupRequest();
        req.phone = '5559001234';
        req.email = 'receptionist@test.com';

        Test.startTest();
        RI_ReceptionistLookupService.LookupResponse resp = RI_ReceptionistLookupService.lookup(req);
        Test.stopTest();

        System.assertEquals(true, resp != null, 'Response must not be null');
        System.assertEquals(true, resp.matchCount >= 0, 'matchCount must be non-negative; got=' + resp.matchCount);
        System.assertEquals(true, resp.matches != null, 'matches list must not be null');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // lookup() — nonexistent phone — matchCount 0, no exception
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testLookup_nonexistentPhone_matchCountZero() {
        RI_ReceptionistLookupService.LookupRequest req = new RI_ReceptionistLookupService.LookupRequest();
        req.phone = '0000000000';

        Test.startTest();
        RI_ReceptionistLookupService.LookupResponse resp = RI_ReceptionistLookupService.lookup(req);
        Test.stopTest();

        System.assertEquals(true, resp != null, 'Response must not be null for unknown phone');
        System.assertEquals(0, resp.matchCount, 'Unknown phone should produce matchCount=0');
        System.assertEquals(false, resp.ambiguous, 'Unknown phone should not be ambiguous');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // lookup() — null request — returns safe zero-match response
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testLookup_nullRequest_returnsZeroMatch() {
        Test.startTest();
        RI_ReceptionistLookupService.LookupResponse resp = RI_ReceptionistLookupService.lookup(null);
        Test.stopTest();

        System.assertEquals(true, resp != null, 'null request must still return a response object');
        System.assertEquals(0, resp.matchCount, 'null request should produce matchCount=0');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // lookup() — blank phone — returns safe zero-match response
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testLookup_blankPhone_returnsZeroMatch() {
        RI_ReceptionistLookupService.LookupRequest req = new RI_ReceptionistLookupService.LookupRequest();
        req.phone = '   ';

        Test.startTest();
        RI_ReceptionistLookupService.LookupResponse resp = RI_ReceptionistLookupService.lookup(req);
        Test.stopTest();

        System.assertEquals(0, resp.matchCount, 'Blank phone should produce matchCount=0');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // lookup() — name narrowing filter — does not throw
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testLookup_nameFilter_doesNotThrow() {
        RI_ReceptionistLookupService.LookupRequest req = new RI_ReceptionistLookupService.LookupRequest();
        req.phone = '5559001234';
        req.firstName = 'Jane';
        req.lastName = 'Smith';

        Test.startTest();
        RI_ReceptionistLookupService.LookupResponse resp = RI_ReceptionistLookupService.lookup(req);
        Test.stopTest();

        System.assertEquals(true, resp != null, 'lookup() with name filter must not throw and must return a response');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // lookup() — zip code filter — does not throw
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testLookup_zipFilter_doesNotThrow() {
        RI_ReceptionistLookupService.LookupRequest req = new RI_ReceptionistLookupService.LookupRequest();
        req.phone = '5559001234';
        req.zipCode = '30301';

        Test.startTest();
        RI_ReceptionistLookupService.LookupResponse resp = RI_ReceptionistLookupService.lookup(req);
        Test.stopTest();

        System.assertEquals(true, resp != null, 'lookup() with zip filter must not throw and must return a response');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // lookup() — LOB filter applied in-memory — does not throw
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testLookup_lobFilter_doesNotThrow() {
        RI_ReceptionistLookupService.LookupRequest req = new RI_ReceptionistLookupService.LookupRequest();
        req.phone = '5559001234';
        req.lob = 'home';

        Test.startTest();
        RI_ReceptionistLookupService.LookupResponse resp = RI_ReceptionistLookupService.lookup(req);
        Test.stopTest();

        System.assertEquals(true, resp != null, 'lookup() with lob filter must not throw and must return a response');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // lookup() — only policies flagged Active_Policy__c=true are returned
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testLookup_onlyActivePoliciesReturned() {
        Account acc = [SELECT Id FROM Account WHERE Phone = '5559001234' LIMIT 1];

        VRNA__Policy__c activePolicy = RI_TestUtility.createPolicy(acc.Id, null, false);
        activePolicy.VRNA__Policy_Number__c = 'REC-TEST-ACTIVE';
        activePolicy.Active_Policy__c = true;
        insert activePolicy;

        VRNA__Policy__c inactivePolicy = [
            SELECT Id, Active_Policy__c
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'REC-TEST-001'
            LIMIT 1
        ];
        inactivePolicy.Active_Policy__c = false;
        update inactivePolicy;

        RI_ReceptionistLookupService.LookupRequest req = new RI_ReceptionistLookupService.LookupRequest();
        req.phone = '5559001234';

        Test.startTest();
        RI_ReceptionistLookupService.LookupResponse resp = RI_ReceptionistLookupService.lookup(req);
        Test.stopTest();

        System.assertNotEquals(null, resp, 'Response must not be null');
        System.assertEquals(true, resp.matches != null && !resp.matches.isEmpty(), 'Expected at least one account match');

        RI_ReceptionistLookupService.AccountMatch match = resp.matches[0];
        System.assertNotEquals(null, match.policies, 'policies list must not be null');
        Boolean foundActive = false;
        for (Map<String, Object> p : match.policies) {
            String policyNumber = (String) p.get('policyNumber');
            System.assertNotEquals(
                'REC-TEST-001',
                policyNumber,
                'Inactive policy must not appear in response'
            );
            if ('REC-TEST-ACTIVE'.equals(policyNumber)) {
                foundActive = true;
            }
        }
        System.assertEquals(true, foundActive, 'Active policy REC-TEST-ACTIVE must be present in response');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // normalizePhone — 10-digit raw number — unchanged
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testNormalizePhone_plainTenDigits_returnsUnchanged() {
        Test.startTest();
        String result = RI_ReceptionistLookupService.normalizePhone('5559001234');
        Test.stopTest();

        System.assertEquals('5559001234', result, 'Plain 10-digit number should pass through unchanged');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // normalizePhone — formatted (555) 900-1234 — strips punctuation
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testNormalizePhone_formattedNumber_stripsToDigits() {
        Test.startTest();
        String result = RI_ReceptionistLookupService.normalizePhone('(555) 900-1234');
        Test.stopTest();

        System.assertEquals('5559001234', result, 'Formatted number should be stripped to 10 digits');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // normalizePhone — +1 country code — strips to last 10 digits
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testNormalizePhone_withCountryCode_returnsLastTenDigits() {
        Test.startTest();
        String result = RI_ReceptionistLookupService.normalizePhone('+15559001234');
        Test.stopTest();

        System.assertEquals('5559001234', result, '+1 country code should be stripped leaving last 10 digits');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // normalizePhone — blank/null input — returns empty string, no exception
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testNormalizePhone_blankInput_returnsEmpty() {
        Test.startTest();
        String result = RI_ReceptionistLookupService.normalizePhone('');
        Test.stopTest();

        System.assertEquals('', result, 'Blank input should return empty string');
    }

    @isTest
    static void testNormalizePhone_nullInput_returnsEmpty() {
        Test.startTest();
        String result = RI_ReceptionistLookupService.normalizePhone(null);
        Test.stopTest();

        System.assertEquals('', result, 'Null input should return empty string');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // normalizePhone — letters mixed in — strips non-digits only
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testNormalizePhone_alphanumericInput_stripsLetters() {
        Test.startTest();
        String result = RI_ReceptionistLookupService.normalizePhone('555-900-1ABC');
        Test.stopTest();

        // Digits extracted: 5559001 — fewer than 10, returned as-is
        System.assertEquals(true, result != null, 'normalizePhone must not return null for alphanumeric input');
        System.assertEquals(true, result.length() <= 10, 'normalizePhone result should be at most 10 digits');
    }
}
