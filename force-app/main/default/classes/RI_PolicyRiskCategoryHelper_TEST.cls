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
    static void testEvaluateHighestRiskCategoryAllFlags() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            testPolicy.Carrier_Related_Risk__c = 'Carrier_Non_Renewal';
            update testPolicy;
            Test.stopTest();

            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals('Critical', updatedPolicy.Risk_Category__c, 'Should update to Critical');
        }
    }

    @isTest
    static void testEvaluateHighestRiskCategoryHigh() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            testPolicy.People_Related_Risk__c = 'Inactive_Producer';
            update testPolicy;
            Test.stopTest();

            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals('High', updatedPolicy.Risk_Category__c, 'Should update to High');
        }
    }

    @isTest
    static void testEvaluateHighestRiskCategoryModerate() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            testPolicy.Payment_Related_Risk__c = 'Premium_Increase_15_to_24';
            update testPolicy;
            Test.stopTest();

            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals('Moderate', updatedPolicy.Risk_Category__c, 'Should update to Moderate');
        }
    }

    @isTest
    static void testEvaluateHighestRiskCategoryLow() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            testPolicy.Payment_Related_Risk__c = 'Premium_Increase_0_to_14';
            update testPolicy;
            Test.stopTest();

            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals('Low', updatedPolicy.Risk_Category__c, 'Should update to Low');
        }
    }

    @isTest
    static void testEvaluateHighestRiskCategoryMultipleFlags() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            // Set a High and a Moderate flag
            testPolicy.Payment_Related_Risk__c = 'Premium_Increase_0_to_14';
            testPolicy.Claims_Related_Risk__c = 'Recent_Claims_Filed';
            update testPolicy;
            Test.stopTest();

            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            // High should take precedence
            System.assertEquals(
                'Low',
                updatedPolicy.Risk_Category__c,
                'Should update to Low due to precedence, and Recent_Claims_Filed ignored for Homeowners'
            );
        }
    }

    @isTest
    static void testEvaluateHighestRiskCategoryNoFlags() {
        setupTestData();
        System.runAs(testUser) {
            Test.startTest();
            VRNA__Policy__c testPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :testAccount.Id
                LIMIT 1
            ];
            // Clear all risk fields
            testPolicy.Carrier_Related_Risk__c = null;
            testPolicy.Claims_Related_Risk__c = null;
            testPolicy.Coverage_Related_Risk__c = null;
            testPolicy.Documents_Related_Risk__c = null;
            testPolicy.Engagement_Related_Risk__c = null;
            testPolicy.Payment_Related_Risk__c = null;
            testPolicy.People_Related_Risk__c = null;
            testPolicy.Risk_Profile_Related_Risk__c = null;
            update testPolicy;
            Test.stopTest();

            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Risk_Category__c
                FROM VRNA__Policy__c
                WHERE Id = :testPolicy.Id
            ];
            System.assertEquals(null, updatedPolicy.Risk_Category__c, 'Should be null if no flags are set');
        }
    }
}
