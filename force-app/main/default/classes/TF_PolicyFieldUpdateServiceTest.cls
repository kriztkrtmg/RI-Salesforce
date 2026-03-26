/**
 * @description       : Test class for TF_PolicyFieldUpdateService
 * @author            : Kishan Ghimire
 * @group             : Trigger Framework
 * @last modified on  : 02-03-2026
 * @last modified by  : Ranjan Koirala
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
    static void testUpdatePriorPolicyExpirationDateOnChange() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        policy.VRNA__Expiration_Date__c = Date.newInstance(2025, 8, 31);
        policy.VRNA__Prior_Policy_Expiration_Date__c = null;
        insert policy;

        // Simulate expiration date change
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy = policy.clone(true);
        oldPolicy.VRNA__Expiration_Date__c = Date.newInstance(2025, 8, 31);
        oldPolicyMap.put(policy.Id, oldPolicy);

        policy.VRNA__Expiration_Date__c = Date.newInstance(2026, 8, 31);

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateService.updatePriorPolicyExpirationDate(policies, oldPolicyMap);
        Test.stopTest();

        System.assertEquals(
            Date.newInstance(2025, 8, 31),
            policy.VRNA__Prior_Policy_Expiration_Date__c,
            'Prior Policy Expiration Date should be set to the old expiration date'
        );
    }

    @IsTest
    static void testUpdatePriorPolicyExpirationDateMultipleChanges() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        policy.VRNA__Expiration_Date__c = Date.newInstance(2026, 8, 31);
        policy.VRNA__Prior_Policy_Expiration_Date__c = Date.newInstance(2025, 8, 31);
        insert policy;

        // Simulate second expiration date change
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy = policy.clone(true);
        oldPolicy.VRNA__Expiration_Date__c = Date.newInstance(2026, 8, 31);
        oldPolicyMap.put(policy.Id, oldPolicy);

        policy.VRNA__Expiration_Date__c = Date.newInstance(2027, 8, 31);

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateService.updatePriorPolicyExpirationDate(policies, oldPolicyMap);
        Test.stopTest();

        System.assertEquals(
            Date.newInstance(2026, 8, 31),
            policy.VRNA__Prior_Policy_Expiration_Date__c,
            'Prior Policy Expiration Date should update to the most recent prior value, not the original'
        );
    }

    @IsTest
    static void testUpdatePriorPolicyExpirationDateNoChange() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        policy.VRNA__Expiration_Date__c = Date.newInstance(2025, 8, 31);
        policy.VRNA__Prior_Policy_Expiration_Date__c = null;
        insert policy;

        // Simulate no expiration date change
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>();
        VRNA__Policy__c oldPolicy = policy.clone(true);
        oldPolicy.VRNA__Expiration_Date__c = Date.newInstance(2025, 8, 31);
        oldPolicyMap.put(policy.Id, oldPolicy);

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        TF_PolicyFieldUpdateService.updatePriorPolicyExpirationDate(policies, oldPolicyMap);
        Test.stopTest();

        System.assertEquals(
            null,
            policy.VRNA__Prior_Policy_Expiration_Date__c,
            'Prior Policy Expiration Date should not change when expiration date has not changed'
        );
    }
}
