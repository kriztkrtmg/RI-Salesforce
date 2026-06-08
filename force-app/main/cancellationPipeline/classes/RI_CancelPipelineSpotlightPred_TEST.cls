@IsTest
private class RI_CancelPipelineSpotlightPred_TEST {
    // Filter keys mirror Spotlight_Filter__mdt.Filter_Key__c — values match the literals
    // RI_CancellationPipelineSpotlightPred.buildPredicate switches on. Hardcoded so tests
    // do not require deployed CMT records (matches RI_RenewalPipelineSpotlightPred_TEST).
    private static final Map<String, String> FILTER_KEY_BY_DEV_NAME = new Map<String, String>{
        'Cancellation_New_Notices_7_Days' => 'newNotices7Days',
        'Cancellation_Non_Payment_Saveable' => 'nonPaymentSaveable',
        'Cancellation_UW_No_Remarket' => 'uwCancellationNoRemarket',
        'Cancellation_No_Lost_Reason_90' => 'cancelledNoLostReason90Days',
        'Cancellation_Lost_For_Price_30' => 'lostForPrice30Days'
    };

    private static String filterKey(String developerName) {
        return FILTER_KEY_BY_DEV_NAME.get(developerName);
    }
    @IsTest
    static void blankKeyReturnsNull() {
        System.assertEquals(
            null,
            RI_CancellationPipelineSpotlightPred.buildPredicate(null),
            'Null filter key should return null'
        );
        System.assertEquals(
            null,
            RI_CancellationPipelineSpotlightPred.buildPredicate(''),
            'Empty filter key should return null'
        );
    }

    @IsTest
    static void unknownKeyReturnsNull() {
        System.assertEquals(
            null,
            RI_CancellationPipelineSpotlightPred.buildPredicate('notAValidKey'),
            'Unknown filter key should return null'
        );
    }

    @IsTest
    static void newNotices7DaysReturnsFragment() {
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_New_Notices_7_Days'));
        Test.stopTest();

        System.assertNotEquals(null, pred, 'Should return a SOQL fragment');
        System.assert(pred.contains('Pending Cancellation'), 'Fragment should reference Pending Cancellation status');
        System.assert(pred.contains('Cancelled'), 'Fragment should also reference Cancelled status');
        System.assert(pred.contains('LAST_N_DAYS:7'), 'Fragment should reference 7-day window');
    }

    @IsTest
    static void nonPaymentSaveableReturnsFragment() {
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(
            filterKey('Cancellation_Non_Payment_Saveable')
        );

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('Non-Payment'), 'Fragment should reference Non-Payment reason');
    }

    @IsTest
    static void uwCancellationNoRemarketReturnsFragment() {
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_UW_No_Remarket'));

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('Underwriting Reasons'), 'Fragment should reference UW reason');
    }

    @IsTest
    static void cancelledNoLostReason90DaysReturnsFragment() {
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_No_Lost_Reason_90'));

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('LAST_N_DAYS:90'), 'Fragment should reference 90-day window');
        System.assert(pred.contains('Lost_Reason__c = null'), 'Fragment should require null Lost_Reason');
    }

    @IsTest
    static void lostForPrice30DaysReturnsFragment() {
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_Lost_For_Price_30'));

        System.assertNotEquals(null, pred);
        System.assert(pred.contains('LAST_N_DAYS:30'), 'Fragment should reference 30-day window');
        System.assert(pred.contains('Price'), 'Fragment should reference Price lost reason');
    }

    @IsTest
    static void cancelledNoLostReason90DaysMatchAppears() {
        Account acc = RI_TestUtility.createAccount('No Lost Reason Match Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Cancelled', false);
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-45);
        insert policy;

        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_No_Lost_Reason_90'));
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Cancelled policy with no lost reason within 90 days SHOULD appear');
    }

    @IsTest
    static void cancelledNoLostReason90DaysHasLostReasonExcluded() {
        Account acc = RI_TestUtility.createAccount('Has Lost Reason Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Cancelled', false);
        policy.Lost_Reason__c = 'Price';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-45);
        insert policy;

        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_No_Lost_Reason_90'));
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Policy with a Lost_Reason set SHOULD NOT appear');
    }

    @IsTest
    static void cancelledNoLostReason90DaysPendingCancellationMatchAppears() {
        Account acc = RI_TestUtility.createAccount('Pending Cancel No Lost Reason Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-45);
        insert policy;

        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_No_Lost_Reason_90'));
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(
            !results.isEmpty(),
            'Pending Cancellation policy with no lost reason within 90 days SHOULD appear'
        );
    }

    @IsTest
    static void cancelledNoLostReason90DaysOlderThan90DaysExcluded() {
        Account acc = RI_TestUtility.createAccount('Old No Lost Reason Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Cancelled', false);
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-91);
        insert policy;

        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_No_Lost_Reason_90'));
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Policy cancelled 91 days ago SHOULD NOT appear');
    }

    @IsTest
    static void nonPaymentPendingPchReturnsFragment() {
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildNonPaymentPendingPolicyIds();
        Test.stopTest();

        System.assertEquals(null, pred, 'Should return null when no matching policies exist');
    }

    @IsTest
    static void nonPaymentPendingPchReasonFieldAppears() {
        Account acc = RI_TestUtility.createAccount('NP Reason Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        insert policy;

        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Status__c = 'Finished',
            VRNA__Is_Pushed__c = true,
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Cancellation_Reason__c = 'Non-Payment'
        );

        Test.startTest();
        String ids = RI_CancellationPipelineSpotlightPred.buildNonPaymentPendingPolicyIds();
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND Id IN (' + ids + ')'
        );
        System.assert(!results.isEmpty(), 'Policy with Non-Payment reason on most recent PCH SHOULD appear');
    }

    @IsTest
    static void nonPaymentPendingPchDescriptionKeywordAppears() {
        Account acc = RI_TestUtility.createAccount('NP Desc Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        insert policy;

        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Status__c = 'Finished',
            VRNA__Is_Pushed__c = true,
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Description__c = 'Cancelled due to NON Payments from insured'
        );

        Test.startTest();
        String ids = RI_CancellationPipelineSpotlightPred.buildNonPaymentPendingPolicyIds();
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND Id IN (' + ids + ')'
        );
        System.assert(!results.isEmpty(), 'Policy with non-payment keyword in description SHOULD appear');
    }

    @IsTest
    static void nonPaymentPendingPchNewerNonMatchingExcludes() {
        Account acc = RI_TestUtility.createAccount('NP Newer Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        insert policy;

        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Status__c = 'Finished',
            VRNA__Is_Pushed__c = true,
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Cancellation_Reason__c = 'Non-Payment'
        );

        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Status__c = 'Finished',
            VRNA__Is_Pushed__c = true,
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Cancellation_Reason__c = 'Underwriting Reasons'
        );

        Test.startTest();
        String ids = RI_CancellationPipelineSpotlightPred.buildNonPaymentPendingPolicyIds();
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND Id IN (' + ids + ')'
        );
        System.assert(results.isEmpty(), 'Policy whose most recent PCH is NOT Non-Payment should NOT appear');
    }

    @IsTest
    static void nonPaymentPendingPchWrongStatusExcluded() {
        Account acc = RI_TestUtility.createAccount('NP Wrong Status Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Cancelled', false);
        insert policy;

        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Status__c = 'Finished',
            VRNA__Is_Pushed__c = true,
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Cancellation_Reason__c = 'Non-Payment'
        );

        Test.startTest();
        String ids = RI_CancellationPipelineSpotlightPred.buildNonPaymentPendingPolicyIds();
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND Id IN (' + ids + ')'
        );
        System.assert(results.isEmpty(), 'Policy NOT in Pending Cancellation should NOT appear');
    }

    @IsTest
    static void nonPaymentPendingPchNotFinishedExcluded() {
        Account acc = RI_TestUtility.createAccount('NP Not Finished Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        insert policy;

        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Status__c = 'Started',
            VRNA__Is_Pushed__c = true,
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Cancellation_Reason__c = 'Non-Payment'
        );

        Test.startTest();
        String ids = RI_CancellationPipelineSpotlightPred.buildNonPaymentPendingPolicyIds();
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND Id IN (' + ids + ')'
        );
        System.assert(results.isEmpty(), 'PCH with Status != Finished should NOT appear');
    }

    @IsTest
    static void lostForPrice30DaysMatchAppears() {
        Account acc = RI_TestUtility.createAccount('Price Match Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Cancelled', false);
        policy.Lost_Reason__c = 'Price';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-15);
        insert policy;

        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_Lost_For_Price_30'));
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Cancelled policy with Price lost reason within 30 days SHOULD appear');
    }

    @IsTest
    static void lostForPrice30DaysWrongLostReasonExcluded() {
        Account acc = RI_TestUtility.createAccount('Wrong Reason Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Cancelled', false);
        policy.Lost_Reason__c = 'Other';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-15);
        insert policy;

        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_Lost_For_Price_30'));
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Policy with Lost_Reason != Price SHOULD NOT appear');
    }

    @IsTest
    static void lostForPrice30DaysPendingCancellationMatchAppears() {
        Account acc = RI_TestUtility.createAccount('Pending Cancel Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        policy.Lost_Reason__c = 'Price';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-15);
        insert policy;

        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_Lost_For_Price_30'));
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(
            !results.isEmpty(),
            'Pending Cancellation policy with Price lost reason within 30 days SHOULD appear'
        );
    }

    @IsTest
    static void lostForPrice30DaysOlderThan30DaysExcluded() {
        Account acc = RI_TestUtility.createAccount('Old Cancellation Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Cancelled', false);
        policy.Lost_Reason__c = 'Price';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-31);
        insert policy;

        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_Lost_For_Price_30'));
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Policy cancelled 31 days ago SHOULD NOT appear');
    }

    // ---------- nonPaymentSaveable description-match coverage ----------

    private static VRNA__Policy__c insertSavableNonPaymentSetup(String description) {
        Account acc = RI_TestUtility.createAccount('Saveable NP Desc Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        insert policy;

        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Description__c = description
        );

        // PCH-insert triggers may flip policy status; re-stamp to isolate the description-match path.
        // Cancellation date set in-window so the new 60/90-day date filter doesn't exclude the row.
        policy.VRNA__Status__c = 'Pending Cancellation';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-15);
        update policy;
        return policy;
    }

    @IsTest
    static void nonPaymentSaveableSpaceDescriptionMatches() {
        VRNA__Policy__c policy = insertSavableNonPaymentSetup('Non Payment');
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(
            filterKey('Cancellation_Non_Payment_Saveable')
        );
        Test.stopTest();
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Description "Non Payment" SHOULD match');
    }

    @IsTest
    static void nonPaymentSaveableHyphenDescriptionMatches() {
        VRNA__Policy__c policy = insertSavableNonPaymentSetup('Non-Payment of premium');
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(
            filterKey('Cancellation_Non_Payment_Saveable')
        );
        Test.stopTest();
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Description "Non-Payment of premium" SHOULD match');
    }

    @IsTest
    static void nonPaymentSaveablePunctuationDescriptionMatches() {
        VRNA__Policy__c policy = insertSavableNonPaymentSetup('NON.PAYMENT issue');
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(
            filterKey('Cancellation_Non_Payment_Saveable')
        );
        Test.stopTest();
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Description "NON.PAYMENT issue" SHOULD match');
    }

    @IsTest
    static void nonPaymentSaveableNoSeparatorDescriptionMatches() {
        VRNA__Policy__c policy = insertSavableNonPaymentSetup('nonpayment from insured');
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(
            filterKey('Cancellation_Non_Payment_Saveable')
        );
        Test.stopTest();
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Description "nonpayment from insured" SHOULD match');
    }

    @IsTest
    static void nonPaymentSaveableTypoExcluded() {
        VRNA__Policy__c policy = insertSavableNonPaymentSetup('Non Paymnet test');
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(
            filterKey('Cancellation_Non_Payment_Saveable')
        );
        Test.stopTest();
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Typo "Paymnet" should NOT match (documents intentional behavior)');
    }

    @IsTest
    static void nonPaymentSaveableUnrelatedDescriptionExcluded() {
        VRNA__Policy__c policy = insertSavableNonPaymentSetup('Customer cancelled by request');
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(
            filterKey('Cancellation_Non_Payment_Saveable')
        );
        Test.stopTest();
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Unrelated description should NOT match');
    }

    // ---------- uwCancellationNoRemarket description-match coverage ----------

    private static VRNA__Policy__c insertUwCancellationSetup(String description) {
        Account acc = RI_TestUtility.createAccount('UW Desc Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        insert policy;

        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Description__c = description
        );

        // PCH-insert triggers may flip policy status; re-stamp to isolate the description-match path.
        policy.VRNA__Status__c = 'Pending Cancellation';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-15);
        update policy;
        return policy;
    }

    @IsTest
    static void uwCancellationUnderwritingDescriptionMatches() {
        VRNA__Policy__c policy = insertUwCancellationSetup('Underwriting decline');
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_UW_No_Remarket'));
        Test.stopTest();
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Description "Underwriting decline" SHOULD match');
    }

    @IsTest
    static void uwCancellationShortFormDescriptionMatches() {
        VRNA__Policy__c policy = insertUwCancellationSetup('UW review failed');
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_UW_No_Remarket'));
        Test.stopTest();
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Description "UW review failed" SHOULD match');
    }

    @IsTest
    static void uwCancellationUnrelatedDescriptionExcluded() {
        VRNA__Policy__c policy = insertUwCancellationSetup('Customer moved to another state');
        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_UW_No_Remarket'));
        Test.stopTest();
        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Unrelated description should NOT match');
    }

    // ---------- latest-PCH-wins coverage (new policy-first scoped helper) ----------

    @IsTest
    static void nonPaymentSaveableLatestPchWins() {
        Account acc = RI_TestUtility.createAccount('NP Latest PCH Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        insert policy;

        // Older PCH: matches the "non payment" keyword (effective today to satisfy policy-term validation;
        // sequential insert + Id DESC tiebreaker makes the second insert the "latest" for the LIMIT 1 subquery)
        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Description__c = 'Non Payment of premium'
        );

        // Newer PCH: does NOT match — inserted second so it wins the ORDER BY CreatedDate DESC, Id DESC
        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Description__c = 'Customer moved to another state'
        );

        // PCH-insert triggers may flip policy status; re-stamp to isolate the latest-PCH-wins path.
        policy.VRNA__Status__c = 'Pending Cancellation';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-15);
        update policy;

        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(
            filterKey('Cancellation_Non_Payment_Saveable')
        );
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(
            results.isEmpty(),
            'Policy whose LATEST PCH description does not mention non-payment should NOT appear, even if an older PCH did'
        );
    }

    @IsTest
    static void uwCancellationLatestPchWins() {
        Account acc = RI_TestUtility.createAccount('UW Latest PCH Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        insert policy;

        // Older PCH: matches the "underwriting" keyword (effective today to satisfy policy-term validation;
        // sequential insert + Id DESC tiebreaker makes the second insert the "latest" for the LIMIT 1 subquery)
        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Description__c = 'Underwriting decline high risk'
        );

        // Newer PCH: does NOT match — inserted second so it wins the ORDER BY CreatedDate DESC, Id DESC
        insert new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Endorsement_Effective_Date__c = Date.today(),
            VRNA__Description__c = 'BOR change requested'
        );

        policy.VRNA__Status__c = 'Pending Cancellation';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-15);
        update policy;

        Test.startTest();
        String pred = RI_CancellationPipelineSpotlightPred.buildPredicate(filterKey('Cancellation_UW_No_Remarket'));
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(
            results.isEmpty(),
            'Policy whose LATEST PCH description does not mention UW should NOT appear, even if an older PCH did'
        );
    }
}
