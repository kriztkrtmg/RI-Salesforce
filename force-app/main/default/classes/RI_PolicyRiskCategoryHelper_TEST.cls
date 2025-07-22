@IsTest
public with sharing class RI_PolicyRiskCategoryHelper_TEST {
    // Record type constants
    @TestVisible
    static final Id POLICY_PROSPECTIVE_PL = RI_TestUtility.POLICY_PERSONAL_RT_ID;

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
            insert testAccount;

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policy.RecordTypeId = POLICY_PROSPECTIVE_PL;
            policy.VRNA__Status__c = 'Pre-Qualification';
            policy.VRNA__Effective_Date__c = Date.today();
            policy.VRNA__Expiration_Date__c = Date.today().addDays(30);
            policy.Policy_Term__c = 'Other';
            policy.VRNA__Policy_Type__c = 'Homeowners';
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
            insert policy;
        }
    }

    @isTest
    static void testSchedulerCriticalRiskCategory() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();

            // Update policy with Critical risk flag
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            testPolicy.Carrier_Related_Risk__c = 'Carrier_Non_Renewal';
            update testPolicy;

            // Execute the scheduler
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify the risk category was updated
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals('Critical', updatedPolicy.Risk_Category__c, 'Should update to Critical');
        }
    }

    @isTest
    static void testSchedulerHighRiskCategory() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();

            // Update policy with High risk flag
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            testPolicy.People_Related_Risk__c = 'Inactive_Producer';
            update testPolicy;

            // Execute the scheduler
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify the risk category was updated
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals('High', updatedPolicy.Risk_Category__c, 'Should update to High');
        }
    }

    @isTest
    static void testSchedulerModerateRiskCategory() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();

            // Update policy with Moderate risk flag
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            testPolicy.Payment_Related_Risk__c = 'Premium_Increase_15_to_24';
            update testPolicy;

            // Execute the scheduler
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify the risk category was updated
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals('Moderate', updatedPolicy.Risk_Category__c, 'Should update to Moderate');
        }
    }

    @isTest
    static void testSchedulerLowRiskCategory() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();

            // Update policy with Low risk flag
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            testPolicy.Payment_Related_Risk__c = 'Premium_Increase_0_to_14';
            update testPolicy;

            // Execute the scheduler
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify the risk category was updated
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals('Low', updatedPolicy.Risk_Category__c, 'Should update to Low');
        }
    }

    @isTest
    static void testSchedulerMultipleRiskFlags() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();

            // Update policy with multiple risk flags
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            // Set a Low and a High flag
            testPolicy.Payment_Related_Risk__c = 'Premium_Increase_0_to_14';
            testPolicy.People_Related_Risk__c = 'Inactive_Producer';
            update testPolicy;

            // Execute the scheduler
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify the risk category was updated (High should take precedence)
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals('High', updatedPolicy.Risk_Category__c, 'Should update to High due to precedence');
        }
    }

    @isTest
    static void testSchedulerNoRiskFlags() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();

            // Clear all risk fields
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            testPolicy.Carrier_Related_Risk__c = null;
            testPolicy.Claims_Related_Risk__c = null;
            testPolicy.Coverage_Related_Risk__c = null;
            testPolicy.Documents_Related_Risk__c = null;
            testPolicy.Engagement_Related_Risk__c = null;
            testPolicy.Payment_Related_Risk__c = null;
            testPolicy.People_Related_Risk__c = null;
            testPolicy.Risk_Profile_Related_Risk__c = null;
            update testPolicy;

            // Execute the scheduler
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify the risk category is null
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals(null, updatedPolicy.Risk_Category__c, 'Should be null if no flags are set');
        }
    }

    @isTest
    static void testSchedulerPersonalAutoClaimsFlagIgnored() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();

            // Update policy to Personal Auto and set Claims flag
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            testPolicy.VRNA__Policy_Type__c = 'Personal Auto';
            testPolicy.Claims_Related_Risk__c = 'Recent_Claims_Filed';
            update testPolicy;

            // Execute the scheduler
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify the risk category is null (Recent_Claims_Filed should be ignored for Personal Auto)
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals(
                null,
                updatedPolicy.Risk_Category__c,
                'Should be null as Recent_Claims_Filed is ignored for Personal Auto'
            );
        }
    }

    @isTest
    static void testSchedulerBatchProcessing() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();

            // Create multiple policies with different risk flags
            List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();

            // Policy 1 - Critical risk
            VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policy1.RecordTypeId = POLICY_PROSPECTIVE_PL;
            policy1.VRNA__Status__c = 'Pre-Qualification';
            policy1.VRNA__Effective_Date__c = Date.today();
            policy1.VRNA__Expiration_Date__c = Date.today().addDays(30);
            policy1.Policy_Term__c = 'Other';
            policy1.VRNA__Policy_Type__c = 'Homeowners';
            policy1.VRNA__Account_Manager__c = testUser.Id;
            policy1.VRNA__Agency__c = 'Renegade Insurance LLC';
            policy1.VRNA__Branch__c = 'Platform';
            policy1.VRNA__Department__c = 'Personal';
            policy1.VRNA__House__c = true;
            policy1.VRNA__Issuing_Carrier__c = billingCompany.Id;
            policy1.Carrier_Related_Risk__c = 'Carrier_Non_Renewal';
            policies.add(policy1);

            // Policy 2 - High risk
            VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            policy2.RecordTypeId = POLICY_PROSPECTIVE_PL;
            policy2.VRNA__Status__c = 'Pre-Qualification';
            policy2.VRNA__Effective_Date__c = Date.today();
            policy2.VRNA__Expiration_Date__c = Date.today().addDays(30);
            policy2.Policy_Term__c = 'Other';
            policy2.VRNA__Policy_Type__c = 'Homeowners';
            policy2.VRNA__Account_Manager__c = testUser.Id;
            policy2.VRNA__Agency__c = 'Renegade Insurance LLC';
            policy2.VRNA__Branch__c = 'Platform';
            policy2.VRNA__Department__c = 'Personal';
            policy2.VRNA__House__c = true;
            policy2.VRNA__Issuing_Carrier__c = billingCompany.Id;
            policy2.People_Related_Risk__c = 'Inactive_Producer';
            policies.add(policy2);

            insert policies;

            // Execute the scheduler
            RI_PolicyRiskFlaggingScheduler scheduler = new RI_PolicyRiskFlaggingScheduler();
            Database.executeBatch(scheduler, 50);

            Test.stopTest();

            // Verify both policies were processed correctly
            List<VRNA__Policy__c> updatedPolicies = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id IN :new Map<Id, VRNA__Policy__c>(policies).keySet()
                ORDER BY Id
            ];

            System.assertEquals(2, updatedPolicies.size(), 'Should have 2 policies');
            System.assertEquals('Critical', updatedPolicies[0].Risk_Category__c, 'First policy should be Critical');
            System.assertEquals('High', updatedPolicies[1].Risk_Category__c, 'Second policy should be High');
        }
    }
}
