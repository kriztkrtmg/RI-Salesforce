/**
 * @description Test class for RI_PolicyUpdateHelper
 * @date 2026-01-22
 */
@IsTest
private class RI_PolicyUpdateHelper_TEST {
    /**
     * @description Test that populateConsentDetails populates the field with default HTML when blank
     */
    @IsTest
    static void testPopulateConsentDetailsWithBlankField() {
        // Create policy in memory with blank Consent_Details__c
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.Consent_Details__c = null;

        Test.startTest();
        RI_PolicyUpdateHelper.populateConsentDetails(new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        System.assertEquals(
            RI_PolicyUpdateHelper.DEFAULT_CONSENT_DETAILS,
            policy.Consent_Details__c,
            'Consent_Details__c should be populated with default HTML content when blank'
        );
    }

    /**
     * @description Test that populateConsentDetails does not overwrite existing value
     */
    @IsTest
    static void testPopulateConsentDetailsDoesNotOverwriteExistingValue() {
        // Create policy in memory with existing Consent_Details__c value
        VRNA__Policy__c policy = new VRNA__Policy__c();
        String existingValue = '<p>Custom consent details already provided</p>';
        policy.Consent_Details__c = existingValue;

        Test.startTest();
        RI_PolicyUpdateHelper.populateConsentDetails(new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        System.assertEquals(
            existingValue,
            policy.Consent_Details__c,
            'Consent_Details__c should not be overwritten if it already has a value'
        );
    }

    /**
     * @description Test that populateConsentDetails handles empty string
     */
    @IsTest
    static void testPopulateConsentDetailsWithEmptyString() {
        // Create policy in memory with empty Consent_Details__c
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.Consent_Details__c = '';

        Test.startTest();
        RI_PolicyUpdateHelper.populateConsentDetails(new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        System.assertEquals(
            RI_PolicyUpdateHelper.DEFAULT_CONSENT_DETAILS,
            policy.Consent_Details__c,
            'Consent_Details__c should be populated with default HTML content when empty string'
        );
    }

    /**
     * @description Test that populateConsentDetails handles null list
     */
    @IsTest
    static void testPopulateConsentDetailsWithNullList() {
        Test.startTest();
        RI_PolicyUpdateHelper.populateConsentDetails(null);
        Test.stopTest();

        // Should not throw an exception
        System.assert(true, 'Method should handle null list without throwing exception');
    }

    /**
     * @description Test that clearLostDateOnPriorPolicyForWritten clears Lost_Date__c on prior policy
     * when current policy record type changes to Written
     */
    @IsTest
    static void testClearLostDateOnPriorPolicyWhenRecordTypeChangesToWritten() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create prior policy with Lost_Date__c set
        VRNA__Policy__c priorPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false);
        priorPolicy.Lost_Date__c = Date.today().addDays(-30);
        insert priorPolicy;

        // Create current policy with Remarket record type linked to prior
        VRNA__Policy__c currentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'New', false);
        currentPolicy.RecordTypeId = RI_TestUtility.POLICY_REMARKET;
        currentPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
        insert currentPolicy;

        // Simulate record type change to Written
        Id writtenRtId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL);
        VRNA__Policy__c oldVersion = currentPolicy.clone(true, true, false, false);

        currentPolicy.RecordTypeId = writtenRtId;
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ currentPolicy.Id => oldVersion };

        Test.startTest();
        RI_PolicyUpdateHelper.clearLostDateOnPriorPolicyForWritten(new List<VRNA__Policy__c>{ currentPolicy }, oldMap);
        Test.stopTest();

        VRNA__Policy__c updatedPrior = [SELECT Lost_Date__c FROM VRNA__Policy__c WHERE Id = :priorPolicy.Id];
        System.assertEquals(null, updatedPrior.Lost_Date__c, 'Lost_Date__c should be cleared on the prior policy');
    }

    /**
     * @description Test that clearLostDateOnPriorPolicyForWritten does nothing when record type did not change
     */
    @IsTest
    static void testClearLostDateOnPriorPolicyNoChangeWhenRecordTypeSame() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c priorPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false);
        priorPolicy.Lost_Date__c = Date.today().addDays(-30);
        insert priorPolicy;

        Id writtenRtId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL);
        VRNA__Policy__c currentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'New', false);
        currentPolicy.RecordTypeId = writtenRtId;
        currentPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
        insert currentPolicy;

        // No record type change - old and new are the same Written RT
        VRNA__Policy__c oldVersion = currentPolicy.clone(true, true, false, false);
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ currentPolicy.Id => oldVersion };

        Test.startTest();
        RI_PolicyUpdateHelper.clearLostDateOnPriorPolicyForWritten(new List<VRNA__Policy__c>{ currentPolicy }, oldMap);
        Test.stopTest();

        VRNA__Policy__c updatedPrior = [SELECT Lost_Date__c FROM VRNA__Policy__c WHERE Id = :priorPolicy.Id];
        System.assertNotEquals(
            null,
            updatedPrior.Lost_Date__c,
            'Lost_Date__c should remain unchanged when record type did not change'
        );
    }

    /**
     * @description Test that clearLostDateOnPriorPolicyForWritten handles null inputs gracefully
     */
    @IsTest
    static void testClearLostDateOnPriorPolicyWithNullInputs() {
        Test.startTest();
        RI_PolicyUpdateHelper.clearLostDateOnPriorPolicyForWritten(null, null);
        RI_PolicyUpdateHelper.clearLostDateOnPriorPolicyForWritten(new List<VRNA__Policy__c>(), null);
        Test.stopTest();

        System.assert(true, 'Method should handle null/empty inputs without throwing exception');
    }

    /**
     * @description Test that Lost_Date__c remains null when a Prospective (never-sold) policy
     * is marked as Lost without winback (status changes to Not Written (Not Sold))
     */
    @IsTest
    static void testLostDateNullForProspectivePolicyMarkedAsLost() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(365);
        insert policy;

        Test.startTest();
        policy.VRNA__Status__c = 'Not Written (Not Sold)';
        update policy;
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [
            SELECT Lost_Date__c, VRNA__Expiration_Date__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals(
            null,
            updatedPolicy.Lost_Date__c,
            'Lost_Date__c should remain null for a Prospective policy marked as Lost'
        );
    }

    /**
     * @description Test that Lost_Date__c is cleared on the original cancelled policy
     * when the superseding remarket shell is marked as NWNS
     */
    @IsTest
    static void testClearLostDateOnOriginalPolicyWhenShellMarkedNWNS() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c originalPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Cancelled', false);
        originalPolicy.VRNA__Cancellation_Date__c = Date.today().addDays(-30);
        originalPolicy.Lost_Date__c = Date.today().addDays(-30);
        insert originalPolicy;

        VRNA__Policy__c shell = RI_TestUtility.createPolicy(testAccount.Id, 'Renewal Prep', false);
        shell.RecordTypeId = RI_TestUtility.POLICY_REMARKET;
        insert shell;

        originalPolicy.VRNA__Superseded_By__c = shell.Id;
        update originalPolicy;

        VRNA__Policy__c oldShell = shell.clone(true, true, false, false);
        shell.VRNA__Status__c = 'Not Written (Not Sold)';
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ shell.Id => oldShell };

        Test.startTest();
        RI_PolicyUpdateHelper.clearLostDateOnCancelledPolicyForNWNS(new List<VRNA__Policy__c>{ shell }, oldMap);
        Test.stopTest();

        VRNA__Policy__c updatedOriginal = [SELECT Lost_Date__c FROM VRNA__Policy__c WHERE Id = :originalPolicy.Id];
        System.assertEquals(
            null,
            updatedOriginal.Lost_Date__c,
            'Lost_Date__c should be cleared on original cancelled policy when shell is marked NWNS'
        );
    }

    /**
     * @description Test that Lost_Date__c remains unchanged on the original policy
     * when the shell status changes to something other than NWNS
     */
    @IsTest
    static void testLostDateUnchangedWhenShellStatusNotNWNS() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c originalPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Cancelled', false);
        originalPolicy.VRNA__Cancellation_Date__c = Date.today().addDays(-30);
        originalPolicy.Lost_Date__c = Date.today().addDays(-30);
        insert originalPolicy;

        VRNA__Policy__c shell = RI_TestUtility.createPolicy(testAccount.Id, 'Renewal Prep', false);
        shell.RecordTypeId = RI_TestUtility.POLICY_REMARKET;
        insert shell;

        originalPolicy.VRNA__Superseded_By__c = shell.Id;
        update originalPolicy;

        VRNA__Policy__c oldShell = shell.clone(true, true, false, false);
        shell.VRNA__Status__c = 'Pending';
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ shell.Id => oldShell };

        Test.startTest();
        RI_PolicyUpdateHelper.clearLostDateOnCancelledPolicyForNWNS(new List<VRNA__Policy__c>{ shell }, oldMap);
        Test.stopTest();

        VRNA__Policy__c updatedOriginal = [SELECT Lost_Date__c FROM VRNA__Policy__c WHERE Id = :originalPolicy.Id];
        System.assertNotEquals(
            null,
            updatedOriginal.Lost_Date__c,
            'Lost_Date__c should remain unchanged when shell is not marked NWNS'
        );
    }

    /**
     * @description Test that clearLostDateOnCancelledPolicyForNWNS handles null inputs gracefully
     */
    @IsTest
    static void testClearLostDateOnOriginalPolicyNWNSWithNullInputs() {
        Test.startTest();
        RI_PolicyUpdateHelper.clearLostDateOnCancelledPolicyForNWNS(null, null);
        RI_PolicyUpdateHelper.clearLostDateOnCancelledPolicyForNWNS(new List<VRNA__Policy__c>(), null);
        Test.stopTest();

        System.assert(true, 'Method should handle null/empty inputs without throwing exception');
    }

    /**
     * @description Test that Lost_Date__c is restored on the original cancelled policy
     * when the superseding shell transitions back to Pre-Qualification.
     * Mirrors the NWNS clear scenario in reverse.
     */
    @IsTest
    static void testRestoreLostDateOnOriginalPolicyWhenShellBackToPreQualification() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Date cancellationDate = Date.today().addDays(-30);
        VRNA__Policy__c originalPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Cancelled', false);
        originalPolicy.VRNA__Cancellation_Date__c = cancellationDate;
        // Simulate the state after NWNS cleared the Lost_Date__c
        originalPolicy.Lost_Date__c = null;
        insert originalPolicy;

        VRNA__Policy__c shell = RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false);
        shell.RecordTypeId = RI_TestUtility.POLICY_REMARKET;
        insert shell;

        originalPolicy.VRNA__Superseded_By__c = shell.Id;
        update originalPolicy;

        VRNA__Policy__c oldShell = shell.clone(true, true, false, false);
        shell.VRNA__Status__c = 'Pre-Qualification';
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ shell.Id => oldShell };

        Test.startTest();
        RI_PolicyUpdateHelper.restoreLostDateOnCancelledPolicyWhenShellLeavesNWNS(
            new List<VRNA__Policy__c>{ shell },
            oldMap
        );
        Test.stopTest();

        VRNA__Policy__c updatedOriginal = [SELECT Lost_Date__c FROM VRNA__Policy__c WHERE Id = :originalPolicy.Id];
        System.assertEquals(
            cancellationDate,
            updatedOriginal.Lost_Date__c,
            'Lost_Date__c should be restored to Cancellation_Date__c when shell transitions to Pre-Qualification'
        );
    }

    /**
     * @description Test that Lost_Date__c is NOT overwritten when the original policy already
     * has a non-null Lost_Date__c (preserves manual/pre-existing values).
     */
    @IsTest
    static void testRestoreLostDateNoOpWhenLostDateAlreadySet() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Date existingLostDate = Date.today().addDays(-10);
        VRNA__Policy__c originalPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Cancelled', false);
        originalPolicy.VRNA__Cancellation_Date__c = Date.today().addDays(-30);
        originalPolicy.Lost_Date__c = existingLostDate;
        insert originalPolicy;

        VRNA__Policy__c shell = RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false);
        shell.RecordTypeId = RI_TestUtility.POLICY_REMARKET;
        insert shell;

        originalPolicy.VRNA__Superseded_By__c = shell.Id;
        update originalPolicy;

        VRNA__Policy__c oldShell = shell.clone(true, true, false, false);
        shell.VRNA__Status__c = 'Pre-Qualification';
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ shell.Id => oldShell };

        Test.startTest();
        RI_PolicyUpdateHelper.restoreLostDateOnCancelledPolicyWhenShellLeavesNWNS(
            new List<VRNA__Policy__c>{ shell },
            oldMap
        );
        Test.stopTest();

        VRNA__Policy__c updatedOriginal = [SELECT Lost_Date__c FROM VRNA__Policy__c WHERE Id = :originalPolicy.Id];
        System.assertEquals(
            existingLostDate,
            updatedOriginal.Lost_Date__c,
            'Lost_Date__c should be preserved unchanged when already populated'
        );
    }

    /**
     * @description Test that restoreLostDateOnCancelledPolicyWhenShellLeavesNWNS handles null inputs gracefully
     */
    @IsTest
    static void testRestoreLostDateOnOriginalPolicyPreQualWithNullInputs() {
        Test.startTest();
        RI_PolicyUpdateHelper.restoreLostDateOnCancelledPolicyWhenShellLeavesNWNS(null, null);
        RI_PolicyUpdateHelper.restoreLostDateOnCancelledPolicyWhenShellLeavesNWNS(new List<VRNA__Policy__c>(), null);
        Test.stopTest();

        System.assert(true, 'Method should handle null/empty inputs without throwing exception');
    }

    /**
     * @description Test that Lost_Date__c is NOT restored when the superseding shell is
     * a non-Remarket record type — the rule is Remarket-specific.
     */
    @IsTest
    static void testRestoreLostDateNoOpForNonRemarketRecordType() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c originalPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Cancelled', false);
        originalPolicy.VRNA__Cancellation_Date__c = Date.today().addDays(-30);
        originalPolicy.Lost_Date__c = null;
        insert originalPolicy;

        VRNA__Policy__c shell = RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false);
        shell.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
        insert shell;

        originalPolicy.VRNA__Superseded_By__c = shell.Id;
        update originalPolicy;

        VRNA__Policy__c oldShell = shell.clone(true, true, false, false);
        shell.VRNA__Status__c = 'Pre-Qualification';
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ shell.Id => oldShell };

        Test.startTest();
        RI_PolicyUpdateHelper.restoreLostDateOnCancelledPolicyWhenShellLeavesNWNS(
            new List<VRNA__Policy__c>{ shell },
            oldMap
        );
        Test.stopTest();

        VRNA__Policy__c updatedOriginal = [SELECT Lost_Date__c FROM VRNA__Policy__c WHERE Id = :originalPolicy.Id];
        System.assertEquals(
            null,
            updatedOriginal.Lost_Date__c,
            'Lost_Date__c should NOT be restored when shell record type is not Remarket'
        );
    }

    /**
     * @description Test that Lost_Date__c is restored when the shell transitions from NWNS
     * to any non-NWNS status (e.g. 'Pending'), not just Pre-Qualification.
     */
    @IsTest
    static void testRestoreLostDateWhenShellLeavesNWNSToPending() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Date cancellationDate = Date.today().addDays(-45);
        VRNA__Policy__c originalPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Cancelled', false);
        originalPolicy.VRNA__Cancellation_Date__c = cancellationDate;
        originalPolicy.Lost_Date__c = null;
        insert originalPolicy;

        VRNA__Policy__c shell = RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false);
        shell.RecordTypeId = RI_TestUtility.POLICY_REMARKET;
        insert shell;

        originalPolicy.VRNA__Superseded_By__c = shell.Id;
        update originalPolicy;

        VRNA__Policy__c oldShell = shell.clone(true, true, false, false);
        shell.VRNA__Status__c = 'Pending';
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ shell.Id => oldShell };

        Test.startTest();
        RI_PolicyUpdateHelper.restoreLostDateOnCancelledPolicyWhenShellLeavesNWNS(
            new List<VRNA__Policy__c>{ shell },
            oldMap
        );
        Test.stopTest();

        VRNA__Policy__c updatedOriginal = [SELECT Lost_Date__c FROM VRNA__Policy__c WHERE Id = :originalPolicy.Id];
        System.assertEquals(
            cancellationDate,
            updatedOriginal.Lost_Date__c,
            'Lost_Date__c should be restored when shell transitions from NWNS to any non-NWNS status'
        );
    }

    /**
     * @description NB Flat Cancelled (no Prior Expired Policy) should NOT have Lost_Date__c populated.
     */
    @IsTest
    static void testFlatCancelledNBWithoutPriorClearsLostDate() {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Status__c = 'Flat Cancelled';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-5);
        policy.VRNA__Prior_Expired_Policy__c = null;

        Test.startTest();
        RI_PolicyUpdateHelper.updatePolicyLostDate(new List<VRNA__Policy__c>{ policy }, null);
        Test.stopTest();

        System.assertEquals(
            null,
            policy.Lost_Date__c,
            'NB Flat Cancelled (no Prior Expired Policy) should have null Lost_Date__c'
        );
    }

    /**
     * @description Renewal Flat Cancelled (has Prior Expired Policy) should keep existing behavior —
     * Lost_Date__c populated with Cancellation Date.
     */
    @IsTest
    static void testFlatCancelledRenewalWithPriorPopulatesLostDate() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c priorPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Expired', false);
        insert priorPolicy;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Status__c = 'Flat Cancelled';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-5);
        policy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;

        Test.startTest();
        RI_PolicyUpdateHelper.updatePolicyLostDate(new List<VRNA__Policy__c>{ policy }, null);
        Test.stopTest();

        System.assertEquals(
            policy.VRNA__Cancellation_Date__c,
            policy.Lost_Date__c,
            'Renewal Flat Cancelled should retain Lost_Date__c = Cancellation_Date'
        );
    }

    /**
     * @description Regression: plain Cancelled (not Flat) for NB should still populate Lost_Date__c.
     */
    @IsTest
    static void testCancelledNBWithoutPriorPopulatesLostDate() {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Status__c = 'Cancelled';
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-5);
        policy.VRNA__Prior_Expired_Policy__c = null;

        Test.startTest();
        RI_PolicyUpdateHelper.updatePolicyLostDate(new List<VRNA__Policy__c>{ policy }, null);
        Test.stopTest();

        System.assertEquals(
            policy.VRNA__Cancellation_Date__c,
            policy.Lost_Date__c,
            'NB Cancelled (non-Flat) should still populate Lost_Date__c with Cancellation Date'
        );
    }

    /**
     * @description Bug #22: stamps Date_Moved_To_Quoting__c when status is 'Quoting' on insert.
     */
    @IsTest
    static void testUpdateMovedToDates_StampOnInsert_Quoting() {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Status__c = 'Quoting';

        Test.startTest();
        RI_PolicyUpdateHelper.updateMovedToDates(new List<VRNA__Policy__c>{ policy }, null);
        Test.stopTest();

        System.assertEquals(
            Date.today(),
            policy.Date_Moved_To_Quoting__c,
            'Date_Moved_To_Quoting__c should be stamped to today on insert with status Quoting'
        );
        System.assertEquals(null, policy.Date_Moved_To_Pending__c, 'Date_Moved_To_Pending__c should remain null');
    }

    /**
     * @description Bug #22: stamps Date_Moved_To_Pending__c when status is 'Pending' on insert.
     */
    @IsTest
    static void testUpdateMovedToDates_StampOnInsert_Pending() {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Status__c = 'Pending';

        Test.startTest();
        RI_PolicyUpdateHelper.updateMovedToDates(new List<VRNA__Policy__c>{ policy }, null);
        Test.stopTest();

        System.assertEquals(Date.today(), policy.Date_Moved_To_Pending__c, 'Pending field should be stamped');
        System.assertEquals(null, policy.Date_Moved_To_Quoting__c, 'Quoting field should stay null');
    }

    /**
     * @description Bug #22: does NOT stamp either field when status is something else on insert.
     */
    @IsTest
    static void testUpdateMovedToDates_StampOnInsert_OtherStatus() {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Status__c = 'New';

        Test.startTest();
        RI_PolicyUpdateHelper.updateMovedToDates(new List<VRNA__Policy__c>{ policy }, null);
        Test.stopTest();

        System.assertEquals(null, policy.Date_Moved_To_Quoting__c, 'Quoting field should stay null');
        System.assertEquals(null, policy.Date_Moved_To_Pending__c, 'Pending field should stay null');
    }

    /**
     * @description Bug #22: stamps Quoting field on a real transition (old != new, new = Quoting).
     */
    @IsTest
    static void testUpdateMovedToDates_TransitionToQuoting() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        insert policy;

        VRNA__Policy__c oldP = policy.clone(true, true, false, false);
        policy.VRNA__Status__c = 'Quoting';
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ policy.Id => oldP };

        Test.startTest();
        RI_PolicyUpdateHelper.updateMovedToDates(new List<VRNA__Policy__c>{ policy }, oldMap);
        Test.stopTest();

        System.assertEquals(
            Date.today(),
            policy.Date_Moved_To_Quoting__c,
            'Should stamp on transition Pre-Qualification -> Quoting'
        );
    }

    /**
     * @description Bug #22: does NOT touch the field when status didn't actually change (Quoting -> Quoting).
     */
    @IsTest
    static void testUpdateMovedToDates_NoTransition_SameStatus() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Date yesterday = Date.today().addDays(-1);
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Quoting', false);
        policy.Date_Moved_To_Quoting__c = yesterday;
        insert policy;

        VRNA__Policy__c oldP = policy.clone(true, true, false, false);
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ policy.Id => oldP };

        Test.startTest();
        RI_PolicyUpdateHelper.updateMovedToDates(new List<VRNA__Policy__c>{ policy }, oldMap);
        Test.stopTest();

        System.assertEquals(yesterday, policy.Date_Moved_To_Quoting__c, 'Field should be untouched when no transition');
    }

    /**
     * @description Bug #22: handles a mixed batch (one transition to Quoting + one to Pending).
     */
    @IsTest
    static void testUpdateMovedToDates_MixedBatch() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c policyA = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        VRNA__Policy__c policyB = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        insert new List<VRNA__Policy__c>{ policyA, policyB };

        VRNA__Policy__c oldA = policyA.clone(true, true, false, false);
        VRNA__Policy__c oldB = policyB.clone(true, true, false, false);
        policyA.VRNA__Status__c = 'Quoting';
        policyB.VRNA__Status__c = 'Pending';
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ policyA.Id => oldA, policyB.Id => oldB };

        Test.startTest();
        RI_PolicyUpdateHelper.updateMovedToDates(new List<VRNA__Policy__c>{ policyA, policyB }, oldMap);
        Test.stopTest();

        System.assertEquals(Date.today(), policyA.Date_Moved_To_Quoting__c, 'A should be stamped Quoting');
        System.assertEquals(null, policyA.Date_Moved_To_Pending__c, 'A should not be stamped Pending');
        System.assertEquals(Date.today(), policyB.Date_Moved_To_Pending__c, 'B should be stamped Pending');
        System.assertEquals(null, policyB.Date_Moved_To_Quoting__c, 'B should not be stamped Quoting');
    }

    /**
     * @description Bug #22: overwrites Date_Moved_To_Quoting__c when re-entering Quoting.
     */
    @IsTest
    static void testUpdateMovedToDates_OverwriteOnReentry() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Date lastWeek = Date.today().addDays(-7);
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pending', false);
        policy.Date_Moved_To_Quoting__c = lastWeek;
        insert policy;

        VRNA__Policy__c oldP = policy.clone(true, true, false, false);
        policy.VRNA__Status__c = 'Quoting';
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ policy.Id => oldP };

        Test.startTest();
        RI_PolicyUpdateHelper.updateMovedToDates(new List<VRNA__Policy__c>{ policy }, oldMap);
        Test.stopTest();

        System.assertEquals(
            Date.today(),
            policy.Date_Moved_To_Quoting__c,
            'Field should be overwritten to today on re-entry'
        );
    }

    /**
     * @description Bug #22: leaves both fields untouched when status transitions to an untracked value.
     */
    @IsTest
    static void testUpdateMovedToDates_TransitionToUntrackedStatus() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Date prior = Date.today().addDays(-3);
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Quoting', false);
        policy.Date_Moved_To_Quoting__c = prior;
        insert policy;

        VRNA__Policy__c oldP = policy.clone(true, true, false, false);
        policy.VRNA__Status__c = 'Submission to Carrier(s)';
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>{ policy.Id => oldP };

        Test.startTest();
        RI_PolicyUpdateHelper.updateMovedToDates(new List<VRNA__Policy__c>{ policy }, oldMap);
        Test.stopTest();

        System.assertEquals(prior, policy.Date_Moved_To_Quoting__c, 'Quoting field should retain its prior value');
        System.assertEquals(null, policy.Date_Moved_To_Pending__c, 'Pending field should stay null');
    }
}
