/**
 * @description Test class for RI_PolicyActiveFlagScheduler
 * Tests the batch and schedulable functionality for setting Active_Policy__c flag on VRNA__Policy__c records.
 *
 * @author Sandeep Sigdel
 * @since 2025-01-27
 */
@IsTest
public class RI_PolicyActiveFlagScheduler_TEST {
    // Static variables for test data
    private static Account testAccount;
    private static User producerUser;
    private static User accountManagerUser;
    private static Account carrier;
    private static VRNA__Policy__c basePolicy;

    // Static set of valid statuses matching the main class
    private static final Set<String> VALID_STATUSES = new Set<String>{
        'New',
        'Renewal',
        'Pending Cancellation',
        'Non-Renewed'
    };

    /**
     * @description Sets up test data including users, accounts, and a base policy for testing.
     * This method creates all necessary test records that will be used across multiple test methods.
     */
    @testSetup
    static void setupTestData() {
        // Create required profiles
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }

        // Create Producer and Account Manager users
        producerUser = RI_TestUtility.createUser('Test', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'produceruser@renegadeinsurance.com.test';
        producerUser.Email = 'produceruser@renegadeinsurance.com.test';
        producerUser.VRNA__Producer__c = true;
        producerUser.Id = null;
        insert producerUser;

        accountManagerUser = RI_TestUtility.createUser('Test', 'AccountManager', profileMap.get('RNG Account Manager'));
        accountManagerUser.Username = 'accountmanageruser@renegadeinsurance.com.test';
        accountManagerUser.Email = 'accountmanageruser@renegadeinsurance.com.test';
        accountManagerUser.VRNA__Account_Manager__c = true;
        accountManagerUser.Id = null;
        insert accountManagerUser;

        // Create test account and assign producer/account manager
        testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.VRNA__Primary_Producer__c = producerUser.Id;
        testAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        insert testAccount;

        // Create carrier account
        carrier = RI_TestUtility.createCarrierAccount('Test Carrier');
        insert carrier;

        // Create a base policy
        basePolicy = RI_TestUtility.createPolicy(testAccount.Id, 'New', false);
        basePolicy.VRNA__Effective_Date__c = System.today().addDays(-10);
        basePolicy.VRNA__Expiration_Date__c = System.today().addDays(355);
        basePolicy.CCV_Policy__c = false;
        basePolicy.Active_Policy__c = false;
        basePolicy.VRNA__Policy_Number__c = 'POL-TEST';
        basePolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
        basePolicy.VRNA__Primary_Producer__c = producerUser.Id;
        basePolicy.VRNA__Billing_Company__c = carrier.Id;
        basePolicy.VRNA__Issuing_Carrier__c = carrier.Id;
        basePolicy.Date_Bound__c = System.today();
        basePolicy.VRNA__Address_1__c = '123 Test St';
        basePolicy.VRNA__City__c = 'Test City';
        basePolicy.VRNA__Postal_Code__c = '12345';
        basePolicy.VRNA__State_txt__c = 'CA';
        basePolicy.VRNA__Policy_Issuing_State_picklist__c = 'CA';
        basePolicy.VRNA__Agency_Code__c = 'TEST001';
        basePolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        basePolicy.VRNA__Branch__c = 'Platform';
        basePolicy.VRNA__Billing_Type__c = 'Direct';
        basePolicy.Payment_Type__c = 'Wire Transfer';
        basePolicy.Pay_Mode__c = 'Autopay';
        basePolicy.Approval_Status__c = 'Approved';
        basePolicy.VRNA__Department__c = 'Personal';
        basePolicy.VRNA__Policy_Type__c = 'Homeowners';
        basePolicy.VRNA__Status__c = 'New';
        basePolicy.VRNA__Initial_Premium_Amount__c = 5000;
        basePolicy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_PL')
            .getRecordTypeId();

        basePolicy.Risk_Address__Street__s = '123 Main St';
        basePolicy.Risk_Address__City__s = 'Atlanta';
        basePolicy.Risk_Address__PostalCode__s = '30301';
        basePolicy.Risk_Address__StateCode__s = 'GA';
        insert basePolicy;
    }

    /**
     * @description Clones a policy with proper references to test data.
     * This helper method creates a copy of the base policy with all necessary relationships.
     *
     * @param originalPolicy The original policy to clone
     * @return VRNA__Policy__c The cloned policy with proper references
     */
    private static VRNA__Policy__c clonePolicyWithReference(VRNA__Policy__c originalPolicy) {
        VRNA__Policy__c clonedPolicy = originalPolicy.clone(false, true, false, false);
        clonedPolicy.VRNA__Primary_Producer__c = producerUser.Id;
        clonedPolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
        clonedPolicy.VRNA__Account__c = testAccount.Id;
        clonedPolicy.VRNA__Issuing_Carrier__c = carrier.Id;
        clonedPolicy.VRNA__Billing_Company__c = carrier.Id;
        clonedPolicy.Id = null;
        return clonedPolicy;
    }

    /**
     * @description Re-queries static variables after @testSetup to ensure they are properly initialized.
     * This method retrieves the test data created in setupTestData() for use in individual test methods.
     */
    private static void getTestData() {
        testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com.test' LIMIT 1];
        accountManagerUser = [
            SELECT Id
            FROM User
            WHERE Username = 'accountmanageruser@renegadeinsurance.com.test'
            LIMIT 1
        ];
        carrier = [SELECT Id FROM Account WHERE Name = 'Test Carrier' LIMIT 1];
        basePolicy = [
            SELECT
                Id,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                CCV_Policy__c,
                VRNA__Status__c,
                Active_Policy__c,
                VRNA__Policy_Number__c,
                VRNA__Account_Manager__c,
                VRNA__Primary_Producer__c,
                VRNA__Billing_Company__c,
                VRNA__Issuing_Carrier__c,
                VRNA__Agency__c,
                VRNA__Branch__c,
                Date_Bound__c,
                VRNA__Address_1__c,
                VRNA__City__c,
                VRNA__Postal_Code__c,
                VRNA__State_txt__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__Agency_Code__c,
                VRNA__Billing_Type__c,
                Payment_Type__c,
                Pay_Mode__c,
                RecordTypeId,
                Approval_Status__c,
                VRNA__Department__c,
                VRNA__Policy_Type__c,
                VRNA__Initial_Premium_Amount__c
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'POL-TEST'
            LIMIT 1
        ];
    }

    /**
     * @description Tests basic batch execution functionality.
     * Verifies that a policy meeting activation criteria is properly activated.
     */
    @IsTest
    static void testBasicBatchExecution() {
        getTestData();

        // Create a policy that should be activated
        VRNA__Policy__c policyToActivate = clonePolicyWithReference(basePolicy);
        policyToActivate.VRNA__Status__c = 'New';
        policyToActivate.Active_Policy__c = false;
        policyToActivate.CCV_Policy__c = false;
        policyToActivate.VRNA__Effective_Date__c = System.today().addDays(-1);
        policyToActivate.VRNA__Expiration_Date__c = System.today().addDays(30);
        policyToActivate.VRNA__Policy_Number__c = 'POL-BASIC-1';

        policyToActivate.Risk_Address__Street__s = '123 Main St';
        policyToActivate.Risk_Address__City__s = 'Atlanta';
        policyToActivate.Risk_Address__PostalCode__s = '30301';
        policyToActivate.Risk_Address__StateCode__s = 'GA';
        insert policyToActivate;

        Test.startTest();
        RI_PolicyActiveFlagScheduler batchInstance = new RI_PolicyActiveFlagScheduler();
        Database.executeBatch(batchInstance);
        Test.stopTest();

        // Verify policy was activated
        policyToActivate = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policyToActivate.Id];
        System.assertEquals(true, policyToActivate.Active_Policy__c, 'Policy should be activated');
    }

    /**
     * @description Tests execute method with null policies list.
     * Verifies that the method handles null input gracefully without throwing exceptions.
     */
    @IsTest
    static void testExecuteWithNullPolicies() {
        getTestData();

        Test.startTest();
        RI_PolicyActiveFlagScheduler batchInstance = new RI_PolicyActiveFlagScheduler();
        batchInstance.execute(null, null);
        Test.stopTest();

        System.assertEquals(true, true, 'Execute with null policies should not throw exception');
    }

    /**
     * @description Tests execute method with empty policies list.
     * Verifies that the method handles empty input gracefully without throwing exceptions.
     */
    @IsTest
    static void testExecuteWithEmptyPolicies() {
        getTestData();

        Test.startTest();
        RI_PolicyActiveFlagScheduler batchInstance = new RI_PolicyActiveFlagScheduler();
        batchInstance.execute(null, new List<VRNA__Policy__c>());
        Test.stopTest();

        System.assertEquals(true, true, 'Execute with empty policies should not throw exception');
    }

    /**
     * @description Tests the start method of the batch class.
     * Verifies that the method returns a valid QueryLocator.
     */
    @IsTest
    static void testStartMethod() {
        getTestData();

        Test.startTest();
        RI_PolicyActiveFlagScheduler batchInstance = new RI_PolicyActiveFlagScheduler();
        Database.QueryLocator queryLocator = batchInstance.start(null);
        Test.stopTest();

        System.assertNotEquals(null, queryLocator, 'QueryLocator should not be null');
    }

    /**
     * @description Tests the finish method of the batch class.
     * Verifies that the method executes without throwing exceptions.
     */
    @IsTest
    static void testFinishMethod() {
        getTestData();

        Test.startTest();
        RI_PolicyActiveFlagScheduler batchInstance = new RI_PolicyActiveFlagScheduler();
        batchInstance.finish(null);
        Test.stopTest();

        System.assertEquals(true, true, 'Finish method should execute without exception');
    }

    /**
     * @description Tests the schedulable execute method.
     * Verifies that the schedulable interface properly starts the batch job and processes policies.
     */
    @IsTest
    static void testSchedulableExecute() {
        getTestData();

        // Create a policy to ensure the batch has work to do
        VRNA__Policy__c testPolicy = clonePolicyWithReference(basePolicy);
        testPolicy.VRNA__Status__c = 'New';
        testPolicy.Active_Policy__c = false;
        testPolicy.CCV_Policy__c = false;
        testPolicy.VRNA__Effective_Date__c = System.today().addDays(-1);
        testPolicy.VRNA__Expiration_Date__c = System.today().addDays(30);
        testPolicy.VRNA__Policy_Number__c = 'POL-SCHED-1';

        testPolicy.Risk_Address__Street__s = '123 Main St';
        testPolicy.Risk_Address__City__s = 'Atlanta';
        testPolicy.Risk_Address__PostalCode__s = '30301';
        testPolicy.Risk_Address__StateCode__s = 'GA';
        insert testPolicy;

        Test.startTest();
        RI_PolicyActiveFlagScheduler scheduler = new RI_PolicyActiveFlagScheduler();
        scheduler.execute((SchedulableContext) null);
        Test.stopTest();

        // Verify policy was activated
        testPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];
        System.assertEquals(true, testPolicy.Active_Policy__c, 'Policy should be activated via schedulable execution');
    }

    /**
     * @description Tests deactivation scenarios for policies.
     * Verifies that policies are properly deactivated when they are expired, CCV, or have invalid status.
     */
    @IsTest
    static void testExecuteWithDeactivationScenarios() {
        getTestData();

        // Create policies that should be deactivated
        List<VRNA__Policy__c> deactivationPolicies = new List<VRNA__Policy__c>();

        // 1. Active policy that is expired
        VRNA__Policy__c expiredActive = clonePolicyWithReference(basePolicy);
        expiredActive.VRNA__Status__c = 'New';
        expiredActive.Active_Policy__c = true;
        expiredActive.CCV_Policy__c = false;
        expiredActive.VRNA__Effective_Date__c = System.today().addDays(-30);
        expiredActive.VRNA__Expiration_Date__c = System.today().addDays(-1);
        expiredActive.VRNA__Policy_Number__c = 'POL-DEACT-EXPIRED';
        expiredActive.Risk_Address__Street__s = '123 Main St';
        expiredActive.Risk_Address__City__s = 'Atlanta';
        expiredActive.Risk_Address__PostalCode__s = '30301';
        expiredActive.Risk_Address__StateCode__s = 'GA';
        deactivationPolicies.add(expiredActive);

        // 2. Active CCV policy
        VRNA__Policy__c ccvActive = clonePolicyWithReference(basePolicy);
        ccvActive.VRNA__Status__c = 'New';
        ccvActive.Active_Policy__c = true;
        ccvActive.CCV_Policy__c = true;
        ccvActive.VRNA__Effective_Date__c = System.today().addDays(-10);
        ccvActive.VRNA__Expiration_Date__c = System.today().addDays(10);
        ccvActive.VRNA__Policy_Number__c = 'POL-DEACT-CCV';
        ccvActive.Risk_Address__Street__s = '123 Main St';
        ccvActive.Risk_Address__City__s = 'Atlanta';
        ccvActive.Risk_Address__PostalCode__s = '30301';
        ccvActive.Risk_Address__StateCode__s = 'GA';
        deactivationPolicies.add(ccvActive);

        // 3. Active policy with invalid status
        VRNA__Policy__c invalidStatusActive = clonePolicyWithReference(basePolicy);
        invalidStatusActive.VRNA__Status__c = 'Cancelled';
        invalidStatusActive.Active_Policy__c = true;
        invalidStatusActive.CCV_Policy__c = false;
        invalidStatusActive.VRNA__Effective_Date__c = System.today().addDays(-10);
        invalidStatusActive.VRNA__Expiration_Date__c = System.today().addDays(10);
        invalidStatusActive.VRNA__Policy_Number__c = 'POL-DEACT-INVALID';
        invalidStatusActive.Risk_Address__Street__s = '123 Main St';
        invalidStatusActive.Risk_Address__City__s = 'Atlanta';
        invalidStatusActive.Risk_Address__PostalCode__s = '30301';
        invalidStatusActive.Risk_Address__StateCode__s = 'GA';
        deactivationPolicies.add(invalidStatusActive);

        insert deactivationPolicies;

        Test.startTest();
        RI_PolicyActiveFlagScheduler batchInstance = new RI_PolicyActiveFlagScheduler();
        batchInstance.execute(null, deactivationPolicies);
        Test.stopTest();

        // Verify all policies were deactivated
        List<VRNA__Policy__c> results = [
            SELECT Active_Policy__c, VRNA__Policy_Number__c
            FROM VRNA__Policy__c
            WHERE Id IN :deactivationPolicies
        ];
        for (VRNA__Policy__c p : results) {
            System.assertEquals(
                false,
                p.Active_Policy__c,
                'Policy ' + p.VRNA__Policy_Number__c + ' should be deactivated'
            );
        }
    }

    /**
     * @description Tests mixed scenarios with both activation and deactivation in the same batch.
     * Verifies that the batch correctly handles policies that need to be activated and deactivated simultaneously.
     */
    @IsTest
    static void testExecuteWithMixedScenarios() {
        getTestData();

        List<VRNA__Policy__c> mixedPolicies = new List<VRNA__Policy__c>();

        // Policy to be activated
        VRNA__Policy__c toActivate = clonePolicyWithReference(basePolicy);
        toActivate.VRNA__Status__c = 'New';
        toActivate.Active_Policy__c = false;
        toActivate.CCV_Policy__c = false;
        toActivate.VRNA__Effective_Date__c = System.today().addDays(-1);
        toActivate.VRNA__Expiration_Date__c = System.today().addDays(30);
        toActivate.VRNA__Policy_Number__c = 'POL-MIXED-ACTIVATE';
        toActivate.Risk_Address__Street__s = '123 Main St';
        toActivate.Risk_Address__City__s = 'Atlanta';
        toActivate.Risk_Address__PostalCode__s = '30301';
        toActivate.Risk_Address__StateCode__s = 'GA';
        mixedPolicies.add(toActivate);

        // Policy to be deactivated (expired)
        VRNA__Policy__c toDeactivate = clonePolicyWithReference(basePolicy);
        toDeactivate.VRNA__Status__c = 'New';
        toDeactivate.Active_Policy__c = true;
        toDeactivate.CCV_Policy__c = false;
        toDeactivate.VRNA__Effective_Date__c = System.today().addDays(-30);
        toDeactivate.VRNA__Expiration_Date__c = System.today().addDays(-1);
        toDeactivate.VRNA__Policy_Number__c = 'POL-MIXED-DEACTIVATE';
        toDeactivate.Risk_Address__Street__s = '123 Main St';
        toDeactivate.Risk_Address__City__s = 'Atlanta';
        toDeactivate.Risk_Address__PostalCode__s = '30301';
        toDeactivate.Risk_Address__StateCode__s = 'GA';
        mixedPolicies.add(toDeactivate);

        insert mixedPolicies;

        Test.startTest();
        RI_PolicyActiveFlagScheduler batchInstance = new RI_PolicyActiveFlagScheduler();
        batchInstance.execute(null, mixedPolicies);
        Test.stopTest();

        // Verify results
        List<VRNA__Policy__c> results = [
            SELECT Active_Policy__c, VRNA__Policy_Number__c
            FROM VRNA__Policy__c
            WHERE Id IN :mixedPolicies
        ];
        for (VRNA__Policy__c p : results) {
            if (p.VRNA__Policy_Number__c == 'POL-MIXED-ACTIVATE') {
                System.assertEquals(true, p.Active_Policy__c, 'Policy should be activated');
            } else if (p.VRNA__Policy_Number__c == 'POL-MIXED-DEACTIVATE') {
                System.assertEquals(false, p.Active_Policy__c, 'Policy should be deactivated');
            }
        }
    }

    /**
     * @description Tests all valid statuses to ensure they are properly handled for activation.
     * Verifies that policies with all valid statuses (New, Renewal, Pending Cancellation, Non-Renewed) are activated.
     */
    @IsTest
    static void testAllValidStatuses() {
        getTestData();

        List<String> validStatusList = new List<String>(VALID_STATUSES);
        List<VRNA__Policy__c> statusPolicies = new List<VRNA__Policy__c>();

        for (Integer i = 0; i < validStatusList.size(); i++) {
            VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
            policy.VRNA__Status__c = validStatusList[i];
            policy.Active_Policy__c = false;
            policy.CCV_Policy__c = false;
            policy.VRNA__Effective_Date__c = System.today().addDays(-1);
            policy.VRNA__Expiration_Date__c = System.today().addDays(30);
            policy.VRNA__Policy_Number__c = 'POL-STATUS-' + i;
            policy.Risk_Address__Street__s = '123 Main St';
            policy.Risk_Address__City__s = 'Atlanta';
            policy.Risk_Address__PostalCode__s = '30301';
            policy.Risk_Address__StateCode__s = 'GA';
            statusPolicies.add(policy);
        }

        insert statusPolicies;

        Test.startTest();
        RI_PolicyActiveFlagScheduler batchInstance = new RI_PolicyActiveFlagScheduler();
        batchInstance.execute(null, statusPolicies);
        Test.stopTest();

        // Verify all policies were activated
        List<VRNA__Policy__c> results = [
            SELECT Active_Policy__c, VRNA__Status__c
            FROM VRNA__Policy__c
            WHERE Id IN :statusPolicies
        ];
        for (VRNA__Policy__c p : results) {
            System.assertEquals(
                true,
                p.Active_Policy__c,
                'Policy with status ' + p.VRNA__Status__c + ' should be activated'
            );
        }
    }
}
