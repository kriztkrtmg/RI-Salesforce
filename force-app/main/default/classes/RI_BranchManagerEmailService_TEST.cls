/**
 * @description Test class for RI_BranchManagerEmailService
 *              Tests the functionality of retrieving branch manager emails for retail agencies
 *              based on policy producers. Covers various scenarios including:
 *              - Null and empty input handling
 *              - Policies with and without producers
 *              - Retail agencies (active and inactive)
 *              - Platform agencies (should be excluded)
 *              - Producers with and without agency membership
 *              - Multiple policies with same producer
 * @author Sumee
 * @date 2025-12-10
 */
@isTest
private class RI_BranchManagerEmailService_TEST {
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;

    /**
     * @description Sets up test data including users, employee accounts, agencies, agency members, and policies
     *              Creates separate producer users for different scenarios to avoid conflicts
     */
    @testSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();

        // Create test users
        User producerUser = RI_TestUtility.createUser('Test', 'Producer', profileId);
        producerUser.Username = 'test.producer@yopmail.com';
        producerUser.Email = 'test.producer@yopmail.com';
        producerUser.Id = null;

        User managerUser = RI_TestUtility.createUser('Test', 'Manager', profileId);
        managerUser.Username = 'test.manager@yopmail.com';
        managerUser.Email = 'manager@renegadeinsurance.com';
        managerUser.Id = null;

        insert new List<User>{ producerUser, managerUser };

        Id producerEmployeeAccountId;
        Id managerEmployeeAccountId;

        System.runAs(adminUser) {
            Account producerEmployeeAccount = RI_TestUtility.createEmployeeAccount(
                'Producer Employee',
                producerUser.Id
            );
            producerEmployeeAccount.VRNA__Active_Employee__c = true;
            producerEmployeeAccount.Agency__c = null; // Explicitly set to null to avoid dependent picklist validation errors
            producerEmployeeAccount.Branch__c = null; // Explicitly set to null to avoid picklist validation errors
            producerEmployeeAccount.OwnerId = producerUser.Id; // Set OwnerId directly to match VRNA__Producers_User_Record__c
            insert producerEmployeeAccount;
            producerEmployeeAccountId = producerEmployeeAccount.Id;

            Account managerEmployeeAccount = RI_TestUtility.createEmployeeAccount('Manager Employee', managerUser.Id);
            managerEmployeeAccount.VRNA__Active_Employee__c = true;
            managerEmployeeAccount.VRNA__Email__c = 'manager.account@renegadeinsurance.com';
            managerEmployeeAccount.Agency__c = null; // Explicitly set to null to avoid dependent picklist validation errors
            managerEmployeeAccount.Branch__c = null; // Explicitly set to null to avoid picklist validation errors
            managerEmployeeAccount.OwnerId = managerUser.Id; // Set OwnerId directly to match VRNA__Producers_User_Record__c
            insert managerEmployeeAccount;
            managerEmployeeAccountId = managerEmployeeAccount.Id;

            // Create Retail Agency (Active)
            Agency__c retailAgency = RI_TestUtility.createAgency('Retail Agency Active');
            retailAgency.Id = null;
            retailAgency.Agency_Type__c = RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL;
            retailAgency.Agency_Status__c = RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE;
            retailAgency.Agency_Manager__c = managerEmployeeAccountId;
            insert retailAgency;

            // Create Retail Agency (Suspended) - for negative testing
            Agency__c retailAgencyInactive = RI_TestUtility.createAgency('Retail Agency Inactive');
            retailAgencyInactive.Id = null;
            retailAgencyInactive.Agency_Type__c = RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL;
            retailAgencyInactive.Agency_Status__c = 'Suspended';
            retailAgencyInactive.Agency_Manager__c = managerEmployeeAccountId;
            insert retailAgencyInactive;

            // Create Platform Agency (for negative testing)
            Agency__c platformAgency = RI_TestUtility.createAgency('Platform Agency');
            platformAgency.Id = null;
            platformAgency.Agency_Type__c = RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM;
            platformAgency.Agency_Status__c = RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE;
            platformAgency.Agency_Manager__c = managerEmployeeAccountId;
            insert platformAgency;

            // Create Agency Members
            Agency_Member__c producerAgencyMember = RI_TestUtility.createAgencyMember(
                retailAgency.Id,
                producerUser.Id,
                'Producer'
            );
            producerAgencyMember.Id = null;
            producerAgencyMember.Employee_Record_Account__c = producerEmployeeAccountId;
            insert producerAgencyMember;

            // Create separate producer user for inactive agency test to avoid conflicts
            User producerUserInactive = RI_TestUtility.createUser('Test', 'ProducerInactive', profileId);
            producerUserInactive.Username = 'test.producer.inactive@yopmail.com';
            producerUserInactive.Email = 'test.producer.inactive@yopmail.com';
            producerUserInactive.Id = null;
            insert producerUserInactive;

            Account producerEmployeeAccountInactive = RI_TestUtility.createEmployeeAccount(
                'Producer Employee Inactive',
                producerUserInactive.Id
            );
            producerEmployeeAccountInactive.VRNA__Active_Employee__c = true;
            producerEmployeeAccountInactive.Agency__c = null;
            producerEmployeeAccountInactive.Branch__c = null;
            producerEmployeeAccountInactive.OwnerId = producerUserInactive.Id;
            insert producerEmployeeAccountInactive;

            // Agency Member for inactive agency
            Agency_Member__c producerAgencyMemberInactive = RI_TestUtility.createAgencyMember(
                retailAgencyInactive.Id,
                producerUserInactive.Id,
                'Producer'
            );
            producerAgencyMemberInactive.Id = null;
            producerAgencyMemberInactive.Employee_Record_Account__c = producerEmployeeAccountInactive.Id;
            insert producerAgencyMemberInactive;

            // Create separate producer user for platform agency test to avoid conflicts
            User producerUserPlatform = RI_TestUtility.createUser('Test', 'ProducerPlatform', profileId);
            producerUserPlatform.Username = 'test.producer.platform@yopmail.com';
            producerUserPlatform.Email = 'test.producer.platform@yopmail.com';
            producerUserPlatform.Id = null;
            insert producerUserPlatform;

            Account producerEmployeeAccountPlatform = RI_TestUtility.createEmployeeAccount(
                'Producer Employee Platform',
                producerUserPlatform.Id
            );
            producerEmployeeAccountPlatform.VRNA__Active_Employee__c = true;
            producerEmployeeAccountPlatform.Agency__c = null;
            producerEmployeeAccountPlatform.Branch__c = null;
            producerEmployeeAccountPlatform.OwnerId = producerUserPlatform.Id;
            insert producerEmployeeAccountPlatform;

            // Agency Member for platform agency (should not be included)
            Agency_Member__c producerPlatformAgencyMember = RI_TestUtility.createAgencyMember(
                platformAgency.Id,
                producerUserPlatform.Id,
                'Producer'
            );
            producerPlatformAgencyMember.Id = null;
            producerPlatformAgencyMember.Employee_Record_Account__c = producerEmployeeAccountPlatform.Id;
            insert producerPlatformAgencyMember;

            // Create Account
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            // Create Policies
            VRNA__Policy__c policyWithProducer = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policyWithProducer.VRNA__Primary_Producer__c = producerUser.Id;
            policyWithProducer.VRNA__Branch__c = 'Retail Agency Active';
            insert policyWithProducer;

            VRNA__Policy__c policyNoProducer = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policyNoProducer.VRNA__Primary_Producer__c = null;
            insert policyNoProducer;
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
     * @description Tests that the method returns an empty map when a policy has no primary producer
     */
    @IsTest
    static void testPolicyWithNoProducer() {
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Primary_Producer__c
            FROM VRNA__Policy__c
            WHERE VRNA__Primary_Producer__c = NULL
            LIMIT 1
        ];
        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => policy };

        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(policyMap);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty map when policy has no producer');
    }

    /**
     * @description Tests that the method correctly returns branch manager email for a policy with a producer
     *              belonging to an active retail agency with a manager user email
     */
    @IsTest
    static void testPolicyWithProducerAndRetailAgencyWithUserEmail() {
        User producerUser = [SELECT Id FROM User WHERE Username = 'test.producer@yopmail.com' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Primary_Producer__c, VRNA__Branch__c
            FROM VRNA__Policy__c
            WHERE VRNA__Primary_Producer__c = :producerUser.Id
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
     * @description Tests that the method returns an empty map for policies with producers belonging to platform agencies
     *              (non-retail agencies should be excluded)
     */
    @IsTest
    static void testPolicyWithProducerAndPlatformAgency() {
        // Query for the platform agency member
        Agency__c platformAgency = [SELECT Id FROM Agency__c WHERE Name = 'Platform Agency' LIMIT 1];
        Agency_Member__c member = [
            SELECT User__c
            FROM Agency_Member__c
            WHERE Agency__c = :platformAgency.Id
            LIMIT 1
        ];

        // Create a new policy for this producer
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy.VRNA__Primary_Producer__c = member.User__c;
        insert policy;

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => policy };

        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(policyMap);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty map for non-retail agencies');
    }

    /**
     * @description Tests that the method returns an empty map for policies with producers belonging to inactive agencies
     *              (only active agencies should be included)
     */
    @IsTest
    static void testPolicyWithProducerAndInactiveAgency() {
        // Query for the inactive agency member
        Agency__c inactiveAgency = [SELECT Id FROM Agency__c WHERE Name = 'Retail Agency Inactive' LIMIT 1];
        Agency_Member__c member = [
            SELECT User__c
            FROM Agency_Member__c
            WHERE Agency__c = :inactiveAgency.Id
            LIMIT 1
        ];

        // Create a new policy for this producer
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy.VRNA__Primary_Producer__c = member.User__c;
        insert policy;

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => policy };

        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(policyMap);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty map for inactive agencies');
    }

    /**
     * @description Tests that the method correctly handles multiple policies with the same producer
     *              and returns the same branch manager email for all policies
     */
    @IsTest
    static void testMultiplePoliciesWithSameProducer() {
        User producerUser = [SELECT Id FROM User WHERE Username = 'test.producer@yopmail.com' LIMIT 1];
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        // Create multiple policies with same producer
        VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy1.VRNA__Primary_Producer__c = producerUser.Id;
        policy1.VRNA__Branch__c = 'Retail Agency Active';
        VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy2.VRNA__Primary_Producer__c = producerUser.Id;
        policy2.VRNA__Branch__c = 'Retail Agency Active';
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
     * @description Tests that the method returns an empty map when a policy has a producer
     *              but the producer has no agency membership
     */
    @IsTest
    static void testPolicyWithProducerButNoAgencyMember() {
        // Create a new producer user without agency membership
        User newProducerUser = RI_TestUtility.createUser('Test', 'NewProducer', profileId);
        newProducerUser.Username = 'test.newproducer@yopmail.com';
        newProducerUser.Email = 'test.newproducer@yopmail.com';
        newProducerUser.Id = null;
        insert newProducerUser;

        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy.VRNA__Primary_Producer__c = newProducerUser.Id;
        insert policy;

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => policy };

        Test.startTest();
        Map<Id, String> result = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(policyMap);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty map when producer has no agency membership');
    }
}
