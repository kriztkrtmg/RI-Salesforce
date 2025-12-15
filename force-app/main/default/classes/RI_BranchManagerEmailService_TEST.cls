/**
 * @description Test class for RI_BranchManagerEmailService
 *              Tests the functionality of retrieving branch manager emails for retail agencies
 *              based on policy branch matching agency names. Covers various scenarios including:
 *              - Null and empty input handling
 *              - Policies with and without branch names
 *              - Retail agencies (active and inactive)
 *              - Platform agencies (should be excluded)
 *              - Branch name matching
 *              - Multiple policies with same branch
 * @author Sumee
 * @date 2025-12-10
 */
@isTest
private class RI_BranchManagerEmailService_TEST {
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;

    /**
     * @description Sets up test data including users, employee accounts, agencies, and policies
     */
    @testSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();

        // Create test users
        User managerUser = RI_TestUtility.createUser('Test', 'Manager', profileId);
        managerUser.Username = 'test.manager@yopmail.com';
        managerUser.Email = 'manager@renegadeinsurance.com';
        managerUser.Id = null;

        User managerUser2 = RI_TestUtility.createUser('Test', 'Manager2', profileId);
        managerUser2.Username = 'test.manager2@yopmail.com';
        managerUser2.Email = 'manager2@renegadeinsurance.com';
        managerUser2.Id = null;

        insert new List<User>{ managerUser, managerUser2 };

        Id managerEmployeeAccountId;
        Id managerEmployeeAccountId2;

        System.runAs(adminUser) {
            // Create employee accounts for managers
            Account managerEmployeeAccount = RI_TestUtility.createEmployeeAccount('Manager Employee', managerUser.Id);
            managerEmployeeAccount.VRNA__Active_Employee__c = true;
            managerEmployeeAccount.VRNA__Email__c = 'manager.account@renegadeinsurance.com';
            managerEmployeeAccount.Agency__c = null;
            managerEmployeeAccount.Branch__c = null;
            managerEmployeeAccount.OwnerId = managerUser.Id;
            insert managerEmployeeAccount;
            managerEmployeeAccountId = managerEmployeeAccount.Id;

            Account managerEmployeeAccount2 = RI_TestUtility.createEmployeeAccount(
                'Manager Employee 2',
                managerUser2.Id
            );
            managerEmployeeAccount2.VRNA__Active_Employee__c = true;
            managerEmployeeAccount2.VRNA__Email__c = 'manager2.account@renegadeinsurance.com';
            managerEmployeeAccount2.Agency__c = null;
            managerEmployeeAccount2.Branch__c = null;
            managerEmployeeAccount2.OwnerId = managerUser2.Id;
            insert managerEmployeeAccount2;
            managerEmployeeAccountId2 = managerEmployeeAccount2.Id;

            // Create Retail Agency (Active) - name matches branch
            Agency__c retailAgencyActive = RI_TestUtility.createAgency('Texas Retail Branch');
            retailAgencyActive.Id = null;
            retailAgencyActive.Agency_Type__c = RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL;
            retailAgencyActive.Agency_Status__c = RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE;
            retailAgencyActive.Agency_Manager__c = managerEmployeeAccountId;
            insert retailAgencyActive;

            // Create Retail Agency (Suspended) - for negative testing
            Agency__c retailAgencyInactive = RI_TestUtility.createAgency('Florida Retail Branch');
            retailAgencyInactive.Id = null;
            retailAgencyInactive.Agency_Type__c = RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL;
            retailAgencyInactive.Agency_Status__c = 'Suspended';
            retailAgencyInactive.Agency_Manager__c = managerEmployeeAccountId2;
            insert retailAgencyInactive;

            // Create Platform Agency (for negative testing)
            Agency__c platformAgency = RI_TestUtility.createAgency('California Platform');
            platformAgency.Id = null;
            platformAgency.Agency_Type__c = RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM;
            platformAgency.Agency_Status__c = RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE;
            platformAgency.Agency_Manager__c = managerEmployeeAccountId;
            insert platformAgency;

            // Create Account
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            // Create Policies with different branch scenarios
            VRNA__Policy__c policyMatchingRetail = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policyMatchingRetail.VRNA__Branch__c = 'Texas Retail Branch';
            insert policyMatchingRetail;

            VRNA__Policy__c policyNoBranch = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policyNoBranch.VRNA__Branch__c = null;
            insert policyNoBranch;

            VRNA__Policy__c policyNoMatchingAgency = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policyNoMatchingAgency.VRNA__Branch__c = 'Non-Existent Branch';
            insert policyNoMatchingAgency;
        }
    }

    /**
     * @description Tests that the method returns an empty map when null policy map is passed
     */
    @IsTest
    static void testNullPolicyMap() {
        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty map for null policy map');
    }

    /**
     * @description Tests that the method returns an empty map when an empty policy map is passed
     */
    @IsTest
    static void testEmptyPolicyMap() {
        Map<Id, VRNA__Policy__c> emptyPolicyMap = new Map<Id, VRNA__Policy__c>();

        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(emptyPolicyMap);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty map for empty policy map');
    }

    /**
     * @description Tests that the method returns an empty map when a policy has no branch name
     */
    @IsTest
    static void testPolicyWithNoBranch() {
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Branch__c
            FROM VRNA__Policy__c
            WHERE VRNA__Branch__c = NULL
            LIMIT 1
        ];
        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => policy };

        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(policyMap);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty map when policy has no branch');
    }

    /**
     * @description Tests that the method correctly returns branch manager email for a policy
     *              with a branch matching an active retail agency
     */
    @IsTest
    static void testPolicyWithMatchingRetailAgency() {
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Branch__c
            FROM VRNA__Policy__c
            WHERE VRNA__Branch__c = 'Texas Retail Branch'
            LIMIT 1
        ];
        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => policy };

        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(policyMap);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Should return one email mapping');
        System.assert(result.containsKey(policy.Id), 'Result should contain policy ID');
        System.assertEquals('manager@renegadeinsurance.com', result.get(policy.Id), 'Should return manager user email');
    }

    /**
     * @description Tests that the method returns an empty map for policies with branches matching platform agencies
     *              (non-retail agencies should be excluded)
     */
    @IsTest
    static void testPolicyWithBranchMatchingPlatformAgency() {
        // Create a new policy with branch matching platform agency
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy.VRNA__Branch__c = 'California Platform';
        insert policy;

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => policy };

        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(policyMap);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty map for platform agencies');
    }

    /**
     * @description Tests that the method returns an empty map for policies with branches matching inactive agencies
     *              (only active agencies should be included)
     */
    @IsTest
    static void testPolicyWithBranchMatchingInactiveAgency() {
        // Create a new policy with branch matching inactive agency
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy.VRNA__Branch__c = 'Florida Retail Branch';
        insert policy;

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => policy };

        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(policyMap);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty map for inactive agencies');
    }

    /**
     * @description Tests that the method correctly handles multiple policies with the same branch
     *              and returns the same branch manager email for all policies
     */
    @IsTest
    static void testMultiplePoliciesWithSameBranch() {
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        // Create multiple policies with same branch
        VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy1.VRNA__Branch__c = 'Texas Retail Branch';
        VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy2.VRNA__Branch__c = 'Texas Retail Branch';
        insert new List<VRNA__Policy__c>{ policy1, policy2 };

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{
            policy1.Id => policy1,
            policy2.Id => policy2
        };

        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(policyMap);
        Test.stopTest();

        System.assertEquals(2, result.size(), 'Should return email mappings for both policies');
        System.assert(result.containsKey(policy1.Id), 'Result should contain policy1 ID');
        System.assert(result.containsKey(policy2.Id), 'Result should contain policy2 ID');
        System.assertEquals(
            'manager@renegadeinsurance.com',
            result.get(policy1.Id),
            'Both should have same manager email'
        );
        System.assertEquals(
            'manager@renegadeinsurance.com',
            result.get(policy2.Id),
            'Both should have same manager email'
        );
    }

    /**
     * @description Tests that the method returns an empty map when a policy has a branch
     *              but no matching agency exists
     */
    @IsTest
    static void testPolicyWithBranchButNoMatchingAgency() {
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Branch__c
            FROM VRNA__Policy__c
            WHERE VRNA__Branch__c = 'Non-Existent Branch'
            LIMIT 1
        ];
        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => policy };

        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(policyMap);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty map when no matching agency exists');
    }
}
