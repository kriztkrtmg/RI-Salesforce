/**
 * @description Test class for RI_PolicyActiveFlaggingHelper to verify policy active flagging functionality
 * @author Sandeep Sigdel
 * @group Test Classes
 * @last modified on 2025-01-27
 */
@isTest
private class RI_PolicyActiveFlaggingHelper_TEST {
    // Static variables to store test data
    private static Account testAccount;
    private static User producerUser;
    private static User accountManagerUser;
    private static Account carrier;
    private static VRNA__Policy__c basePolicy;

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

        // Optional: Insert a base policy so `getTestData` can query it
        basePolicy = createBasePolicy();
        basePolicy.VRNA__Account__c = testAccount.Id;
        insert basePolicy;
    }

    /**
     * @description Helper method to create template for policy
     * @return VRNA__Policy__c A base policy with default values for testing
     */
    private static VRNA__Policy__c createBasePolicy() {
        VRNA__Policy__c basePolicy = RI_TestUtility.createPolicy(testAccount.Id, 'New', false);
        basePolicy.VRNA__Effective_Date__c = Date.today().addDays(-10);
        basePolicy.VRNA__Expiration_Date__c = Date.today().addDays(355);
        basePolicy.CCV_Policy__c = false;
        basePolicy.VRNA__Policy_Number__c = 'POL-TEST';
        basePolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
        basePolicy.VRNA__Primary_Producer__c = producerUser.Id;
        basePolicy.VRNA__Billing_Company__c = carrier.Id;
        basePolicy.VRNA__Issuing_Carrier__c = carrier.Id;
        basePolicy.Date_Bound__c = Date.today();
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
        basePolicy.VRNA__Status__c = 'Pre-Qualification';
        // Ensure Risk Address composite fields to satisfy validation rules
        basePolicy.Risk_Address__Street__s = '123 Test St';
        basePolicy.Risk_Address__City__s = 'Test City';
        basePolicy.Risk_Address__PostalCode__s = '12345';
        basePolicy.Risk_Address__StateCode__s = 'CA';
        basePolicy.VRNA__Policy_Issuing_State_picklist__c = 'CA';

        basePolicy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_PL')
            .getRecordTypeId();
        return basePolicy;
    }

    /**
     * @description Helper method to get test data
     */
    private static void getTestData() {
        if (testAccount == null) {
            testAccount = [
                SELECT Id
                FROM Account
                WHERE Name = 'Test Account'
                LIMIT 1
            ];
            producerUser = [
                SELECT Id
                FROM User
                WHERE Username = 'produceruser@renegadeinsurance.com.test'
                LIMIT 1
            ];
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
                    Risk_Address__Street__s,
                    Risk_Address__City__s,
                    Risk_Address__PostalCode__s,
                    Risk_Address__StateCode__s,
                    VRNA__Agency_Code__c,
                    VRNA__Billing_Type__c,
                    Payment_Type__c,
                    Pay_Mode__c,
                    RecordTypeId,
                    Approval_Status__c,
                    VRNA__Department__c,
                    VRNA__Policy_Type__c,
                    VRNA__Target_Premium__c,
                    VRNA__Annualized_Premium__c,
                    VRNA__Initial_Premium_Amount__c
                FROM VRNA__Policy__c
                WHERE VRNA__Policy_Number__c = 'POL-TEST'
                LIMIT 1
            ];
        }
    }

    /**
     * @description Clones a policy while preserving the original Id temporarily,
     * then clears the Id to make it insertable. Useful for referencing the original policy.
     * @param originalPolicy The policy to clone
     * @return VRNA__Policy__c - A new policy record ready for insert with Id copied and cleared
     */
    private static VRNA__Policy__c clonePolicyWithReference(VRNA__Policy__c originalPolicy) {
        // Clone without system fields
        VRNA__Policy__c clonedPolicy = originalPolicy.clone(false, true, false, false);

        clonedPolicy.VRNA__Primary_Producer__c = producerUser.Id;
        clonedPolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
        clonedPolicy.VRNA__Account__c = testAccount.Id;
        clonedPolicy.VRNA__Issuing_Carrier__c = carrier.Id;
        clonedPolicy.VRNA__Billing_Company__c = carrier.Id;

        // Clear Id to ensure it's treated as a new insert
        clonedPolicy.Id = null;
        return clonedPolicy;
    }

    /**
     * @description Test policy with "New" status that should be marked as active
     */
    @isTest
    static void testNewStatusPolicyShouldBeActive() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.VRNA__Status__c = 'New';
        policy.VRNA__Policy_Number__c = 'POL-TEST1';
        insert policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(true, updatedPolicy.Active_Policy__c, 'Policy with New status should be active');
    }

    /**
     * @description Test policy with "Renewal" status that should be marked as active
     */
    @isTest
    static void testRenewalStatusPolicyShouldBeActive() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.VRNA__Status__c = 'Renewal';
        policy.VRNA__Policy_Number__c = 'POL-TEST2';
        insert policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(true, updatedPolicy.Active_Policy__c, 'Policy with Renewal status should be active');
    }

    /**
     * @description Test policy with "Pending Cancellation" status that should be marked as active
     */
    @isTest
    static void testPendingCancellationStatusPolicyShouldBeActive() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.VRNA__Status__c = 'Pending Cancellation';
        policy.VRNA__Policy_Number__c = 'POL-TEST3';
        insert policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(
            true,
            updatedPolicy.Active_Policy__c,
            'Policy with Pending Cancellation status should be active'
        );
    }

    /**
     * @description Test policy with "Non-Renewed" status that should be marked as active
     */
    @isTest
    static void testNonRenewedStatusPolicyShouldBeActive() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.VRNA__Status__c = 'Non-Renewed';
        policy.VRNA__Policy_Number__c = 'POL-TEST4';
        insert policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(true, updatedPolicy.Active_Policy__c, 'Policy with Non-Renewed status should be active');
    }

    /**
     * @description Test policy with invalid status that should not be marked as active
     */
    @isTest
    static void testInvalidStatusPolicyShouldNotBeActive() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.VRNA__Status__c = 'Quoting';
        policy.VRNA__Policy_Number__c = 'POL-TEST5';
        insert policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(false, updatedPolicy.Active_Policy__c, 'Policy with invalid status should not be active');
    }

    /**
     * @description Test policy with future effective date that should not be marked as active
     */
    @isTest
    static void testFutureEffectiveDatePolicyShouldNotBeActive() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.VRNA__Effective_Date__c = Date.today().addDays(30);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(395);
        policy.VRNA__Policy_Number__c = 'POL-TEST6';
        insert policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(
            false,
            updatedPolicy.Active_Policy__c,
            'Policy with future effective date should not be active'
        );
    }

    /**
     * @description Test policy with expired date that should not be marked as active
     */
    @isTest
    static void testExpiredPolicyShouldNotBeActive() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.VRNA__Effective_Date__c = Date.today().addDays(-400);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(-10);
        policy.VRNA__Policy_Number__c = 'POL-TEST7';
        insert policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(false, updatedPolicy.Active_Policy__c, 'Policy with expired date should not be active');
    }

    /**
     * @description Test CCV policy that should not be marked as active
     */
    @isTest
    static void testCCVPolicyShouldNotBeActive() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.CCV_Policy__c = true; // CCV policy
        policy.VRNA__Policy_Number__c = 'POL-TEST8';
        insert policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(false, updatedPolicy.Active_Policy__c, 'CCV policy should not be active');
    }

    /**
     * @description Test policy update from active to inactive conditions
     */
    @isTest
    static void testPolicyUpdateToInactiveConditions() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.VRNA__Policy_Number__c = 'POL-TEST9';
        insert policy;

        // Create old policy record for update scenario
        VRNA__Policy__c oldPolicy = policy.clone();
        oldPolicy.Id = policy.Id;

        // Update policy to inactive conditions
        policy.VRNA__Effective_Date__c = Date.today().addDays(30);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(395);
        update policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(
            new List<VRNA__Policy__c>{ oldPolicy },
            new List<VRNA__Policy__c>{ policy }
        );
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(false, updatedPolicy.Active_Policy__c, 'Policy should not be active after update');
    }

    /**
     * @description Test that no evaluation occurs when no relevant fields change
     */
    @isTest
    static void testNoEvaluationWhenNoRelevantFieldsChange() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.VRNA__Policy_Number__c = 'POL-TEST10';
        insert policy;

        // Create old policy record with same values
        VRNA__Policy__c oldPolicy = policy.clone();
        oldPolicy.Id = policy.Id;

        // Set initial active status
        policy.Active_Policy__c = true;
        update policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(
            new List<VRNA__Policy__c>{ oldPolicy },
            new List<VRNA__Policy__c>{ policy }
        );
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(
            true,
            updatedPolicy.Active_Policy__c,
            'Policy should remain active when non-relevant fields change'
        );
    }

    /**
     * @description Test empty list handling
     */
    @isTest
    static void testEmptyListHandling() {
        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, new List<VRNA__Policy__c>());
        Test.stopTest();

        // Should complete without errors — verify no policies were inadvertently modified
        List<VRNA__Policy__c> modifiedPolicies = [SELECT Id FROM VRNA__Policy__c WHERE Active_Policy__c = TRUE];
        System.assertEquals(
            0,
            modifiedPolicies.size(),
            'No policy records should be flagged as active when an empty list is passed'
        );
    }

    /**
     * @description Test null list handling
     */
    @isTest
    static void testNullListHandling() {
        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, null);
        Test.stopTest();

        // Should complete without errors — verify no policies were inadvertently modified
        List<VRNA__Policy__c> modifiedPoliciesNull = [SELECT Id FROM VRNA__Policy__c WHERE Active_Policy__c = TRUE];
        System.assertEquals(
            0,
            modifiedPoliciesNull.size(),
            'No policy records should be flagged as active when null is passed'
        );
    }

    /**
     * @description Test policy with null effective date that should not be active
     */
    @isTest
    static void testPolicyWithNullEffectiveDateShouldNotBeActive() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.VRNA__Policy_Number__c = 'POL-TEST11';
        policy.VRNA__Effective_Date__c = null;
        insert policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(
            false,
            updatedPolicy.Active_Policy__c,
            'Policy with null effective date should not be active'
        );
    }

    /**
     * @description Test policy with null expiration date that should not be active
     */
    @isTest
    static void testPolicyWithNullExpirationDateShouldNotBeActive() {
        getTestData();

        VRNA__Policy__c policy = clonePolicyWithReference(basePolicy);
        policy.VRNA__Policy_Number__c = 'POL-TEST12';
        policy.VRNA__Expiration_Date__c = null;
        insert policy;

        Test.startTest();
        RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [SELECT Active_Policy__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(
            false,
            updatedPolicy.Active_Policy__c,
            'Policy with null expiration date should not be active'
        );
    }
}
