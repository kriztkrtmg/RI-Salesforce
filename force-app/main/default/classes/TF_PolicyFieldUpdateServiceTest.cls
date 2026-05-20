/**
 * @description       : Test class for TF_PolicyFieldUpdateService
 * @author            : Kishan Ghimire
 * @group             : Trigger Framework
 * @last modified on  : 03-26-2026
 * @last modified by  : Christopher
 **/
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
@IsTest
private class TF_PolicyFieldUpdateServiceTest {
    @TestSetup
    static void setupTestData() {
        // First, handle all setup object operations (User creation/update)
        User testUser = RI_TestUtility.createAdminUser();
        testUser.VRNA__Agency__c = 'Renegade Insurance LLC';
        testUser.VRNA__Branch__c = 'Platform';
        update testUser;

        // Use System.runAs to create a separate transaction context for non-setup objects
        // This avoids MIXED_DML_OPERATION errors between User (setup) and Account (non-setup)
        System.runAs(testUser) {
            // Create test agency
            Agency__c testAgency = RI_TestUtility.createAgency('Test Agency');
            testAgency.Id = null;
            insert testAgency;

            // Create test accounts with agency and branch
            Account testAccount1 = RI_TestUtility.createAccount('Test Account 1');
            testAccount1.Agency__c = 'Renegade Insurance LLC';
            testAccount1.Branch__c = 'Platform';

            Account testAccount2 = RI_TestUtility.createAccount('Test Account 2');
            testAccount2.Agency__c = 'Renegade Insurance';
            testAccount2.Branch__c = 'HIG Insurance';

            Account testAccount3 = RI_TestUtility.createAccount('Test Account 3');
            testAccount3.Agency__c = null;
            testAccount3.Branch__c = null;

            insert new List<Account>{ testAccount1, testAccount2, testAccount3 };
        }
    }

    @IsTest
    static void testUpdateAgencyAndBranchWithNewPolicies() {
        // Get test account with agency
        Account accountWithAgency = [
            SELECT Id, Agency__c, Branch__c
            FROM Account
            WHERE Agency__c = 'Renegade Insurance LLC'
            LIMIT 1
        ];

        // Create policies without agency/branch
        VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(accountWithAgency.Id, 'New', false);
        policy1.VRNA__Agency__c = null;
        policy1.VRNA__Branch__c = null;

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy1 };

        Test.startTest();
        TF_PolicyFieldUpdateService.updateAgencyAndBranch(policies, null);
        Test.stopTest();

        // Verify that policy1 got agency/branch from account
        System.assertEquals(
            accountWithAgency.Agency__c,
            policy1.VRNA__Agency__c,
            'Policy should have agency from account: ' + accountWithAgency.Agency__c
        );
        System.assertEquals(
            accountWithAgency.Branch__c,
            policy1.VRNA__Branch__c,
            'Policy should have branch from account: ' + accountWithAgency.Branch__c
        );
    }

    @IsTest
    static void testUpdateAgencyAndBranchWithExistingAgencyBranch() {
        // Get test account
        Account testAccount = [SELECT Id, Agency__c, Branch__c FROM Account WHERE Agency__c != NULL LIMIT 1];

        // Create policy with existing agency/branch
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'New', false);
        policy.VRNA__Agency__c = 'Renegade Insurance';
        policy.VRNA__Branch__c = 'HIG Insurance';

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateService.updateAgencyAndBranch(policies, null);
        Test.stopTest();

        // Verify that existing values are preserved
        System.assertEquals('Renegade Insurance', policy.VRNA__Agency__c, 'Existing agency should be preserved');
        System.assertEquals('HIG Insurance', policy.VRNA__Branch__c, 'Existing branch should be preserved');
    }

    @IsTest
    static void testUpdatePolicyTermAndExpirationProspectivePolicyTermChange() {
        // Get test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Create prospective policy
        VRNA__Policy__c policy = RI_TestUtility.createPolicyWithRecordType(
            testAccount.Id,
            RI_TestUtility.POLICY_PERSONAL_RT_ID,
            Date.today(),
            Date.today().addMonths(12)
        );
        policy.VRNA__Status__c = 'Pre-Qualification';
        policy.Policy_Term__c = '12';
        insert policy;

        // Create old policy map (simulating policy term change)
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy = policy.clone(true);
        oldPolicy.Policy_Term__c = '6';
        oldPolicyMap.put(policy.Id, oldPolicy);

        // Update policy term
        policy.Policy_Term__c = '18';

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateService.updatePolicyTermAndExpiration(policies, oldPolicyMap);
        Test.stopTest();

        // Verify expiration date was updated based on new policy term
        Date expectedExpirationDate = policy.VRNA__Effective_Date__c.addMonths(18);
        System.assertEquals(
            expectedExpirationDate,
            policy.VRNA__Expiration_Date__c,
            'Expiration date should be updated based on policy term'
        );
    }

    @IsTest
    static void testUpdatePolicyTermAndExpirationExpirationDateChange() {
        // Get test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Create prospective policy
        VRNA__Policy__c policy = RI_TestUtility.createPolicyWithRecordType(
            testAccount.Id,
            RI_TestUtility.POLICY_PERSONAL_RT_ID,
            Date.today(),
            Date.today().addMonths(12)
        );
        policy.Policy_Term__c = '12';
        policy.VRNA__Status__c = 'Pre-Qualification';
        insert policy;

        // Create old policy map (simulating expiration date change)
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy = policy.clone(true);
        oldPolicy.VRNA__Expiration_Date__c = Date.today().addMonths(6);
        oldPolicyMap.put(policy.Id, oldPolicy);

        // Update expiration date
        policy.VRNA__Expiration_Date__c = Date.today().addMonths(18);

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateService.updatePolicyTermAndExpiration(policies, oldPolicyMap);
        Test.stopTest();

        // Verify policy term was set to 'Other'
        System.assertEquals(
            'Other',
            policy.Policy_Term__c,
            'Policy term should be set to Other when expiration date changes'
        );
    }

    @IsTest
    static void testUpdateCommissionStatusLateSubmission() {
        // Get test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Create policy with late submission (> 5 days)
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        // Set underlying date fields to create late submission (7 days difference)
        policy.Date_Bound__c = Date.today().addDays(-7); // Bound 7 days ago
        policy.Submitted_Date__c = Date.today(); // Submitted today = 7 days late
        policy.Agent_of_Record__c = 'N/A'; // Not Mid-Term or Renewal AOR
        policy.Commission_Status__c = null;
        insert policy; // Insert to ensure formula field is calculated

        // Re-query to get the calculated formula field value
        policy = [
            SELECT Id, Days_Between_Bind_Submit__c, Agent_of_Record__c, Commission_Status__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateService.updateCommissionStatus(policies, null);
        Test.stopTest();

        // Verify commission status was set to Exempt
        System.assertEquals(
            'Exempt',
            policy.Commission_Status__c,
            'Commission status should be set to Exempt for late submissions'
        );
    }

    @IsTest
    static void testUpdateCommissionStatusOnTimeSubmission() {
        // Get test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Create policy with on-time submission (<= 5 days)
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        // Set underlying date fields to create on-time submission (3 days difference)
        policy.Date_Bound__c = Date.today().addDays(-3); // Bound 3 days ago
        policy.Submitted_Date__c = Date.today(); // Submitted today = 3 days (on-time)
        policy.Agent_of_Record__c = 'N/A';
        policy.Commission_Status__c = null;
        insert policy; // Insert to ensure formula field is calculated

        // Re-query to get the calculated formula field value
        policy = [
            SELECT Id, Days_Between_Bind_Submit__c, Agent_of_Record__c, Commission_Status__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateService.updateCommissionStatus(policies, null);
        Test.stopTest();

        // Verify commission status was not changed
        System.assertEquals(
            null,
            policy.Commission_Status__c,
            'Commission status should not be changed for on-time submissions'
        );
    }

    @IsTest
    static void testUpdateCommissionStatusMidTermAOR() {
        // Get test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Create policy with late submission but Mid-Term AOR
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        // Set underlying date fields to create late submission (7 days difference)
        policy.Date_Bound__c = Date.today().addDays(-7); // Bound 7 days ago
        policy.Submitted_Date__c = Date.today(); // Submitted today = 7 days late
        policy.Agent_of_Record__c = 'Mid-Term AOR'; // Mid-Term AOR exception
        policy.Commission_Status__c = null;
        insert policy; // Insert to ensure formula field is calculated

        // Re-query to get the calculated formula field value
        policy = [
            SELECT Id, Days_Between_Bind_Submit__c, Agent_of_Record__c, Commission_Status__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateService.updateCommissionStatus(policies, null);
        Test.stopTest();

        // Verify commission status was not changed (exception for Mid-Term AOR)
        System.assertEquals(
            null,
            policy.Commission_Status__c,
            'Commission status should not be changed for Mid-Term AOR even if late'
        );
    }

    @IsTest
    static void testUpdateCommissionStatusRenewalAOR() {
        // Get test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Create policy with late submission but Renewal AOR
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        // Set underlying date fields to create late submission (8 days difference)
        policy.Date_Bound__c = Date.today().addDays(-8); // Bound 8 days ago
        policy.Submitted_Date__c = Date.today(); // Submitted today = 8 days late
        policy.Agent_of_Record__c = 'Renewal AOR'; // Renewal AOR exception
        policy.Commission_Status__c = null;
        insert policy; // Insert to ensure formula field is calculated

        // Re-query to get the calculated formula field value
        policy = [
            SELECT Id, Days_Between_Bind_Submit__c, Agent_of_Record__c, Commission_Status__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateService.updateCommissionStatus(policies, null);
        Test.stopTest();

        // Verify commission status was not changed (exception for Renewal AOR)
        System.assertEquals(
            null,
            policy.Commission_Status__c,
            'Commission status should not be changed for Renewal AOR even if late'
        );
    }

    @IsTest
    static void testCalculateExpirationDateNullEffectiveDate() {
        Test.startTest();
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();
        testPolicy.VRNA__Effective_Date__c = null;
        testPolicy.Policy_Term__c = '6';
        testPolicy.VRNA__Expiration_Date__c = Date.today();

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ testPolicy };
        Map<Id, VRNA__Policy__c> oldMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy = testPolicy.clone();
        oldPolicy.Policy_Term__c = '12';
        oldMap.put(testPolicy.Id, oldPolicy);

        TF_PolicyFieldUpdateService.updatePolicyTermAndExpiration(policies, oldMap);
        Test.stopTest();

        // Expiration date should remain unchanged when effective date is null
        System.assertEquals(
            Date.today(),
            testPolicy.VRNA__Expiration_Date__c,
            'Expiration date should remain unchanged when effective date is null'
        );
    }

    @IsTest
    static void testUpdateAgencyAndBranchNoAccountRelation() {
        // Create policy without account relation
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(null, 'New', false);
        policy.VRNA__Account__c = null;
        policy.VRNA__Agency__c = null;
        policy.VRNA__Branch__c = null;

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateService.updateAgencyAndBranch(policies, null);
        Test.stopTest();

        // Verify no changes when no account relation
        System.assertEquals(null, policy.VRNA__Agency__c, 'Agency should remain null when no account relation');
        System.assertEquals(null, policy.VRNA__Branch__c, 'Branch should remain null when no account relation');
    }

    @IsTest
    static void testUpdateFollowUpCountWhenDateChanges() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        policy1.Policy_Follow_Up_Date__c = Date.today();
        policy1.Policy_Follow_Up_Count__c = 0;
        insert policy1;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy1 = policy1.clone(true);
        oldPolicy1.Policy_Follow_Up_Date__c = Date.today();
        oldPolicyMap.put(policy1.Id, oldPolicy1);

        policy1.Policy_Follow_Up_Date__c = Date.today().addDays(3);
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy1 };

        Test.startTest();
        TF_PolicyFieldUpdateServiceSecond.updateFollowUpCount(policies, oldPolicyMap);
        Test.stopTest();

        System.assertEquals(
            1,
            policy1.Policy_Follow_Up_Count__c,
            'Follow-up count should increment from 0 to 1 when date changes'
        );
    }

    @IsTest
    static void testClearFollowUpFieldsOnStatusChange() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        policy.NB_Policy_Follow_Up_Date__c = Date.today();
        policy.NB_Policy_Follow_Up_Reason__c = 'In-take Follow-Up';
        policy.Policy_Follow_Up_Date__c = Date.today().addDays(5);
        policy.Policy_Follow_Up_Reason__c = 'Quote Follow-Up';
        policy.Cancellation_Policy_Follow_Up_Date__c = Date.today().addDays(10);
        policy.Cancellation_Policy_Follow_Up_Reason__c = 'Outreach Follow-Up';
        insert policy;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy = policy.clone(true);
        oldPolicy.VRNA__Status__c = 'Pre-Qualification';
        oldPolicyMap.put(policy.Id, oldPolicy);

        policy.VRNA__Status__c = 'Quoting';
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateServiceSecond.clearFollowUpFieldsOnStatusChange(policies, oldPolicyMap);
        Test.stopTest();

        System.assertEquals(null, policy.NB_Policy_Follow_Up_Date__c, 'NB follow-up date should be cleared');
        System.assertEquals(null, policy.NB_Policy_Follow_Up_Reason__c, 'NB follow-up reason should be cleared');
        System.assertEquals(null, policy.Policy_Follow_Up_Date__c, 'Policy follow-up date should be cleared');
        System.assertEquals(null, policy.Policy_Follow_Up_Reason__c, 'Policy follow-up reason should be cleared');
        System.assertEquals(
            null,
            policy.Cancellation_Policy_Follow_Up_Date__c,
            'Cancellation follow-up date should be cleared'
        );
        System.assertEquals(
            null,
            policy.Cancellation_Policy_Follow_Up_Reason__c,
            'Cancellation follow-up reason should be cleared'
        );
    }

    @IsTest
    static void testClearFollowUpFieldsNoStatusChange() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        policy.NB_Policy_Follow_Up_Date__c = Date.today();
        policy.NB_Policy_Follow_Up_Reason__c = 'In-take Follow-Up';
        policy.Policy_Follow_Up_Date__c = Date.today().addDays(5);
        policy.Policy_Follow_Up_Reason__c = 'Quote Follow-Up';
        policy.Cancellation_Policy_Follow_Up_Date__c = Date.today().addDays(10);
        policy.Cancellation_Policy_Follow_Up_Reason__c = 'Outreach Follow-Up';
        insert policy;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy = policy.clone(true);
        oldPolicy.VRNA__Status__c = 'Pre-Qualification';
        oldPolicyMap.put(policy.Id, oldPolicy);

        // Status remains the same
        policy.VRNA__Status__c = 'Pre-Qualification';
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateServiceSecond.clearFollowUpFieldsOnStatusChange(policies, oldPolicyMap);
        Test.stopTest();

        System.assertEquals(Date.today(), policy.NB_Policy_Follow_Up_Date__c, 'NB follow-up date should be preserved');
        System.assertEquals(
            'In-take Follow-Up',
            policy.NB_Policy_Follow_Up_Reason__c,
            'NB follow-up reason should be preserved'
        );
        System.assertEquals(
            Date.today().addDays(5),
            policy.Policy_Follow_Up_Date__c,
            'Policy follow-up date should be preserved'
        );
        System.assertEquals(
            'Quote Follow-Up',
            policy.Policy_Follow_Up_Reason__c,
            'Policy follow-up reason should be preserved'
        );
        System.assertEquals(
            Date.today().addDays(10),
            policy.Cancellation_Policy_Follow_Up_Date__c,
            'Cancellation follow-up date should be preserved'
        );
        System.assertEquals(
            'Outreach Follow-Up',
            policy.Cancellation_Policy_Follow_Up_Reason__c,
            'Cancellation follow-up reason should be preserved'
        );
    }

    @IsTest
    static void testClearFollowUpFieldsNullHistoryMap() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        policy.NB_Policy_Follow_Up_Date__c = Date.today();
        policy.NB_Policy_Follow_Up_Reason__c = 'In-take Follow-Up';
        insert policy;

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateServiceSecond.clearFollowUpFieldsOnStatusChange(policies, null);
        Test.stopTest();

        System.assertEquals(
            Date.today(),
            policy.NB_Policy_Follow_Up_Date__c,
            'Fields should not be cleared when historyMap is null'
        );
    }

    @IsTest
    static void testClearFollowUpFieldsPartiallyPopulated() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        policy.NB_Policy_Follow_Up_Date__c = Date.today();
        policy.NB_Policy_Follow_Up_Reason__c = 'In-take Follow-Up';
        // Other follow-up fields left null
        insert policy;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy = policy.clone(true);
        oldPolicy.VRNA__Status__c = 'Pre-Qualification';
        oldPolicyMap.put(policy.Id, oldPolicy);

        policy.VRNA__Status__c = 'Quoting';
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateServiceSecond.clearFollowUpFieldsOnStatusChange(policies, oldPolicyMap);
        Test.stopTest();

        System.assertEquals(null, policy.NB_Policy_Follow_Up_Date__c, 'NB follow-up date should be cleared');
        System.assertEquals(null, policy.NB_Policy_Follow_Up_Reason__c, 'NB follow-up reason should be cleared');
        System.assertEquals(null, policy.Policy_Follow_Up_Date__c, 'Null follow-up date should remain null');
        System.assertEquals(null, policy.Policy_Follow_Up_Reason__c, 'Null follow-up reason should remain null');
    }

    @IsTest
    static void testClearFollowUpFieldsSkippedForWinbackPreQualification() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Quoting', false);
        policy.NB_Policy_Follow_Up_Date__c = Date.today();
        policy.NB_Policy_Follow_Up_Reason__c = 'Win-Back Follow-Up';
        policy.Policy_Follow_Up_Date__c = Date.today().addDays(5);
        policy.Policy_Follow_Up_Reason__c = 'Quote Follow-Up';
        policy.Cancellation_Policy_Follow_Up_Date__c = Date.today().addDays(10);
        policy.Cancellation_Policy_Follow_Up_Reason__c = 'Outreach Follow-Up';
        policy.Policy_Identifier_Tag__c = 'Winback';
        insert policy;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy = policy.clone(true);
        oldPolicy.VRNA__Status__c = 'Quoting';
        oldPolicyMap.put(policy.Id, oldPolicy);

        policy.VRNA__Status__c = 'Pre-Qualification';
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateServiceSecond.clearFollowUpFieldsOnStatusChange(policies, oldPolicyMap);
        Test.stopTest();

        System.assertEquals(
            Date.today(),
            policy.NB_Policy_Follow_Up_Date__c,
            'NB follow-up date should be preserved for Winback Pre-Qualification'
        );
        System.assertEquals(
            'Win-Back Follow-Up',
            policy.NB_Policy_Follow_Up_Reason__c,
            'NB follow-up reason should be preserved for Winback Pre-Qualification'
        );
        System.assertEquals(
            Date.today().addDays(5),
            policy.Policy_Follow_Up_Date__c,
            'Policy follow-up date should be preserved for Winback Pre-Qualification'
        );
        System.assertEquals(
            'Quote Follow-Up',
            policy.Policy_Follow_Up_Reason__c,
            'Policy follow-up reason should be preserved for Winback Pre-Qualification'
        );
        System.assertEquals(
            Date.today().addDays(10),
            policy.Cancellation_Policy_Follow_Up_Date__c,
            'Cancellation follow-up date should be preserved for Winback Pre-Qualification'
        );
        System.assertEquals(
            'Outreach Follow-Up',
            policy.Cancellation_Policy_Follow_Up_Reason__c,
            'Cancellation follow-up reason should be preserved for Winback Pre-Qualification'
        );
    }

    @IsTest
    static void testClearFollowUpFieldsPreservesCancellationWhenPCHSet() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'New', false);
        policy.NB_Policy_Follow_Up_Date__c = Date.today();
        policy.NB_Policy_Follow_Up_Reason__c = 'In-take Follow-Up';
        policy.Policy_Follow_Up_Date__c = Date.today().addDays(5);
        policy.Policy_Follow_Up_Reason__c = 'Quote Follow-Up';
        policy.Cancellation_Notice_Received_Date__c = Date.today().addDays(-2);
        policy.Cancellation_Policy_Follow_Up_Date__c = Date.today().addDays(-2);
        policy.Cancellation_Policy_Follow_Up_Reason__c = 'Outreach Follow-Up';
        insert policy;

        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy = policy.clone(true);
        oldPolicy.VRNA__Status__c = 'New';
        oldPolicyMap.put(policy.Id, oldPolicy);

        policy.VRNA__Status__c = 'Cancelled';
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateServiceSecond.clearFollowUpFieldsOnStatusChange(policies, oldPolicyMap);
        Test.stopTest();

        System.assertEquals(null, policy.NB_Policy_Follow_Up_Date__c, 'NB follow-up date should be cleared');
        System.assertEquals(null, policy.NB_Policy_Follow_Up_Reason__c, 'NB follow-up reason should be cleared');
        System.assertEquals(null, policy.Policy_Follow_Up_Date__c, 'Policy follow-up date should be cleared');
        System.assertEquals(null, policy.Policy_Follow_Up_Reason__c, 'Policy follow-up reason should be cleared');
        System.assertEquals(
            Date.today().addDays(-2),
            policy.Cancellation_Policy_Follow_Up_Date__c,
            'Cancellation follow-up date should be preserved when PCH set Cancellation Notice Received Date'
        );
        System.assertEquals(
            'Outreach Follow-Up',
            policy.Cancellation_Policy_Follow_Up_Reason__c,
            'Cancellation follow-up reason should be preserved when PCH set Cancellation Notice Received Date'
        );
    }

    // ──────────────────────────────────────────────────────────────────────────
    // resetCarrierNonRenewalOnInsert tests
    // The trigger handler bypasses logic during tests (Test.isRunningTest() guard),
    // so these tests invoke the service method directly with an explicit scope.
    // ──────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testResetCarrierNonRenewalForcesFalseOnInsert() {
        Account acct = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'New', false);
        // Simulate clone leak — caller passed Carrier_Non_Renewal__c = true
        policy.Carrier_Non_Renewal__c = true;

        Test.startTest();
        TF_PolicyFieldUpdateService.resetCarrierNonRenewalOnInsert(new List<SObject>{ policy });
        Test.stopTest();

        System.assertEquals(
            false,
            policy.Carrier_Non_Renewal__c,
            'Carrier_Non_Renewal__c must be force-reset to false on insert (clone leak block)'
        );
    }

    @IsTest
    static void testResetCarrierNonRenewalNullScopeIsNoOp() {
        Test.startTest();
        TF_PolicyFieldUpdateService.resetCarrierNonRenewalOnInsert(null);
        Test.stopTest();
        // No exception thrown — pass
        System.assert(true, 'Null scope must not throw');
    }

    @IsTest
    static void testResetCarrierNonRenewalEmptyScopeIsNoOp() {
        Test.startTest();
        TF_PolicyFieldUpdateService.resetCarrierNonRenewalOnInsert(new List<SObject>());
        Test.stopTest();
        System.assert(true, 'Empty scope must not throw');
    }

    @IsTest
    static void testResetCarrierNonRenewalSetsPreviousTermWhenPriorTrue() {
        Account acct = [SELECT Id FROM Account LIMIT 1];

        // Insert prior policy with Carrier_Non_Renewal__c = true
        VRNA__Policy__c prior = RI_TestUtility.createPolicy(acct.Id, 'Non-Renewed', false);
        prior.Carrier_Non_Renewal__c = true;
        insert prior;

        // Build a new (in-memory) policy pointing at the prior
        VRNA__Policy__c renewal = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        renewal.VRNA__Prior_Expired_Policy__c = prior.Id;

        Test.startTest();
        TF_PolicyFieldUpdateService.resetCarrierNonRenewalOnInsert(new List<SObject>{ renewal });
        Test.stopTest();

        System.assertEquals(
            false,
            renewal.Carrier_Non_Renewal__c,
            'Carrier_Non_Renewal__c must be false on the new shell'
        );
        System.assertEquals(
            true,
            renewal.Previous_Term_Carrier_Non_Renewed__c,
            'Previous_Term_Carrier_Non_Renewed__c must be set when prior has Carrier_Non_Renewal__c = true'
        );
    }

    @IsTest
    static void testResetCarrierNonRenewalLeavesPreviousTermWhenPriorFalse() {
        Account acct = [SELECT Id FROM Account LIMIT 1];

        // Insert prior policy with Carrier_Non_Renewal__c = false (default)
        VRNA__Policy__c prior = RI_TestUtility.createPolicy(acct.Id, 'New', false);
        insert prior;

        VRNA__Policy__c renewal = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        renewal.VRNA__Prior_Expired_Policy__c = prior.Id;

        Test.startTest();
        TF_PolicyFieldUpdateService.resetCarrierNonRenewalOnInsert(new List<SObject>{ renewal });
        Test.stopTest();

        System.assertEquals(
            false,
            renewal.Previous_Term_Carrier_Non_Renewed__c,
            'Previous_Term_Carrier_Non_Renewed__c must stay false when prior has Carrier_Non_Renewal__c = false'
        );
    }

    @IsTest
    static void testResetCarrierNonRenewalNoPriorLeavesPreviousTermFalse() {
        Account acct = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'New', false);
        // No VRNA__Prior_Expired_Policy__c set

        Test.startTest();
        TF_PolicyFieldUpdateService.resetCarrierNonRenewalOnInsert(new List<SObject>{ policy });
        Test.stopTest();

        System.assertEquals(false, policy.Carrier_Non_Renewal__c, 'Carrier_Non_Renewal__c must be false');
        System.assertEquals(
            false,
            policy.Previous_Term_Carrier_Non_Renewed__c,
            'Previous_Term_Carrier_Non_Renewed__c must stay false when there is no prior'
        );
    }

    @IsTest
    static void testResetCarrierNonRenewalBulkMixedScenarios() {
        Account acct = [SELECT Id FROM Account LIMIT 1];

        // Two priors — one true, one false
        VRNA__Policy__c priorTrue = RI_TestUtility.createPolicy(acct.Id, 'Non-Renewed', false);
        priorTrue.Carrier_Non_Renewal__c = true;

        VRNA__Policy__c priorFalse = RI_TestUtility.createPolicy(acct.Id, 'New', false);
        insert new List<VRNA__Policy__c>{ priorTrue, priorFalse };

        // Three new shells in one batch:
        //   renewalA → priorTrue (expects Previous_Term = true)
        //   renewalB → priorFalse (expects Previous_Term = false)
        //   renewalC → no prior (expects Previous_Term = false)
        // All three pass Carrier_Non_Renewal__c = true (clone leak) → expect false after reset
        VRNA__Policy__c renewalA = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        renewalA.VRNA__Prior_Expired_Policy__c = priorTrue.Id;
        renewalA.Carrier_Non_Renewal__c = true;

        VRNA__Policy__c renewalB = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        renewalB.VRNA__Prior_Expired_Policy__c = priorFalse.Id;
        renewalB.Carrier_Non_Renewal__c = true;

        VRNA__Policy__c renewalC = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        renewalC.Carrier_Non_Renewal__c = true;

        Test.startTest();
        TF_PolicyFieldUpdateService.resetCarrierNonRenewalOnInsert(new List<SObject>{ renewalA, renewalB, renewalC });
        Test.stopTest();

        // All three Booleans force-reset
        System.assertEquals(false, renewalA.Carrier_Non_Renewal__c, 'A reset to false');
        System.assertEquals(false, renewalB.Carrier_Non_Renewal__c, 'B reset to false');
        System.assertEquals(false, renewalC.Carrier_Non_Renewal__c, 'C reset to false');

        // Previous_Term carry-forward varies per prior
        System.assertEquals(
            true,
            renewalA.Previous_Term_Carrier_Non_Renewed__c,
            'A: prior had Carrier_Non_Renewal=true → Previous_Term=true'
        );
        System.assertEquals(
            false,
            renewalB.Previous_Term_Carrier_Non_Renewed__c,
            'B: prior had Carrier_Non_Renewal=false → Previous_Term=false'
        );
        System.assertEquals(false, renewalC.Previous_Term_Carrier_Non_Renewed__c, 'C: no prior → Previous_Term=false');
    }

    @IsTest
    static void testResetCarrierNonRenewalClearsPreviousTermFromCloneLeak() {
        Account acct = [SELECT Id FROM Account LIMIT 1];

        // Scenario A — clone leak, no prior linked: must reset to false
        VRNA__Policy__c orphanClone = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        orphanClone.Previous_Term_Carrier_Non_Renewed__c = true;

        // Scenario B — clone leak, prior has Carrier_Non_Renewal=false: must reset to false
        VRNA__Policy__c priorFalse = RI_TestUtility.createPolicy(acct.Id, 'New', false);
        VRNA__Policy__c priorTrue = RI_TestUtility.createPolicy(acct.Id, 'Non-Renewed', false);
        priorTrue.Carrier_Non_Renewal__c = true;
        insert new List<VRNA__Policy__c>{ priorFalse, priorTrue };

        VRNA__Policy__c cloneWithSafePrior = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        cloneWithSafePrior.VRNA__Prior_Expired_Policy__c = priorFalse.Id;
        cloneWithSafePrior.Previous_Term_Carrier_Non_Renewed__c = true;

        // Scenario C — clone leak, prior has Carrier_Non_Renewal=true: legitimately true after reset+set
        VRNA__Policy__c cloneWithNonRenewalPrior = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        cloneWithNonRenewalPrior.VRNA__Prior_Expired_Policy__c = priorTrue.Id;
        cloneWithNonRenewalPrior.Previous_Term_Carrier_Non_Renewed__c = true;

        Test.startTest();
        TF_PolicyFieldUpdateService.resetCarrierNonRenewalOnInsert(
            new List<SObject>{ orphanClone, cloneWithSafePrior, cloneWithNonRenewalPrior }
        );
        Test.stopTest();

        System.assertEquals(
            false,
            orphanClone.Previous_Term_Carrier_Non_Renewed__c,
            'A: clone leak with no prior must be cleared'
        );
        System.assertEquals(
            false,
            cloneWithSafePrior.Previous_Term_Carrier_Non_Renewed__c,
            'B: clone leak whose prior has Carrier_Non_Renewal=false must be cleared'
        );
        System.assertEquals(
            true,
            cloneWithNonRenewalPrior.Previous_Term_Carrier_Non_Renewed__c,
            'C: clone leak whose prior has Carrier_Non_Renewal=true must end up true (legitimate)'
        );
    }
}
