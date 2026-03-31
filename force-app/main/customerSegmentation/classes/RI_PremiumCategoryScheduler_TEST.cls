/**
 * @description Test class for RI_PremiumCategoryScheduler
 * @author Sumee
 * @created 2025
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
@IsTest
private class RI_PremiumCategoryScheduler_TEST {
    private static Integer policyCounter = 1;

    /**
     * @description Test data setup method
     */
    @TestSetup
    static void setupTestData() {
        // Create admin user for setup
        User adminUser = RI_TestUtility.createAdminUser();

        User testUser;
        Account carrierAccount;

        System.runAs(adminUser) {
            // Create test user with required permissions
            Id profileId = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1].Id;
            testUser = RI_TestUtility.createUser('Test', 'User', profileId, false);
            testUser.VRNA__Account_Manager__c = true;
            testUser.VRNA__Producer__c = true;
            insert testUser;

            // Create carrier account for billing company
            carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');
            insert carrierAccount;
        }

        System.runAs(testUser) {
            // Create test accounts using RI_TestUtility
            List<Account> testAccounts = new List<Account>();
            for (Integer i = 0; i < 5; i++) {
                Account testAccount = RI_TestUtility.createAccount('Test Account ' + i);
                testAccount.VRNA__Email__c = 'test' + i + 2341 + '@' + i + 3312 + 'test' + i + 1321 + '.com';
                testAccount.Phone = '12' + i + 2341 + '5' + 2 + i;
                testAccount.Customer_Segmentation_Premium_Category__c = null;
                testAccounts.add(testAccount);
            }
            insert testAccounts;

            // Create test policies with different premium amounts and types using RI_TestUtility
            List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();

            // High premium Personal Auto policy
            VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccounts[0].Id, 'Pre-Qualification', false);
            policy1.Active_Policy__c = true;
            setupPolicyFields(policy1, 'Personal Auto', 5000, testUser.Id, carrierAccount.Id);
            testPolicies.add(policy1);

            // Medium premium Homeowners policy
            VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccounts[1].Id, 'Pre-Qualification', false);
            policy2.Active_Policy__c = true;
            setupPolicyFields(policy2, 'Homeowners', 3000, testUser.Id, carrierAccount.Id);
            testPolicies.add(policy2);

            // Low premium Flood policy
            VRNA__Policy__c policy3 = RI_TestUtility.createPolicy(testAccounts[2].Id, 'Pre-Qualification', false);
            policy3.Active_Policy__c = true;
            setupPolicyFields(policy3, 'Flood', 500, testUser.Id, carrierAccount.Id);
            testPolicies.add(policy3);

            // Multiple policies for one account
            VRNA__Policy__c policy4 = RI_TestUtility.createPolicy(testAccounts[3].Id, 'Pre-Qualification', false);
            policy4.Active_Policy__c = true;
            setupPolicyFields(policy4, 'Personal Auto', 2000, testUser.Id, carrierAccount.Id);
            testPolicies.add(policy4);

            VRNA__Policy__c policy5 = RI_TestUtility.createPolicy(testAccounts[3].Id, 'Pre-Qualification', false);
            policy5.Active_Policy__c = true;
            setupPolicyFields(policy5, 'Homeowners', 6000, testUser.Id, carrierAccount.Id);
            testPolicies.add(policy5);

            // Inactive policy (should not be processed) - using expired dates
            VRNA__Policy__c policy6 = RI_TestUtility.createPolicy(testAccounts[4].Id, 'Pre-Qualification', false);
            setupPolicyFields(policy6, 'Personal Auto', 5000, testUser.Id, carrierAccount.Id);
            // Override dates to make it expired
            policy6.VRNA__Effective_Date__c = Date.today().addDays(-400);
            policy6.VRNA__Expiration_Date__c = Date.today().addDays(-30);
            policy6.Date_Bound__c = Date.today().addDays(-400);
            policy6.Active_Policy__c = false;
            testPolicies.add(policy6);

            // Insert policies first with Pre-Qualification status
            insert testPolicies;

            // Create proposed carriers with Won status for each policy
            List<Proposed_Carrier__c> proposedCarriers = new List<Proposed_Carrier__c>();
            for (VRNA__Policy__c policy : testPolicies) {
                Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(
                    carrierAccount.Id,
                    policy.Id
                );
                proposedCarrier.Status__c = 'Won';
                proposedCarriers.add(proposedCarrier);
            }
            insert proposedCarriers;

            // Now update policies to 'New' status (this satisfies the validation)
            for (VRNA__Policy__c policy : testPolicies) {
                policy.VRNA__Status__c = 'New';
            }
            update testPolicies;
        }
    }

    /**
     * @description Helper method to set up required fields for policies with 'New' status
     * @param policy The policy to set up
     * @param policyType The policy type
     * @param premiumAmount The premium amount
     * @param userId The user ID for account manager
     * @param carrierId The carrier ID for billing company
     */
    private static void setupPolicyFields(
        VRNA__Policy__c policy,
        String policyType,
        Decimal premiumAmount,
        Id userId,
        Id carrierId
    ) {
        // Generate unique policy number using counter
        String policyNumber = 'POL-TEST-' + String.valueOf(policyCounter++).leftPad(6, '0');

        policy.VRNA__Policy_Type__c = policyType;
        policy.VRNA__Initial_Premium_Amount__c = premiumAmount;
        policy.VRNA__Target_Premium__c = premiumAmount;
        policy.VRNA__Annualized_Premium__c = premiumAmount;
        policy.VRNA__Policy_Number__c = policyNumber;

        // Date fields
        policy.VRNA__Effective_Date__c = Date.today().addDays(-30); // Currently effective
        policy.VRNA__Expiration_Date__c = Date.today().addDays(330); // Future expiration
        policy.Date_Bound__c = Date.today().addDays(-30); // Date bound required for 'New' status

        // Required fields for 'New' status
        policy.VRNA__Account_Manager__c = userId;
        policy.VRNA__Department__c = 'Personal';
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        policy.VRNA__Agency_Code__c = 'TEST001';
        policy.VRNA__Billing_Company__c = carrierId;
        policy.VRNA__Billing_Type__c = 'Direct';
        policy.Payment_Type__c = 'Cash';
        policy.Approval_Status__c = 'Approved';

        // Address fields
        policy.VRNA__Address_1__c = '123 Test St';
        policy.VRNA__City__c = 'Test City';
        policy.VRNA__Postal_Code__c = '12345';
        policy.VRNA__State_txt__c = 'GA';

        // Risk Address fields - using correct field names for validation rule
        policy.Risk_Address__Street__s = '123 Test St';
        policy.Risk_Address__City__s = 'Test City';
        policy.Risk_Address__PostalCode__s = '12345';
        policy.Risk_Address__StateCode__s = 'GA';

        // Policy configuration
        policy.CCV_Policy__c = false; // Not a CCV policy
        policy.VRNA__House__c = true;
    }

    /**
     * @description Test the batch execution functionality
     */
    @IsTest
    static void testBatchExecution() {
        // First, verify our test data setup
        List<VRNA__Policy__c> activePolicies = [
            SELECT Id, VRNA__Account__c, Active_Policy__c, VRNA__Initial_Premium_Amount__c, VRNA__Policy_Type__c
            FROM VRNA__Policy__c
            WHERE Active_Policy__c = TRUE
        ];
        System.assertEquals(5, activePolicies.size(), 'Should have 5 active policies in test data');

        Test.startTest();

        // Execute the batch job
        RI_PremiumCategoryScheduler batchJob = new RI_PremiumCategoryScheduler();
        Database.executeBatch(batchJob, 200);

        Test.stopTest(); // This forces all async operations to complete

        // Verify that accounts with active policies were updated
        List<Account> updatedAccounts = [
            SELECT Id, Name, Customer_Segmentation_Premium_Category__c
            FROM Account
            WHERE Customer_Segmentation_Premium_Category__c != NULL
            ORDER BY Name
        ];

        // Should have 4 accounts with categories (excluding the one with inactive policy)
        System.assertEquals(4, updatedAccounts.size(), 'Expected 4 accounts to have premium categories');

        // Verify specific categories
        Map<String, String> accountNameToCategory = new Map<String, String>();
        for (Account acc : updatedAccounts) {
            accountNameToCategory.put(acc.Name, acc.Customer_Segmentation_Premium_Category__c);
        }

        // Test Account 0: High premium Personal Auto -> High
        System.assertEquals('High', accountNameToCategory.get('Test Account 0'), 'Account 0 should have High category');

        // Test Account 1: Medium premium Homeowners -> Medium
        System.assertEquals(
            'Medium',
            accountNameToCategory.get('Test Account 1'),
            'Account 1 should have Medium category'
        );

        // Test Account 2: Low premium Flood -> Low
        System.assertEquals('Low', accountNameToCategory.get('Test Account 2'), 'Account 2 should have Low category');

        // Test Account 3: Multiple policies (Medium + High) -> High
        System.assertEquals('High', accountNameToCategory.get('Test Account 3'), 'Account 3 should have High category');
    }

    /**
     * @description Test the schedulable functionality
     */
    @IsTest
    static void testSchedulableExecution() {
        Test.startTest();

        // Schedule the job
        String cronExpression = '0 0 1 * * ?'; // Daily at 1 AM
        String jobName = 'Test Premium Category Scheduler';

        RI_PremiumCategoryScheduler scheduler = new RI_PremiumCategoryScheduler();
        String jobId = System.schedule(jobName, cronExpression, scheduler);

        Test.stopTest();

        // Verify the job was scheduled
        List<CronTrigger> scheduledJobs = [
            SELECT Id, CronExpression, State
            FROM CronTrigger
            WHERE Id = :jobId
        ];

        System.assertEquals(1, scheduledJobs.size(), 'Job should be scheduled');
        System.assertEquals(cronExpression, scheduledJobs[0].CronExpression, 'Cron expression should match');
    }

    /**
     * @description Test the start method query - now returns all accounts with any policies
     */
    @IsTest
    static void testStartMethodQuery() {
        RI_PremiumCategoryScheduler batchJob = new RI_PremiumCategoryScheduler();

        Test.startTest();
        Database.QueryLocator queryLocator = batchJob.start(null);
        Test.stopTest();

        // Execute the query to verify it returns the expected accounts
        List<Account> accounts = Database.query(queryLocator.getQuery());

        // Should return 5 accounts (all accounts with any policies - active or inactive)
        System.assertEquals(5, accounts.size(), 'Query should return 5 accounts with any policies');
    }

    /**
     * @description Test that accounts without active policies get their categories cleared
     */
    @IsTest
    static void testAccountsWithoutActivePoliciesGetCleared() {
        Test.startTest();

        // Execute the batch job
        RI_PremiumCategoryScheduler batchJob = new RI_PremiumCategoryScheduler();
        Database.executeBatch(batchJob, 200);

        Test.stopTest();

        // Verify accounts with active policies have categories
        List<Account> accountsWithCategories = [
            SELECT Id, Name, Customer_Segmentation_Premium_Category__c
            FROM Account
            WHERE Customer_Segmentation_Premium_Category__c != NULL
            ORDER BY Name
        ];
        System.assertEquals(4, accountsWithCategories.size(), 'Should have 4 accounts with categories');

        // Verify accounts without active policies have null categories
        List<Account> accountsWithoutCategories = [
            SELECT Id, Name, Customer_Segmentation_Premium_Category__c
            FROM Account
            WHERE Customer_Segmentation_Premium_Category__c = NULL
            ORDER BY Name
        ];
        System.assertEquals(2, accountsWithoutCategories.size(), 'Should have 2 account with null category');
        System.assertEquals(
            'Test Account 4',
            accountsWithoutCategories[0].Name,
            'Account 4 should have null category due to expired policy'
        );
    }

    /**
     * @description Test error handling in execute method
     */
    @IsTest
    static void testExecuteMethodErrorHandling() {
        // Create a scheduler instance
        RI_PremiumCategoryScheduler scheduler = new RI_PremiumCategoryScheduler();

        Test.startTest();

        // Test with null scope
        scheduler.execute(null, null);

        // Test with empty scope
        scheduler.execute(null, new List<Account>());

        Test.stopTest();

        // Verify no exceptions were thrown — no DML should occur for null/empty scope inputs
        System.assertEquals(
            0,
            Limits.getDmlStatements(),
            'No DML should occur when executing with null or empty scope'
        );
    }

    /**
     * @description Test the finish method logging
     */
    @IsTest
    static void testFinishMethod() {
        Test.startTest();

        RI_PremiumCategoryScheduler batchJob = new RI_PremiumCategoryScheduler();
        Id jobId = Database.executeBatch(batchJob, 200);

        Test.stopTest();

        // The finish method will be called automatically when the batch completes
        // We can verify the AsyncApexJob record exists
        List<AsyncApexJob> jobs = [
            SELECT Id, Status, NumberOfErrors, JobItemsProcessed, TotalJobItems
            FROM AsyncApexJob
            WHERE Id = :jobId
        ];

        System.assertEquals(1, jobs.size(), 'AsyncApexJob record should exist');
    }
}
