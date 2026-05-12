@IsTest
private class RI_RenewalPipelineSpotlightPred_TEST {
    @IsTest
    static void blankKeyReturnsNull() {
        System.assertEquals(null, RI_RenewalPipelineSpotlightPredicate.buildPredicate(null));
        System.assertEquals(null, RI_RenewalPipelineSpotlightPredicate.buildPredicate(''));
    }

    @IsTest
    static void unknownKeyReturnsNull() {
        System.assertEquals(null, RI_RenewalPipelineSpotlightPredicate.buildPredicate('notAValidKey'));
    }

    // ── Fragment shape tests ─────────────────────────────────────────────────

    @IsTest
    static void priceIncreaseNoEndorsementReturnsFragment() {
        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('priceIncreaseNoEndorsement');
        Test.stopTest();

        System.assertNotEquals(null, pred, 'Should return a SOQL fragment');
        System.assert(pred.contains('Renewal_Price_Increase_Pct__c'), 'Fragment should reference Pct field');
        System.assert(pred.contains('> 15'), 'Fragment should compare against threshold');
        System.assert(pred.contains('INCLUDES'), 'Fragment should use INCLUDES operator');
        System.assert(
            pred.contains('No_Endorsement_Or_Claim_This_Term'),
            'Fragment should reference No_Endorsement_Or_Claim_This_Term picklist value'
        );
    }

    @IsTest
    static void priceIncreaseAboveThresholdReturnsFragment() {
        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('priceIncreaseAboveThreshold');
        Test.stopTest();

        System.assertNotEquals(null, pred, 'Should return a SOQL fragment');
        System.assert(pred.contains('Renewal_Price_Increase_Pct__c'), 'Fragment should reference Pct field');
        System.assert(pred.contains('> 15'), 'Fragment should compare against threshold');
    }

    @IsTest
    static void esMortgageManualPayReturnsFragment() {
        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('esMortgageManualPay');
        Test.stopTest();

        System.assertNotEquals(null, pred, 'Should return a SOQL fragment');
        System.assert(pred.contains('Billed_Via_Broker__c'), 'Fragment should reference broker billing');
        System.assert(pred.contains('Mortgagee Pay'), 'Fragment should reference Mortgagee Pay payment type');
        System.assert(pred.contains('Manual'), 'Fragment should reference Manual pay mode');
    }

    // ── Integration tests: priceIncreaseAboveThreshold ──────────────────────

    @IsTest
    static void priceIncreaseAboveThreshold_matchAppears() {
        Account acc = RI_TestUtility.createAccount('Price Increase Match');
        insert acc;

        VRNA__Policy__c prior = RI_TestUtility.createPolicy(acc.Id, 'Expired', false);
        prior.VRNA__Initial_Premium_Amount__c = 100;
        prior.VRNA__Effective_Date__c = Date.today().addDays(-60);
        prior.VRNA__Expiration_Date__c = Date.today().addDays(-30);
        insert prior;

        // (1700 - 100) / 100 = 16 > 15
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Renewal', false);
        policy.VRNA__Initial_Premium_Amount__c = 1700;
        policy.VRNA__Prior_Expired_Policy__c = prior.Id;
        policy.VRNA__Expiration_Date__c = Date.today().addDays(30);
        insert policy;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('priceIncreaseAboveThreshold');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Policy with Renewal_Price_Increase_Pct__c = 16 SHOULD appear');
    }

    @IsTest
    static void priceIncreaseAboveThreshold_belowThresholdExcluded() {
        Account acc = RI_TestUtility.createAccount('Below Threshold');
        insert acc;

        // (1200 - 1200) / 1200 = 0, not > 15
        VRNA__Policy__c prior = RI_TestUtility.createPolicy(acc.Id, 'Expired', false);
        prior.VRNA__Effective_Date__c = Date.today().addDays(-60);
        prior.VRNA__Expiration_Date__c = Date.today().addDays(-30);
        insert prior;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Renewal', false);
        policy.VRNA__Prior_Expired_Policy__c = prior.Id;
        policy.VRNA__Expiration_Date__c = Date.today().addDays(30);
        insert policy;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('priceIncreaseAboveThreshold');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Policy with Renewal_Price_Increase_Pct__c = 0 SHOULD NOT appear');
    }

    // ── Integration tests: priceIncreaseNoEndorsement ───────────────────────

    @IsTest
    static void priceIncreaseNoEndorsement_matchAppears() {
        Account acc = RI_TestUtility.createAccount('No Endorsement Match');
        insert acc;

        VRNA__Policy__c prior = RI_TestUtility.createPolicy(acc.Id, 'Expired', false);
        prior.VRNA__Initial_Premium_Amount__c = 100;
        prior.VRNA__Effective_Date__c = Date.today().addDays(-60);
        prior.VRNA__Expiration_Date__c = Date.today().addDays(-30);
        insert prior;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Renewal', false);
        policy.VRNA__Initial_Premium_Amount__c = 1700;
        policy.VRNA__Prior_Expired_Policy__c = prior.Id;
        policy.Service_Related_Risks__c = 'No_Endorsement_Or_Claim_This_Term';
        policy.VRNA__Expiration_Date__c = Date.today().addDays(30);
        insert policy;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('priceIncreaseNoEndorsement');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'High-increase no-endorsement policy SHOULD appear');
    }

    @IsTest
    static void priceIncreaseNoEndorsement_hasEndorsementExcluded() {
        Account acc = RI_TestUtility.createAccount('Has Endorsement');
        insert acc;

        VRNA__Policy__c prior = RI_TestUtility.createPolicy(acc.Id, 'Expired', false);
        prior.VRNA__Initial_Premium_Amount__c = 100;
        prior.VRNA__Effective_Date__c = Date.today().addDays(-60);
        prior.VRNA__Expiration_Date__c = Date.today().addDays(-30);
        insert prior;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Renewal', false);
        policy.VRNA__Initial_Premium_Amount__c = 1700;
        policy.VRNA__Prior_Expired_Policy__c = prior.Id;
        policy.VRNA__Expiration_Date__c = Date.today().addDays(30);
        insert policy;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('priceIncreaseNoEndorsement');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'High-increase policy WITHOUT no-endorsement value SHOULD NOT appear');
    }

    // ── Integration tests: esMortgageManualPay ───────────────────────────────

    @IsTest
    static void esMortgageManualPay_manualPayMatchAppears() {
        Account acc = RI_TestUtility.createAccount('Manual Pay Match');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Renewal', false);
        policy.Payment_Type__c = 'Mortgagee Pay';
        policy.Pay_Mode__c = 'Manual';
        policy.VRNA__Expiration_Date__c = Date.today().addDays(15);
        insert policy;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('esMortgageManualPay');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Manual pay policy expiring in 15 days SHOULD appear');
    }

    @IsTest
    static void esMortgageManualPay_brokerBilledMatchAppears() {
        Account acc = RI_TestUtility.createAccount('Broker Billed Match');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Renewal', false);
        policy.Billed_Via_Broker__c = true;
        policy.VRNA__Expiration_Date__c = Date.today().addDays(15);
        insert policy;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('esMortgageManualPay');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Broker-billed policy expiring in 15 days SHOULD appear');
    }

    @IsTest
    static void esMortgageManualPay_mortgageePayMatchAppears() {
        Account acc = RI_TestUtility.createAccount('Mortgagee Pay Match');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Renewal', false);
        policy.Payment_Type__c = 'Mortgagee Pay';
        policy.VRNA__Expiration_Date__c = Date.today().addDays(15);
        insert policy;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('esMortgageManualPay');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Mortgagee Pay policy expiring in 15 days SHOULD appear');
    }

    @IsTest
    static void esMortgageManualPay_noQualifyingFieldExcluded() {
        Account acc = RI_TestUtility.createAccount('No Qualifying Field');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Renewal', false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(15);
        insert policy;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('esMortgageManualPay');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Policy with no billing/payment qualifier SHOULD NOT appear');
    }

    @IsTest
    static void esMortgageManualPay_expiresAfter30DaysExcluded() {
        Account acc = RI_TestUtility.createAccount('Expires Too Late');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Renewal', false);
        policy.Billed_Via_Broker__c = true;
        policy.VRNA__Expiration_Date__c = Date.today().addDays(31);
        insert policy;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('esMortgageManualPay');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Policy expiring in 31 days SHOULD NOT appear');
    }

    @IsTest
    static void esMortgageManualPay_alreadyExpiredExcluded() {
        Account acc = RI_TestUtility.createAccount('Already Expired');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Renewal', false);
        policy.Billed_Via_Broker__c = true;
        policy.VRNA__Effective_Date__c = Date.today().addDays(-30);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(-1);
        insert policy;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('esMortgageManualPay');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Already-expired policy SHOULD NOT appear');
    }

    // ── Fragment shape test: uwCancellationNoRemarket ────────────────────────

    @IsTest
    static void uwCancellationNoRemarket_returnsFragment() {
        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('uwCancellationNoRemarket');
        Test.stopTest();

        System.assertNotEquals(null, pred, 'Should return a SOQL fragment');
        System.assert(pred.contains('Superseded_By'), 'Fragment should reference superseding policy');
        System.assert(pred.contains('NOT IN'), 'Fragment should use NOT IN for superseding status check');
    }

    // ── Integration tests: uwCancellationNoRemarket ──────────────────────────

    @IsTest
    static void uwCancellationNoRemarket_uwReasonMatch() {
        Account acc = RI_TestUtility.createAccount('UW Reason Match');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        policy.Cancellation_Notice_Received_Date__c = Date.today();
        insert policy;

        VRNA__Change_Request_Endorsement__c pch = new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Cancellation_Reason__c = 'Underwriting Reasons',
            VRNA__Endorsement_Effective_Date__c = Date.today()
        );
        insert pch;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('uwCancellationNoRemarket');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Policy with UW cancellation reason SHOULD appear');
    }

    @IsTest
    static void uwCancellationNoRemarket_descriptionMatchAppears() {
        Account acc = RI_TestUtility.createAccount('UW Description Match');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        policy.Cancellation_Notice_Received_Date__c = Date.today();
        insert policy;

        VRNA__Change_Request_Endorsement__c pch = new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Description__c = 'UW risk factor identified during review',
            VRNA__Endorsement_Effective_Date__c = Date.today()
        );
        insert pch;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('uwCancellationNoRemarket');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(!results.isEmpty(), 'Policy with UW description in PCH SHOULD appear');
    }

    @IsTest
    static void uwCancellationNoRemarket_supersedingNewExcluded() {
        Account acc = RI_TestUtility.createAccount('Superseding New');
        insert acc;

        VRNA__Policy__c superseding = RI_TestUtility.createPolicy(acc.Id, 'New', false);
        insert superseding;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        policy.Cancellation_Notice_Received_Date__c = Date.today();
        policy.VRNA__Superseded_By__c = superseding.Id;
        insert policy;

        VRNA__Change_Request_Endorsement__c pch = new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Cancellation_Reason__c = 'Underwriting Reasons',
            VRNA__Endorsement_Effective_Date__c = Date.today()
        );
        insert pch;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('uwCancellationNoRemarket');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Policy with superseding status New SHOULD NOT appear');
    }

    @IsTest
    static void uwCancellationNoRemarket_supersedingRenewalExcluded() {
        Account acc = RI_TestUtility.createAccount('Superseding Renewal');
        insert acc;

        VRNA__Policy__c superseding = RI_TestUtility.createPolicy(acc.Id, 'Renewal', false);
        insert superseding;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        policy.Cancellation_Notice_Received_Date__c = Date.today();
        policy.VRNA__Superseded_By__c = superseding.Id;
        insert policy;

        VRNA__Change_Request_Endorsement__c pch = new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Type__c = 'Cancellation',
            VRNA__Cancellation_Reason__c = 'Underwriting Reasons',
            VRNA__Endorsement_Effective_Date__c = Date.today()
        );
        insert pch;

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('uwCancellationNoRemarket');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Policy with superseding status Renewal SHOULD NOT appear');
    }

    @IsTest
    static void uwCancellationNoRemarket_noCancellationPchExcluded() {
        Account acc = RI_TestUtility.createAccount('No Cancellation PCH');
        insert acc;

        // Policy with a notice date in the window but no Cancellation PCH — no UW reason to match
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pending Cancellation', false);
        policy.Cancellation_Notice_Received_Date__c = Date.today();
        insert policy;
        // No PCH inserted

        Test.startTest();
        String pred = RI_RenewalPipelineSpotlightPredicate.buildPredicate('uwCancellationNoRemarket');
        Test.stopTest();

        List<VRNA__Policy__c> results = Database.query(
            'SELECT Id FROM VRNA__Policy__c WHERE Id = \'' + policy.Id + '\' AND ' + pred
        );
        System.assert(results.isEmpty(), 'Policy with no Cancellation PCH SHOULD NOT appear');
    }
}
