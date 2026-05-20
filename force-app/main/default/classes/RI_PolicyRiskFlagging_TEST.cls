@isTest
public with sharing class RI_PolicyRiskFlagging_TEST {
    // Record type constants
    @TestVisible
    static final Id POLICY_PROSPECTIVE_PL = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_PL')
        .getRecordTypeId();

    @TestVisible
    static final Id POLICY_REMARKET_PL = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Remarket_PL')
        .getRecordTypeId();

    // Common test setup variables
    private static User testUser;
    private static Account billingCompany;
    private static Account testAccount;

    /**
     * @description Create basic test setup for all tests
     */
    private static void setupTestData() {
        testUser = RI_TestUtility.createAdminUser();
        testUser.VRNA__Account_Manager__c = true;
        update testUser;

        System.runAs(testUser) {
            // Create billing format, bank account, and ledger
            AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
            insert billingFormat;

            AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
            insert bank;

            AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
            ledger.Name = 'Renegade Insurance LLC';
            insert ledger;

            // Create accounts
            billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
            insert billingCompany;

            testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.Agency__c = 'Renegade Insurance LLC';
            testAccount.Branch__c = 'Platform';
            testAccount.VRNA__Email__c = 'test@example.com'; // Add contact info to prevent Missing_Contact_Information flag
            testAccount.Phone = '555-123-4567'; // Add contact info to prevent Missing_Contact_Information flag
            insert testAccount;
        }
    }

    /**
     * @description Creates and returns a policy with standard fields populated
     * @param policyType Policy type
     * @param recordTypeId Record type ID
     * @return Policy with standard fields populated
     */
    private static VRNA__Policy__c createStandardPolicy(String policyType, Id recordTypeId) {
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy.RecordTypeId = recordTypeId;
        policy.VRNA__Status__c = recordTypeId == POLICY_PROSPECTIVE_PL ? 'Pre-Qualification' : 'Proposal';
        policy.VRNA__Effective_Date__c = Date.today();
        policy.VRNA__Expiration_Date__c = Date.today().addDays(30);
        policy.Policy_Term__c = 'Other';
        policy.VRNA__Policy_Type__c = policyType;
        policy.VRNA__Account_Manager__c = testUser.Id;
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Department__c = 'Personal';
        policy.VRNA__House__c = true;
        policy.VRNA__Issuing_Carrier__c = billingCompany.Id;
        policy.VRNA__Address_1__c = '655 Unisia Drive';
        policy.VRNA__City__c = 'Monroe';
        policy.VRNA__Postal_Code__c = '30655';
        policy.VRNA__State_txt__c = 'GA';
        policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        policy.CCV_Policy__c = false; // Ensure it's not excluded from batch processing
        return policy;
    }

    /**
     * @description Updates a policy to Written status with standard fields
     * @param policy Policy to update
     * @param premiumAmount Premium amount
     */
    private static void updateToWrittenPolicy(VRNA__Policy__c policy, Decimal premiumAmount) {
        policy.VRNA__Target_Premium__c = premiumAmount;
        policy.VRNA__Annualized_Premium__c = premiumAmount;
        policy.VRNA__Initial_Premium_Amount__c = premiumAmount;
        policy.Payment_Related_Risk__c = null;
        policy.RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL);
        policy.Approval_Status__c = 'Submitted';
        policy.VRNA__Status__c = 'New';
        policy.Date_Bound__c = Date.today();
        policy.VRNA__Agency_Code__c = 'AGC123';
        policy.VRNA__Policy_Number__c = policy.VRNA__Policy_Type__c.substring(0, 4).toUpperCase() + '123';
        policy.VRNA__Billing_Company__c = billingCompany.Id;
        policy.VRNA__Billing_Type__c = 'Agency';
        policy.Payment_Type__c = 'ACH / EFT';
    }

    /**
     * @description Creates proposed carrier for a policy
     * @param policyId Policy ID
     * @return Proposed carrier
     */
    private static Proposed_Carrier__c createWonProposedCarrier(Id policyId) {
        Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(billingCompany.Id, policyId);
        proposedCarrier.Status__c = 'Won';
        return proposedCarrier;
    }

    @IsTest
    static void testSchedulerWithEmptyPolicyList() {
        User user = RI_TestUtility.createAdminUser();

        System.runAs(user) {
            // Test that scheduler handles empty policy list gracefully
            Test.startTest();

            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            System.assert(true, 'Scheduler executed without errors for empty input.');
        }
    }

    @IsTest
    static void testSchedulerWithBasicPolicy() {
        setupTestData();

        System.runAs(testUser) {
            // Create a basic policy
            VRNA__Policy__c testPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            testPolicy.VRNA__Target_Premium__c = 1000;
            testPolicy.VRNA__Annualized_Premium__c = 1000;
            testPolicy.VRNA__Initial_Premium_Amount__c = 1000;
            insert testPolicy;

            Test.startTest();

            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify the policy was processed
            VRNA__Policy__c refreshedPolicy = [
                SELECT
                    Id,
                    Risk_Category__c,
                    Carrier_Related_Risk__c,
                    Claims_Related_Risk__c,
                    Coverage_Related_Risk__c,
                    Engagement_Related_Risk__c,
                    Payment_Related_Risk__c,
                    People_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
                LIMIT 1
            ];

            System.assertNotEquals(
                null,
                refreshedPolicy.Risk_Category__c,
                'Risk category should be set after batch processing.'
            );
        }
    }

    @IsTest
    static void testPaymentRelatedRiskFlagging() {
        setupTestData();

        System.runAs(testUser) {
            // Create prior policy
            VRNA__Policy__c priorPolicy = createStandardPolicy('Personal Package', POLICY_PROSPECTIVE_PL);
            priorPolicy.VRNA__Package_Type__c = 'Package Parent'; // Prevent Monoline_Policy flag
            insert priorPolicy;

            VRNA__Policy__c childPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            childPolicy.VRNA__Policy_Type__c = 'Earthquake';
            childPolicy.VRNA__Package_Type__c = 'Package LOB';
            childPolicy.VRNA__LOBs_Parent_Policy__c = priorPolicy.Id;

            insert childPolicy;

            updateToWrittenPolicy(priorPolicy, 1000);
            update priorPolicy;

            // Create renewal policy with premium increase
            VRNA__Policy__c renewalPolicy = createStandardPolicy('Personal Package', POLICY_REMARKET_PL);
            renewalPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
            renewalPolicy.VRNA__Target_Premium__c = 1200;
            renewalPolicy.VRNA__Annualized_Premium__c = 1200;
            renewalPolicy.VRNA__Initial_Premium_Amount__c = 1200; // 20% increase
            renewalPolicy.VRNA__Package_Type__c = 'Package Parent'; // Prevent Monoline_Policy flag
            insert renewalPolicy;

            // Seed a recent Task on the account so No_Recent_Contact flag is not set
            insert new Task(WhatId = testAccount.Id, Subject = 'Recent contact', Status = 'Completed');

            Test.startTest();

            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify payment-related risk flags
            VRNA__Policy__c refreshedRenewalPolicy = [
                SELECT Id, Payment_Related_Risk__c, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :renewalPolicy.Id
                LIMIT 1
            ];

            // Add null check before calling contains()
            System.assert(
                refreshedRenewalPolicy.Payment_Related_Risk__c != null &&
                refreshedRenewalPolicy.Payment_Related_Risk__c.contains('Premium_Increase_15_to_24'),
                'Payment risk flag should be set for 15-24% premium increase.'
            );
            System.assert(
                refreshedRenewalPolicy.Payment_Related_Risk__c != null &&
                refreshedRenewalPolicy.Payment_Related_Risk__c.contains('Premium_Increase_Without_Endorsement'),
                'Payment risk flag should be set for premium increase without endorsement.'
            );
            System.assertEquals(
                'Moderate',
                refreshedRenewalPolicy.Risk_Category__c,
                'Risk category should be Moderate for 15-24% increase.'
            );
        }
    }

    @IsTest
    static void testPaymentRelatedRiskFlaggingWithEndorsement() {
        setupTestData();

        System.runAs(testUser) {
            // Create prior policy
            VRNA__Policy__c priorPolicy = createStandardPolicy('Homeowners', POLICY_PROSPECTIVE_PL);
            insert priorPolicy;

            updateToWrittenPolicy(priorPolicy, 1000);
            update priorPolicy;

            // Create renewal policy with premium increase
            VRNA__Policy__c renewalPolicy = createStandardPolicy('Homeowners', POLICY_REMARKET_PL);
            renewalPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id; // Fix: use correct field
            renewalPolicy.VRNA__Target_Premium__c = 1300;
            renewalPolicy.VRNA__Annualized_Premium__c = 1300;
            renewalPolicy.VRNA__Initial_Premium_Amount__c = 1300; // 30% increase
            insert renewalPolicy;

            // Seed a recent Task on the account so No_Recent_Contact flag is not set
            insert new Task(WhatId = testAccount.Id, Subject = 'Recent contact', Status = 'Completed');

            // Create endorsement for the prior policy
            VRNA__Change_Request_Endorsement__c endorsement = new VRNA__Change_Request_Endorsement__c(
                VRNA__Policy__c = priorPolicy.Id,
                VRNA__Type__c = 'Endorsement',
                VRNA__Endorsement_Effective_Date__c = Date.today(),
                VRNA__Description__c = 'Test Endorsement',
                VRNA__Status__c = 'Finished',
                VRNA__Is_Pushed__c = true
            );
            insert endorsement;

            Test.startTest();

            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify payment-related risk flags
            VRNA__Policy__c refreshedRenewalPolicy = [
                SELECT Id, Payment_Related_Risk__c, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :renewalPolicy.Id
                LIMIT 1
            ];

            // Add null check before calling contains()
            System.assert(
                refreshedRenewalPolicy.Payment_Related_Risk__c != null &&
                refreshedRenewalPolicy.Payment_Related_Risk__c.contains('Premium_Increase_Greater_Than_25'),
                'Payment risk flag should be set for >25% premium increase.'
            );
            System.assert(
                refreshedRenewalPolicy.Payment_Related_Risk__c != null &&
                !refreshedRenewalPolicy.Payment_Related_Risk__c.contains('Premium_Increase_Without_Endorsement'),
                'Payment risk flag should not be set when endorsement exists.'
            );
            System.assertEquals(
                'High',
                refreshedRenewalPolicy.Risk_Category__c,
                'Risk category should be High for >25% increase.'
            );
        }
    }

    @IsTest
    static void testPreviouslyRemarketedPolicyFlagSetWhenPriorIsRewriteAndCarriersDiffer() {
        setupTestData();

        System.runAs(testUser) {
            Account otherCarrier = RI_TestUtility.createCarrierAccount('OtherCarrier');
            insert otherCarrier;

            VRNA__Policy__c priorPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            priorPolicy.VRNA__Agency_Business_Type__c = 'Rewrite';
            priorPolicy.VRNA__Issuing_Carrier__c = otherCarrier.Id;
            insert priorPolicy;

            VRNA__Policy__c renewalPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            renewalPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
            renewalPolicy.VRNA__Issuing_Carrier__c = billingCompany.Id;
            insert renewalPolicy;

            Test.startTest();
            Database.executeBatch(new RI_PolicyRiskFlaggingScheduler(), 50);
            Test.stopTest();

            VRNA__Policy__c refreshed = [
                SELECT Id, Carrier_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :renewalPolicy.Id
                LIMIT 1
            ];

            System.assert(
                refreshed.Carrier_Related_Risk__c != null &&
                refreshed.Carrier_Related_Risk__c.contains('Previously_Remarketed_Policy'),
                'Previously_Remarketed_Policy should be set when prior is Rewrite and carriers differ.'
            );
        }
    }

    @IsTest
    static void testPreviouslyRemarketedPolicyFlagNotSetWhenCarriersMatch() {
        setupTestData();

        System.runAs(testUser) {
            VRNA__Policy__c priorPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            priorPolicy.VRNA__Agency_Business_Type__c = 'Rewrite';
            insert priorPolicy;

            VRNA__Policy__c renewalPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            renewalPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
            insert renewalPolicy;

            Test.startTest();
            Database.executeBatch(new RI_PolicyRiskFlaggingScheduler(), 50);
            Test.stopTest();

            VRNA__Policy__c refreshed = [
                SELECT Id, Carrier_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :renewalPolicy.Id
                LIMIT 1
            ];

            System.assert(
                refreshed.Carrier_Related_Risk__c == null ||
                !refreshed.Carrier_Related_Risk__c.contains('Previously_Remarketed_Policy'),
                'Previously_Remarketed_Policy should not be set when issuing carrier matches the prior.'
            );
        }
    }

    @IsTest
    static void testLapsedPolicyHistoryFlagSetWhenGapExceeds30Days() {
        setupTestData();

        System.runAs(testUser) {
            VRNA__Policy__c priorPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            priorPolicy.VRNA__Effective_Date__c = Date.today().addDays(-365);
            priorPolicy.VRNA__Expiration_Date__c = Date.today().addDays(-60);
            insert priorPolicy;

            VRNA__Policy__c renewalPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            renewalPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
            renewalPolicy.VRNA__Effective_Date__c = Date.today();
            renewalPolicy.VRNA__Expiration_Date__c = Date.today().addDays(365);
            insert renewalPolicy;

            Test.startTest();
            Database.executeBatch(new RI_PolicyRiskFlaggingScheduler(), 50);
            Test.stopTest();

            VRNA__Policy__c refreshed = [
                SELECT Id, Carrier_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :renewalPolicy.Id
                LIMIT 1
            ];

            System.assert(
                refreshed.Carrier_Related_Risk__c != null &&
                refreshed.Carrier_Related_Risk__c.contains('Lapsed_Policy_History'),
                'Lapsed_Policy_History should be set when gap between prior expiration and current effective exceeds 30 days.'
            );
        }
    }

    @IsTest
    static void testLapsedPolicyHistoryFlagNotSetWhenGapWithin30Days() {
        setupTestData();

        System.runAs(testUser) {
            VRNA__Policy__c priorPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            priorPolicy.VRNA__Effective_Date__c = Date.today().addDays(-365);
            priorPolicy.VRNA__Expiration_Date__c = Date.today().addDays(-15);
            insert priorPolicy;

            VRNA__Policy__c renewalPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            renewalPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
            renewalPolicy.VRNA__Effective_Date__c = Date.today();
            renewalPolicy.VRNA__Expiration_Date__c = Date.today().addDays(365);
            insert renewalPolicy;

            Test.startTest();
            Database.executeBatch(new RI_PolicyRiskFlaggingScheduler(), 50);
            Test.stopTest();

            VRNA__Policy__c refreshed = [
                SELECT Id, Carrier_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :renewalPolicy.Id
                LIMIT 1
            ];

            System.assert(
                refreshed.Carrier_Related_Risk__c == null ||
                !refreshed.Carrier_Related_Risk__c.contains('Lapsed_Policy_History'),
                'Lapsed_Policy_History should not be set when gap is 15 days.'
            );
        }
    }

    @IsTest
    static void testCoverageRelatedRiskFlagging() {
        setupTestData();

        System.runAs(testUser) {
            // Create monoline policy
            VRNA__Policy__c testPolicy = createStandardPolicy('Flood', POLICY_PROSPECTIVE_PL);
            testPolicy.VRNA__Package_Type__c = 'Monoline';
            testPolicy.VRNA__Target_Premium__c = 1000;
            testPolicy.VRNA__Annualized_Premium__c = 1000;
            testPolicy.Active_Policy__c = true;
            insert testPolicy;

            Test.startTest();

            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify coverage-related risk flags
            VRNA__Policy__c refreshedPolicy = [
                SELECT Id, Coverage_Related_Risk__c, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
                LIMIT 1
            ];

            System.assert(
                refreshedPolicy.Coverage_Related_Risk__c.contains('Monoline_Policy'),
                'Coverage risk flag should be set for monoline policies.'
            );
            // Account has no umbrella policy → No_Umbrella_Coverage should also be set
            System.assert(
                refreshedPolicy.Coverage_Related_Risk__c.contains('No_Umbrella_Coverage'),
                'No_Umbrella_Coverage should be set when account has no active umbrella policy.'
            );
            System.assertEquals(
                'High',
                refreshedPolicy.Risk_Category__c,
                'Risk category should be High for monoline policies.'
            );
        }
    }

    @IsTest
    static void testNoBundledPoliciesClearedWhenAccountHasPackageParent() {
        // The Veruna managed package normalizes VRNA__Package_Type__c='Package Parent' back to
        // 'Monoline' on insert when no child LOBs exist, so we exercise the helper's evaluation
        // directly with a synthesized accountsWithPackageParent set instead of going through the
        // batch scheduler.
        Id acct = RI_TestUtility.getFakeId(Account.SObjectType);
        VRNA__Policy__c monoline = new VRNA__Policy__c(
            VRNA__Account__c = acct,
            VRNA__Package_Type__c = 'Monoline',
            Active_Policy__c = true
        );
        VRNA__Policy__c parent = new VRNA__Policy__c(
            VRNA__Account__c = acct,
            VRNA__Package_Type__c = 'Package Parent',
            Active_Policy__c = true
        );

        Set<Id> accountsWithUmbrella = new Set<Id>();
        Set<Id> accountsWithPackageParent = new Set<Id>{ acct };

        Set<String> monolineFlags = RI_CoverageRelatedRiskFlaggingHelper.evaluateCoverageRelatedRiskFlags(
            monoline,
            accountsWithUmbrella,
            accountsWithPackageParent
        );
        Set<String> parentFlags = RI_CoverageRelatedRiskFlaggingHelper.evaluateCoverageRelatedRiskFlags(
            parent,
            accountsWithUmbrella,
            accountsWithPackageParent
        );

        System.assert(
            !monolineFlags.contains('No_Bundled_Policies'),
            'No_Bundled_Policies should be cleared on a Monoline when the account has a Package Parent.'
        );
        System.assert(
            !parentFlags.contains('No_Bundled_Policies'),
            'No_Bundled_Policies should be cleared on the Package Parent itself.'
        );
    }

    @IsTest
    static void testNoBundledPoliciesSetWhenAccountHasNoPackageParent() {
        setupTestData();

        System.runAs(testUser) {
            VRNA__Policy__c only = createStandardPolicy('Homeowners', POLICY_PROSPECTIVE_PL);
            only.VRNA__Package_Type__c = 'Monoline';
            only.VRNA__Target_Premium__c = 1500;
            only.VRNA__Annualized_Premium__c = 1500;
            only.VRNA__Initial_Premium_Amount__c = 1500;
            only.Active_Policy__c = true;
            insert only;

            Test.startTest();
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);
            Test.stopTest();

            VRNA__Policy__c refreshed = [
                SELECT Id, Coverage_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :only.Id
                LIMIT 1
            ];

            System.assert(
                refreshed.Coverage_Related_Risk__c != null &&
                refreshed.Coverage_Related_Risk__c.contains('No_Bundled_Policies'),
                'No_Bundled_Policies should be set when account has no Package Parent policy.'
            );
        }
    }

    @IsTest
    static void testNoBundledPoliciesNotSetOnInactivePolicyWhenAccountHasNoPackageParent() {
        setupTestData();

        System.runAs(testUser) {
            VRNA__Policy__c only = createStandardPolicy('Homeowners', POLICY_PROSPECTIVE_PL);
            only.VRNA__Package_Type__c = 'Monoline';
            only.VRNA__Target_Premium__c = 1500;
            only.VRNA__Annualized_Premium__c = 1500;
            only.VRNA__Initial_Premium_Amount__c = 1500;
            only.Active_Policy__c = false;
            insert only;

            Test.startTest();
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);
            Test.stopTest();

            VRNA__Policy__c refreshed = [
                SELECT Id, Coverage_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :only.Id
                LIMIT 1
            ];

            Boolean hasFlag =
                refreshed.Coverage_Related_Risk__c != null &&
                refreshed.Coverage_Related_Risk__c.contains('No_Bundled_Policies');
            System.assert(
                !hasFlag,
                'No_Bundled_Policies should NOT be set on an inactive policy — flag only applies to active policies.'
            );
        }
    }

    @IsTest
    static void testNoBundledPoliciesSetWhenOnlyPackageParentIsInactive() {
        setupTestData();

        System.runAs(testUser) {
            // Inactive Package Parent — should NOT count toward "account has a bundle".
            VRNA__Policy__c parent = createStandardPolicy('Homeowners', POLICY_PROSPECTIVE_PL);
            parent.VRNA__Package_Type__c = 'Package Parent';
            parent.VRNA__Target_Premium__c = 1500;
            parent.VRNA__Annualized_Premium__c = 1500;
            parent.VRNA__Initial_Premium_Amount__c = 1500;
            parent.Active_Policy__c = false;
            insert parent;

            // Active Monoline on the same account — should get No_Bundled_Policies because the
            // only Package Parent on the account is inactive.
            VRNA__Policy__c monoline = createStandardPolicy('Homeowners', POLICY_PROSPECTIVE_PL);
            monoline.VRNA__Package_Type__c = 'Monoline';
            monoline.VRNA__Target_Premium__c = 1500;
            monoline.VRNA__Annualized_Premium__c = 1500;
            monoline.VRNA__Initial_Premium_Amount__c = 1500;
            monoline.Active_Policy__c = true;
            insert monoline;

            Test.startTest();
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);
            Test.stopTest();

            VRNA__Policy__c refreshed = [
                SELECT Id, Coverage_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :monoline.Id
                LIMIT 1
            ];

            System.assert(
                refreshed.Coverage_Related_Risk__c != null &&
                refreshed.Coverage_Related_Risk__c.contains('No_Bundled_Policies'),
                'No_Bundled_Policies should be set when the only Package Parent on the account is inactive.'
            );
        }
    }

    @IsTest
    static void testNoUmbrellaCoverageSetOnInactivePolicyWhenAccountLacksUmbrella() {
        setupTestData();

        System.runAs(testUser) {
            VRNA__Policy__c regularPolicy = createStandardPolicy('Homeowners', POLICY_PROSPECTIVE_PL);
            regularPolicy.VRNA__Package_Type__c = 'Package Parent';
            regularPolicy.VRNA__Target_Premium__c = 1500;
            regularPolicy.VRNA__Annualized_Premium__c = 1500;
            regularPolicy.VRNA__Initial_Premium_Amount__c = 1500;
            regularPolicy.Active_Policy__c = false;
            insert regularPolicy;

            Test.startTest();
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);
            Test.stopTest();

            VRNA__Policy__c refreshed = [
                SELECT Id, Coverage_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :regularPolicy.Id
                LIMIT 1
            ];

            System.assert(
                refreshed.Coverage_Related_Risk__c != null &&
                refreshed.Coverage_Related_Risk__c.contains('No_Umbrella_Coverage'),
                'No_Umbrella_Coverage should be set on every policy (active or inactive) when the account has no active umbrella.'
            );
        }
    }

    @IsTest
    static void testNoUmbrellaCoverageClearedWhenUmbrellaExists() {
        setupTestData();

        System.runAs(testUser) {
            VRNA__Policy__c regularPolicy = createStandardPolicy('Homeowners', POLICY_PROSPECTIVE_PL);
            regularPolicy.VRNA__Package_Type__c = 'Package Parent';
            regularPolicy.VRNA__Target_Premium__c = 1500;
            regularPolicy.VRNA__Annualized_Premium__c = 1500;
            regularPolicy.VRNA__Initial_Premium_Amount__c = 1500;
            insert regularPolicy;

            // Active umbrella policy on the same account
            VRNA__Policy__c umbrellaPolicy = createStandardPolicy('Personal Umbrella', POLICY_PROSPECTIVE_PL);
            umbrellaPolicy.VRNA__Package_Type__c = 'Package Parent';
            umbrellaPolicy.VRNA__Target_Premium__c = 500;
            umbrellaPolicy.VRNA__Annualized_Premium__c = 500;
            umbrellaPolicy.VRNA__Initial_Premium_Amount__c = 500;
            umbrellaPolicy.Active_Policy__c = true;
            insert umbrellaPolicy;

            Test.startTest();
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);
            Test.stopTest();

            VRNA__Policy__c refreshed = [
                SELECT Id, Coverage_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :regularPolicy.Id
                LIMIT 1
            ];

            System.assert(
                refreshed.Coverage_Related_Risk__c == null ||
                !refreshed.Coverage_Related_Risk__c.contains('No_Umbrella_Coverage'),
                'No_Umbrella_Coverage should be cleared when account has an active Personal Umbrella policy.'
            );
        }
    }

    @IsTest
    static void testClaimsRelatedRiskFlagging() {
        setupTestData();

        System.runAs(testUser) {
            // Create policy
            VRNA__Policy__c testPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            testPolicy.VRNA__Target_Premium__c = 1000;
            testPolicy.VRNA__Annualized_Premium__c = 1000;
            testPolicy.VRNA__Initial_Premium_Amount__c = 1000;
            insert testPolicy;

            // Create claims
            VRNA__Claims__c claim1 = new VRNA__Claims__c(
                Name = 'Test Claim 1',
                VRNA__Account__c = testAccount.Id,
                VRNA__Policy__c = testPolicy.Id,
                VRNA__Claim_Type__c = 'Property',
                VRNA__Status__c = 'Closed'
            );
            insert claim1;

            VRNA__Claims__c claim2 = new VRNA__Claims__c(
                Name = 'Test Claim 2',
                VRNA__Account__c = testAccount.Id,
                VRNA__Policy__c = testPolicy.Id,
                VRNA__Claim_Type__c = 'Property',
                VRNA__Status__c = 'Open'
            );
            insert claim2;

            Test.startTest();

            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify claims-related risk flags
            VRNA__Policy__c refreshedPolicy = [
                SELECT Id, Claims_Related_Risk__c, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
                LIMIT 1
            ];

            System.assert(
                refreshedPolicy.Claims_Related_Risk__c.contains('Recent_Claims_Filed'),
                'Claims risk flag should be set for policies with claims.'
            );
            System.assert(
                refreshedPolicy.Claims_Related_Risk__c.contains('Multiple_Claims'),
                'Claims risk flag should be set for policies with multiple claims.'
            );
            System.assert(
                refreshedPolicy.Claims_Related_Risk__c.contains('Open_or_Unresolved_Claims'),
                'Claims risk flag should be set for policies with open claims.'
            );
            System.assertEquals(
                'High',
                refreshedPolicy.Risk_Category__c,
                'Risk category should be High for policies with claims.'
            );
        }
    }

    @IsTest
    static void testPeopleRelatedRiskFlagging() {
        setupTestData();

        // Create inactive producer user
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User producerUser = RI_TestUtility.createUser('Producer', 'User', profileId);
        producerUser.Username = 'test.producer.user@yopmail.com';
        producerUser.Email = 'test.producer.user@yopmail.com';
        producerUser.VRNA__Account_Manager__c = true;
        producerUser.VRNA__Producer__c = true;
        producerUser.IsActive = false; // Inactive producer
        producerUser.Id = null;
        insert producerUser;

        System.runAs(testUser) {
            // Create policy with inactive producer
            VRNA__Policy__c testPolicy = createStandardPolicy('Flood', POLICY_PROSPECTIVE_PL);
            testPolicy.VRNA__House__c = false;
            testPolicy.VRNA__Primary_Producer__c = producerUser.Id;
            testPolicy.VRNA__Target_Premium__c = 1000;
            testPolicy.VRNA__Annualized_Premium__c = 1000;
            testPolicy.VRNA__Initial_Premium_Amount__c = 1000;
            insert testPolicy;

            Test.startTest();

            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify people-related risk flags
            VRNA__Policy__c refreshedPolicy = [
                SELECT Id, People_Related_Risk__c, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
                LIMIT 1
            ];

            System.assert(
                refreshedPolicy.People_Related_Risk__c.contains('Inactive_Producer'),
                'People risk flag should be set for policies with inactive producers.'
            );
            System.assertEquals(
                'High',
                refreshedPolicy.Risk_Category__c,
                'Risk category should be High for inactive producers.'
            );
        }
    }

    @IsTest
    static void testEngagementRelatedRiskFlagging() {
        setupTestData();

        System.runAs(testUser) {
            // Create policy
            VRNA__Policy__c testPolicy = createStandardPolicy('Flood', POLICY_PROSPECTIVE_PL);
            testPolicy.VRNA__Target_Premium__c = 1000;
            testPolicy.VRNA__Annualized_Premium__c = 1000;
            testPolicy.VRNA__Initial_Premium_Amount__c = 1000;
            insert testPolicy;

            // Remove contact information from account
            Account accountToUpdate = [
                SELECT Id, VRNA__Email__c, Phone
                FROM Account
                WHERE Id = :testAccount.Id
                LIMIT 1
            ];
            accountToUpdate.VRNA__Email__c = null;
            accountToUpdate.Phone = null;
            update accountToUpdate;

            Test.startTest();

            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify engagement-related risk flags
            VRNA__Policy__c refreshedPolicy = [
                SELECT Id, Engagement_Related_Risk__c, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
                LIMIT 1
            ];

            System.assert(
                refreshedPolicy.Engagement_Related_Risk__c.contains('Missing_Contact_Information'),
                'Engagement risk flag should be set for policies with missing contact information.'
            );

            // Account has no Task / Call_Log / EmailMessage activity in last 180 days,
            // so No_Recent_Contact flag should also be set.
            System.assert(
                refreshedPolicy.Engagement_Related_Risk__c.contains('No_Recent_Contact'),
                'No_Recent_Contact flag should be set when account has no recent activity.'
            );
        }
    }

    @IsTest
    static void testNoRecentContactClearedByActivity() {
        setupTestData();

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = createStandardPolicy('Flood', POLICY_PROSPECTIVE_PL);
            testPolicy.VRNA__Target_Premium__c = 1000;
            testPolicy.VRNA__Annualized_Premium__c = 1000;
            testPolicy.VRNA__Initial_Premium_Amount__c = 1000;
            insert testPolicy;

            // Seed a recent Task on the account
            insert new Task(WhatId = testAccount.Id, Subject = 'Recent contact', Status = 'Completed');

            Test.startTest();
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);
            Test.stopTest();

            VRNA__Policy__c refreshedPolicy = [
                SELECT Id, Engagement_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
                LIMIT 1
            ];

            // Account has a recent Task — No_Recent_Contact should NOT be set
            System.assert(
                refreshedPolicy.Engagement_Related_Risk__c == null ||
                !refreshedPolicy.Engagement_Related_Risk__c.contains('No_Recent_Contact'),
                'No_Recent_Contact flag should be cleared when account has recent Task activity.'
            );
        }
    }

    @IsTest
    static void testRiskCategoryCalculation() {
        setupTestData();

        System.runAs(testUser) {
            // Create policy with multiple risk factors
            VRNA__Policy__c testPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            testPolicy.VRNA__Package_Type__c = 'Monoline';
            testPolicy.VRNA__Target_Premium__c = 1000;
            testPolicy.VRNA__Annualized_Premium__c = 1000;
            testPolicy.VRNA__Initial_Premium_Amount__c = 1000;
            insert testPolicy;

            Test.startTest();

            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify risk category calculation
            VRNA__Policy__c refreshedPolicy = [
                SELECT Id, Risk_Category__c, Coverage_Related_Risk__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
                LIMIT 1
            ];

            System.assert(
                refreshedPolicy.Coverage_Related_Risk__c.contains('Monoline_Policy'),
                'Coverage risk flag should be set for monoline policies.'
            );
            System.assertEquals(
                'High',
                refreshedPolicy.Risk_Category__c,
                'Risk category should be High for monoline policies.'
            );
        }
    }

    @IsTest
    static void testSchedulerExecuteMethod() {
        setupTestData();

        System.runAs(testUser) {
            // Create test policy
            VRNA__Policy__c testPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
            testPolicy.VRNA__Target_Premium__c = 1000;
            testPolicy.VRNA__Annualized_Premium__c = 1000;
            testPolicy.VRNA__Initial_Premium_Amount__c = 1000;
            insert testPolicy;

            Test.startTest();

            // Test the schedulable execute method
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            scheduler.execute(null);

            Test.stopTest();

            // Verify the policy was processed
            VRNA__Policy__c refreshedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
                LIMIT 1
            ];

            System.assertNotEquals(
                null,
                refreshedPolicy.Risk_Category__c,
                'Risk category should be set after scheduler execution.'
            );
        }
    }

    @IsTest
    static void testHelperClassMethods() {
        User user = RI_TestUtility.createAdminUser();
        System.runAs(user) {
            // Test the utility methods in RI_PolicyRiskFlagging
            Map<Id, VRNA__Policy__c> policiesToUpdate = new Map<Id, VRNA__Policy__c>();

            // Test getOrCreateUpdatedPolicy
            Id testPolicyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
            VRNA__Policy__c updatedPolicy = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(
                testPolicyId,
                policiesToUpdate
            );

            System.assertEquals(testPolicyId, updatedPolicy.Id, 'Should return policy with correct ID.');
            System.assertEquals(1, policiesToUpdate.size(), 'Map should contain one policy.');

            // Test isNotEqual method
            Set<String> newFlags = new Set<String>{ 'Flag1', 'Flag2' };
            String existingFlags = 'Flag1;Flag2';

            Boolean isDifferent = RI_PolicyRiskFlagging.isNotEqual(newFlags, existingFlags);
            System.assertEquals(false, isDifferent, 'Flags should be equal when sorted.');

            Set<String> differentFlags = new Set<String>{ 'Flag1', 'Flag3' };
            Boolean isDifferent2 = RI_PolicyRiskFlagging.isNotEqual(differentFlags, existingFlags);
            System.assertEquals(true, isDifferent2, 'Flags should be different.');
        }
    }
}
