/**
 * @description Test class for RI_CommAutomationEligibilityHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationEligibilityHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test users for producers using RI_TestUtility
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User producer1 = RI_TestUtility.createUser('Producer', 'One', standardProfile.Id, false);
        producer1.Username = 'producer1@test' + System.currentTimeMillis() + '.com';
        producer1.Email = 'producer1@test.com';
        insert producer1;

        User producer2 = RI_TestUtility.createUser('Producer', 'Two', standardProfile.Id, false);
        producer2.Username = 'producer2@test' + System.currentTimeMillis() + '.com';
        producer2.Email = 'producer2@test.com';
        insert producer2;

        // Create Employee Accounts for producers using RI_TestUtility
        // Producer 1 - Eligible
        Account employeeAccount1 = RI_TestUtility.createEmployeeAccount('Producer 1 Employee Account', producer1.Id);
        employeeAccount1.Is_Self_Service_Producer__c = false;
        insert employeeAccount1;

        // Producer 2 - Was previously treated as ineligible due to Is_Self_Service_Producer__c,
        // but self-service producers are now eligible for communication automations.
        Account employeeAccount2 = RI_TestUtility.createEmployeeAccount('Producer 2 Employee Account', producer2.Id);
        employeeAccount2.Is_Self_Service_Producer__c = true;
        insert employeeAccount2;

        // Create test accounts using RI_TestUtility
        Account testAccount1 = RI_TestUtility.createAccount('Test Account 1');
        testAccount1.VRNA__Primary_Producer__c = producer1.Id;
        testAccount1.Automated_Insured_Communication__c = true;
        insert testAccount1;

        Account testAccount2 = RI_TestUtility.createAccount('Test Account 2');
        testAccount2.VRNA__Primary_Producer__c = producer2.Id;
        testAccount2.Automated_Insured_Communication__c = true;
        insert testAccount2;

        Account testAccount3 = RI_TestUtility.createAccount('Test Account 3 No Producer');
        testAccount3.Automated_Insured_Communication__c = true;
        insert testAccount3;

        // Create test policies using RI_TestUtility
        VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount1.Id, 'Active', false);
        policy1.VRNA__Primary_Producer__c = producer1.Id;
        policy1.VRNA__House__c = false;
        insert policy1;

        VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount2.Id, 'Active', false);
        policy2.VRNA__Primary_Producer__c = producer2.Id;
        policy2.VRNA__House__c = false;
        insert policy2;

        VRNA__Policy__c policy3 = RI_TestUtility.createPolicy(testAccount3.Id, 'Active', false);
        policy3.VRNA__Primary_Producer__c = null;
        policy3.VRNA__House__c = false;
        insert policy3;
    }

    @IsTest
    static void testFilterPoliciesByProducerEligibilityWithEligibleProducer() {
        // Query using field list from RI_CommAutomationFieldDefinitions.POLICY_FIELDS
        String fieldList = String.join(
            new List<String>(RI_CommAutomationFieldDefinitions.POLICY_FIELDS.keySet()),
            ', '
        );
        String policyQuery =
            'SELECT ' +
            fieldList +
            ' FROM VRNA__Policy__c WHERE VRNA__Account__r.Name = \'Test Account 1\' LIMIT 1';
        VRNA__Policy__c policy = (VRNA__Policy__c) Database.query(policyQuery)[0];

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        List<VRNA__Policy__c> eligiblePolicies = RI_CommAutomationEligibilityHelper.filterPoliciesByProducerEligibility(
            policies
        );
        Test.stopTest();

        System.assertEquals(1, eligiblePolicies.size(), 'Policy with eligible producer should be included');
        System.assertEquals(policy.Id, eligiblePolicies[0].Id, 'Should return the same policy');
    }

    @IsTest
    static void testFilterPoliciesByProducerEligibilityWithIneligibleProducer() {
        // Query using field list from RI_CommAutomationFieldDefinitions.POLICY_FIELDS
        String fieldList = String.join(
            new List<String>(RI_CommAutomationFieldDefinitions.POLICY_FIELDS.keySet()),
            ', '
        );
        String policyQuery =
            'SELECT ' +
            fieldList +
            ' FROM VRNA__Policy__c WHERE VRNA__Account__r.Name = \'Test Account 2\' LIMIT 1';
        VRNA__Policy__c policy = (VRNA__Policy__c) Database.query(policyQuery)[0];

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        List<VRNA__Policy__c> eligiblePolicies = RI_CommAutomationEligibilityHelper.filterPoliciesByProducerEligibility(
            policies
        );
        Test.stopTest();

        System.assertEquals(1, eligiblePolicies.size(), 'Policy with self-service producer should now be included');
    }

    @IsTest
    static void testFilterPoliciesByProducerEligibilityWithNoProducer() {
        // Query using field list from RI_CommAutomationFieldDefinitions.POLICY_FIELDS
        String fieldList = String.join(
            new List<String>(RI_CommAutomationFieldDefinitions.POLICY_FIELDS.keySet()),
            ', '
        );
        String policyQuery =
            'SELECT ' +
            fieldList +
            ' FROM VRNA__Policy__c WHERE VRNA__Account__r.Name = \'Test Account 3 No Producer\' LIMIT 1';
        VRNA__Policy__c policy = (VRNA__Policy__c) Database.query(policyQuery)[0];

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        List<VRNA__Policy__c> eligiblePolicies = RI_CommAutomationEligibilityHelper.filterPoliciesByProducerEligibility(
            policies
        );
        Test.stopTest();

        System.assertEquals(1, eligiblePolicies.size(), 'Policy with no producer should be included (null check)');
    }

    @IsTest
    static void testFilterPoliciesByProducerEligibilityMixedPolicies() {
        // Query using field list from RI_CommAutomationFieldDefinitions.POLICY_FIELDS
        String fieldList = String.join(
            new List<String>(RI_CommAutomationFieldDefinitions.POLICY_FIELDS.keySet()),
            ', '
        );
        String policyQuery = 'SELECT ' + fieldList + ' FROM VRNA__Policy__c ORDER BY CreatedDate';
        List<VRNA__Policy__c> allPolicies = Database.query(policyQuery);

        System.assertEquals(3, allPolicies.size(), 'Should have 3 test policies');

        Test.startTest();
        List<VRNA__Policy__c> eligiblePolicies = RI_CommAutomationEligibilityHelper.filterPoliciesByProducerEligibility(
            allPolicies
        );
        Test.stopTest();

        // All three policies should now be eligible (one with producer1, one with producer2,
        // and one with no producer)
        System.assertEquals(3, eligiblePolicies.size(), 'All policies should be eligible (self-service allowed)');
    }

    @IsTest
    static void testFilterPoliciesByProducerEligibilityEmptyList() {
        List<VRNA__Policy__c> emptyList = new List<VRNA__Policy__c>();

        Test.startTest();
        List<VRNA__Policy__c> eligiblePolicies = RI_CommAutomationEligibilityHelper.filterPoliciesByProducerEligibility(
            emptyList
        );
        Test.stopTest();

        System.assertEquals(0, eligiblePolicies.size(), 'Empty list should return empty list');
    }

    @IsTest
    static void testFilterPoliciesByProducerEligibilityNullList() {
        Test.startTest();
        List<VRNA__Policy__c> eligiblePolicies = RI_CommAutomationEligibilityHelper.filterPoliciesByProducerEligibility(
            null
        );
        Test.stopTest();

        System.assertEquals(0, eligiblePolicies.size(), 'Null list should return empty list');
    }

    @IsTest
    static void testFilterAccountsByProducerEligibilityWithEligibleProducer() {
        // Get account with eligible producer
        Account account = [
            SELECT Id, VRNA__Primary_Producer__c
            FROM Account
            WHERE Name = 'Test Account 1' AND RecordType.DeveloperName = 'Individual_Account_Suspect_Prospect'
            LIMIT 1
        ];

        List<Account> accounts = new List<Account>{ account };

        Test.startTest();
        List<Account> eligibleAccounts = RI_CommAutomationEligibilityHelper.filterAccountsByProducerEligibility(
            accounts
        );
        Test.stopTest();

        System.assertEquals(1, eligibleAccounts.size(), 'Account with eligible producer should be included');
        System.assertEquals(account.Id, eligibleAccounts[0].Id, 'Should return the same account');
    }

    @IsTest
    static void testFilterAccountsByProducerEligibilityWithIneligibleProducer() {
        // Get account with ineligible producer
        Account account = [
            SELECT Id, VRNA__Primary_Producer__c
            FROM Account
            WHERE Name = 'Test Account 2' AND RecordType.DeveloperName = 'Individual_Account_Suspect_Prospect'
            LIMIT 1
        ];

        List<Account> accounts = new List<Account>{ account };

        Test.startTest();
        List<Account> eligibleAccounts = RI_CommAutomationEligibilityHelper.filterAccountsByProducerEligibility(
            accounts
        );
        Test.stopTest();

        System.assertEquals(1, eligibleAccounts.size(), 'Account with self-service producer should now be included');
    }

    @IsTest
    static void testFilterAccountsByProducerEligibilityWithNoProducer() {
        // Get account without producer
        Account account = [
            SELECT Id, VRNA__Primary_Producer__c
            FROM Account
            WHERE
                Name = 'Test Account 3 No Producer'
                AND RecordType.DeveloperName = 'Individual_Account_Suspect_Prospect'
            LIMIT 1
        ];

        List<Account> accounts = new List<Account>{ account };

        Test.startTest();
        List<Account> eligibleAccounts = RI_CommAutomationEligibilityHelper.filterAccountsByProducerEligibility(
            accounts
        );
        Test.stopTest();

        System.assertEquals(1, eligibleAccounts.size(), 'Account with no producer should be included (null check)');
    }

    @IsTest
    static void testFilterAccountsByProducerEligibilityMixedAccounts() {
        // Get all test accounts (excluding Employee accounts)
        List<Account> allAccounts = [
            SELECT Id, VRNA__Primary_Producer__c
            FROM Account
            WHERE RecordType.DeveloperName = 'Individual_Account_Suspect_Prospect'
            ORDER BY Name
        ];

        System.assertEquals(3, allAccounts.size(), 'Should have 3 test accounts');

        Test.startTest();
        List<Account> eligibleAccounts = RI_CommAutomationEligibilityHelper.filterAccountsByProducerEligibility(
            allAccounts
        );
        Test.stopTest();

        // All three accounts should now be eligible (producer1, producer2, and no producer)
        System.assertEquals(3, eligibleAccounts.size(), 'All accounts should be eligible (self-service allowed)');
    }

    @IsTest
    static void testFilterAccountsByProducerEligibilityEmptyList() {
        List<Account> emptyList = new List<Account>();

        Test.startTest();
        List<Account> eligibleAccounts = RI_CommAutomationEligibilityHelper.filterAccountsByProducerEligibility(
            emptyList
        );
        Test.stopTest();

        System.assertEquals(0, eligibleAccounts.size(), 'Empty list should return empty list');
    }

    @IsTest
    static void testFilterAccountsByProducerEligibilityNullList() {
        Test.startTest();
        List<Account> eligibleAccounts = RI_CommAutomationEligibilityHelper.filterAccountsByProducerEligibility(null);
        Test.stopTest();

        System.assertEquals(0, eligibleAccounts.size(), 'Null list should return empty list');
    }

    @IsTest
    static void testBulkProcessingMultiplePolicies() {
        // Query using field list from RI_CommAutomationFieldDefinitions.POLICY_FIELDS
        String fieldList = String.join(
            new List<String>(RI_CommAutomationFieldDefinitions.POLICY_FIELDS.keySet()),
            ', '
        );
        String policyQuery = 'SELECT ' + fieldList + ' FROM VRNA__Policy__c';
        List<VRNA__Policy__c> allPolicies = Database.query(policyQuery);

        Test.startTest();
        List<VRNA__Policy__c> eligiblePolicies = RI_CommAutomationEligibilityHelper.filterPoliciesByProducerEligibility(
            allPolicies
        );
        Test.stopTest();

        // Verify bulk processing works correctly
        System.assertNotEquals(null, eligiblePolicies, 'Should return non-null list');
        System.assert(eligiblePolicies.size() <= allPolicies.size(), 'Eligible policies should not exceed input size');
    }

    @IsTest
    static void testBulkProcessingMultipleAccounts() {
        // Get all test accounts (excluding Employee accounts) to test bulk processing
        List<Account> allAccounts = [
            SELECT Id, VRNA__Primary_Producer__c
            FROM Account
            WHERE RecordType.DeveloperName = 'Individual_Account_Suspect_Prospect'
        ];

        Test.startTest();
        List<Account> eligibleAccounts = RI_CommAutomationEligibilityHelper.filterAccountsByProducerEligibility(
            allAccounts
        );
        Test.stopTest();

        // Verify bulk processing works correctly
        System.assertNotEquals(null, eligibleAccounts, 'Should return non-null list');
        System.assert(eligibleAccounts.size() <= allAccounts.size(), 'Eligible accounts should not exceed input size');
    }
}
