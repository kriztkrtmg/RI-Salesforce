/**
 * @description Unit tests for RI_CrossSellAggregationHelper.persistFromResponse(accountId, json).
 *              Each test feeds a hand-crafted Athena response JSON and asserts the helper writes
 *              Cross_Sell_Opportunities__c and Cross_Sell_Value__c correctly to every policy on
 *              the account. No HTTP callouts are involved — persistFromResponse only parses + writes.
 */
@IsTest
private class RI_CrossSellAggregationHelper_TEST {
    // ────────────────────────────────────────────────────
    // Fixtures
    // ────────────────────────────────────────────────────

    private static final String JSON_THREE_ELIGIBLE_PLUS_ONE_INELIGIBLE =
        '{"data":{"recommendations":[' +
        '{"product":"umbrella","estimated_premium":200,"eligible":true},' +
        '{"product":"auto","estimated_premium":1200,"eligible":true},' +
        '{"product":"life","estimated_premium":400,"eligible":true},' +
        '{"product":"renters","estimated_premium":0,"eligible":false}' +
        ']}}';

    private static final String JSON_EMPTY = '{"data":{"recommendations":[]}}';
    private static final String JSON_NO_DATA_KEY = '{"foo":"bar"}';
    private static final String JSON_MALFORMED = 'not-valid-json';
    private static final String JSON_NULL_PREMIUM =
        '{"data":{"recommendations":[' +
        '{"product":"auto","estimated_premium":null,"eligible":true},' +
        '{"product":"life","estimated_premium":400,"eligible":true}' +
        ']}}';

    @TestSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('CrossSell Helper Test Account');
        insert acc;
    }

    // ────────────────────────────────────────────────────
    // Happy path
    // ────────────────────────────────────────────────────

    @IsTest
    static void persistFromResponse_writesCountAndSum_acrossAllPoliciesOnAccount() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        // Three policies on the same account, all starting null
        VRNA__Policy__c p1 = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        VRNA__Policy__c p2 = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        VRNA__Policy__c p3 = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        insert new List<VRNA__Policy__c>{ p1, p2, p3 };

        Test.startTest();
        RI_CrossSellAggregationHelper.persistFromResponse(acc.Id, JSON_THREE_ELIGIBLE_PLUS_ONE_INELIGIBLE);
        Test.stopTest();

        List<VRNA__Policy__c> after = [
            SELECT Id, Cross_Sell_Opportunities__c, Cross_Sell_Value__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :acc.Id
        ];
        System.assertEquals(3, after.size(), 'Three policies expected on the account');
        for (VRNA__Policy__c p : after) {
            System.assertEquals(
                3,
                p.Cross_Sell_Opportunities__c,
                'Count should be 3 — eligible recs only (renters dropped)'
            );
            System.assertEquals(1800, p.Cross_Sell_Value__c, 'Sum should be 200+1200+400=1800 — eligible only');
        }
    }

    // ────────────────────────────────────────────────────
    // Empty / malformed input writes zeros (clears stale values)
    // ────────────────────────────────────────────────────

    @IsTest
    static void persistFromResponse_emptyRecommendations_writesZeros() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c p = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        // Pre-populate with stale values so we can prove they get cleared
        p.Cross_Sell_Opportunities__c = 99;
        p.Cross_Sell_Value__c = 9999;
        insert p;

        Test.startTest();
        RI_CrossSellAggregationHelper.persistFromResponse(acc.Id, JSON_EMPTY);
        Test.stopTest();

        VRNA__Policy__c after = [
            SELECT Cross_Sell_Opportunities__c, Cross_Sell_Value__c
            FROM VRNA__Policy__c
            WHERE Id = :p.Id
        ];
        System.assertEquals(0, after.Cross_Sell_Opportunities__c, 'Stale count should be cleared to 0');
        System.assertEquals(0, after.Cross_Sell_Value__c, 'Stale sum should be cleared to 0');
    }

    @IsTest
    static void persistFromResponse_malformedJson_writesZerosAndDoesNotThrow() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c p = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        p.Cross_Sell_Opportunities__c = 99;
        p.Cross_Sell_Value__c = 9999;
        insert p;

        Test.startTest();
        // Helper logs and returns zeros — must not throw
        RI_CrossSellAggregationHelper.persistFromResponse(acc.Id, JSON_MALFORMED);
        Test.stopTest();

        VRNA__Policy__c after = [
            SELECT Cross_Sell_Opportunities__c, Cross_Sell_Value__c
            FROM VRNA__Policy__c
            WHERE Id = :p.Id
        ];
        System.assertEquals(0, after.Cross_Sell_Opportunities__c, 'Malformed JSON → 0 count');
        System.assertEquals(0, after.Cross_Sell_Value__c, 'Malformed JSON → 0 sum');
    }

    @IsTest
    static void persistFromResponse_jsonWithoutDataKey_writesZeros() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c p = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        insert p;

        Test.startTest();
        RI_CrossSellAggregationHelper.persistFromResponse(acc.Id, JSON_NO_DATA_KEY);
        Test.stopTest();

        VRNA__Policy__c after = [
            SELECT Cross_Sell_Opportunities__c, Cross_Sell_Value__c
            FROM VRNA__Policy__c
            WHERE Id = :p.Id
        ];
        System.assertEquals(0, after.Cross_Sell_Opportunities__c);
        System.assertEquals(0, after.Cross_Sell_Value__c);
    }

    @IsTest
    static void persistFromResponse_blankBody_writesZeros() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c p = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        p.Cross_Sell_Opportunities__c = 5;
        p.Cross_Sell_Value__c = 500;
        insert p;

        Test.startTest();
        RI_CrossSellAggregationHelper.persistFromResponse(acc.Id, '');
        Test.stopTest();

        VRNA__Policy__c after = [
            SELECT Cross_Sell_Opportunities__c, Cross_Sell_Value__c
            FROM VRNA__Policy__c
            WHERE Id = :p.Id
        ];
        System.assertEquals(0, after.Cross_Sell_Opportunities__c);
        System.assertEquals(0, after.Cross_Sell_Value__c);
    }

    // ────────────────────────────────────────────────────
    // Defensive guards
    // ────────────────────────────────────────────────────

    @IsTest
    static void persistFromResponse_nullAccountId_doesNothing() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c p = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        p.Cross_Sell_Opportunities__c = 7;
        p.Cross_Sell_Value__c = 777;
        insert p;

        Test.startTest();
        RI_CrossSellAggregationHelper.persistFromResponse(null, JSON_THREE_ELIGIBLE_PLUS_ONE_INELIGIBLE);
        Test.stopTest();

        VRNA__Policy__c after = [
            SELECT Cross_Sell_Opportunities__c, Cross_Sell_Value__c
            FROM VRNA__Policy__c
            WHERE Id = :p.Id
        ];
        // Guard at top of method returns immediately — no SOQL, no DML
        System.assertEquals(7, after.Cross_Sell_Opportunities__c, 'Null accountId should not touch the field');
        System.assertEquals(777, after.Cross_Sell_Value__c, 'Null accountId should not touch the field');
    }

    @IsTest
    static void persistFromResponse_accountWithNoPolicies_isNoop() {
        Account acc = RI_TestUtility.createAccount('No Policies Account');
        insert acc;

        Test.startTest();
        // Should run cleanly with no DML, no exception
        RI_CrossSellAggregationHelper.persistFromResponse(acc.Id, JSON_THREE_ELIGIBLE_PLUS_ONE_INELIGIBLE);
        Test.stopTest();

        Integer policyCount = [SELECT COUNT() FROM VRNA__Policy__c WHERE VRNA__Account__c = :acc.Id];
        System.assertEquals(0, policyCount, 'Account should have no policies');
    }

    // ────────────────────────────────────────────────────
    // Numeric handling
    // ────────────────────────────────────────────────────

    @IsTest
    static void persistFromResponse_nullPremiumCountsButContributesZero() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c p = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        insert p;

        Test.startTest();
        RI_CrossSellAggregationHelper.persistFromResponse(acc.Id, JSON_NULL_PREMIUM);
        Test.stopTest();

        VRNA__Policy__c after = [
            SELECT Cross_Sell_Opportunities__c, Cross_Sell_Value__c
            FROM VRNA__Policy__c
            WHERE Id = :p.Id
        ];
        System.assertEquals(2, after.Cross_Sell_Opportunities__c, 'Both eligible recs counted');
        System.assertEquals(400, after.Cross_Sell_Value__c, 'Null premium contributes 0; only the 400 counts');
    }

    // ────────────────────────────────────────────────────
    // Idempotency — second call with same values should not DML
    // ────────────────────────────────────────────────────

    @IsTest
    static void persistFromResponse_secondCallWithSameValues_noChange() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c p = RI_TestUtility.createPolicy(acc.Id, 'Written', false);
        insert p;

        // First call — populates the fields
        RI_CrossSellAggregationHelper.persistFromResponse(acc.Id, JSON_THREE_ELIGIBLE_PLUS_ONE_INELIGIBLE);

        VRNA__Policy__c afterFirst = [
            SELECT Id, LastModifiedDate, Cross_Sell_Opportunities__c, Cross_Sell_Value__c
            FROM VRNA__Policy__c
            WHERE Id = :p.Id
        ];

        Test.startTest();
        // Second identical call — should be a no-op
        RI_CrossSellAggregationHelper.persistFromResponse(acc.Id, JSON_THREE_ELIGIBLE_PLUS_ONE_INELIGIBLE);
        Test.stopTest();

        VRNA__Policy__c afterSecond = [
            SELECT Id, LastModifiedDate, Cross_Sell_Opportunities__c, Cross_Sell_Value__c
            FROM VRNA__Policy__c
            WHERE Id = :p.Id
        ];

        // Values unchanged
        System.assertEquals(afterFirst.Cross_Sell_Opportunities__c, afterSecond.Cross_Sell_Opportunities__c);
        System.assertEquals(afterFirst.Cross_Sell_Value__c, afterSecond.Cross_Sell_Value__c);
        // LastModifiedDate proves no DML happened on the second call
        System.assertEquals(
            afterFirst.LastModifiedDate,
            afterSecond.LastModifiedDate,
            'Second identical call should not have triggered DML — LastModifiedDate must match'
        );
    }
}
