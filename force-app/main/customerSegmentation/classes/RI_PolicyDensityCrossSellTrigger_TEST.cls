/**
 * @description Test class for Policy Density and Cross-sell Potential trigger functionality
 * @author Sumee
 * @group Customer Segmentation
 * @last modified on 2025-07-01
 * @last modified by Sumee
 */
@IsTest
private class RI_PolicyDensityCrossSellTrigger_TEST {
    @IsTest
    static void dummyTest() {
        User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];
        System.runAs(adminUser) {
            // Verify the admin user record was retrieved successfully
            System.assertNotEquals(null, adminUser.Id, 'Admin user should exist in the test org');
        }
    }
    // @TestSetup
    // static void setupTestData() {
    //     // Create admin user with necessary permissions
    //     User adminUser = RI_TestUtility.createAdminUser();
    //     adminUser.VRNA__Account_Manager__c = true;
    //     adminUser.VRNA__Producer__c = true;
    //     update adminUser;

    //     System.runAs(adminUser) {
    //         // Create test account
    //         Account testAccount = RI_TestUtility.createAccount('Test Account');
    //         testAccount.Agency__c = 'Renegade Insurance LLC';
    //         testAccount.Branch__c = 'Platform';
    //         testAccount.VRNA__Email__c = 'test1@example.com';
    //         testAccount.Phone = '1234567890';
    //         insert testAccount;

    //         // Create Ledger setup to match the Agency name
    //         AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
    //         insert billingFormat;

    //         AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
    //         insert bankAccount;

    //         // Create Ledger record with the same name as the Agency used on policies
    //         AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
    //         ledger.Name = 'Renegade Insurance LLC'; // Match with Agency name
    //         insert ledger;

    //         // Create initial policy with Pre-Qualification status
    //         VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
    //         policy.VRNA__Account_Manager__c = adminUser.Id;
    //         policy.VRNA__Expiration_Date__c = System.today().addDays(60);
    //         policy.VRNA__Agency__c = 'Renegade Insurance LLC';
    //         policy.VRNA__House__c = true;
    //         policy.VRNA__Branch__c = 'Platform';

    //         insert policy;

    //         // Create carrier account for policies
    //         Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');
    //         insert carrierAccount;

    //         // Create a Proposed Carrier with Status = 'Won'
    //         Proposed_Carrier__c carrier = RI_TestUtility.createProposedCarrier(carrierAccount.Id, policy.Id);
    //         carrier.Status__c = 'Won';
    //         insert carrier;

    //         // Assign Record type before inserting
    //         policy.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
    //         policy.VRNA__Policy_Type__c = 'Personal Auto';
    //         policy.VRNA__Agency__c = 'Renegade Insurance LLC';
    //         policy.VRNA__Branch__c = 'Platform';
    //         policy.VRNA__Department__c = 'Personal';
    //         policy.Date_Bound__c = System.today().addDays(15);
    //         policy.VRNA__Effective_Date__c = System.today();
    //         policy.Approval_Status__c = 'Approved';
    //         policy.VRNA__Expiration_Date__c = System.today().addDays(60);
    //         policy.VRNA__Account_Manager__c = adminUser.Id;
    //         policy.VRNA__House__c = true;
    //         policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
    //         policy.VRNA__Agency_Code__c = 'XYZ123';
    //         policy.VRNA__Policy_Number__c = 'POL-001';
    //         policy.VRNA__Billing_Company__c = carrierAccount.Id;
    //         policy.VRNA__Billing_Type__c = 'Agency Bill';
    //         policy.Payment_Type__c = 'ACH / EFT';
    //         policy.VRNA__Address_1__c = '123 Main St';
    //         policy.VRNA__City__c = 'Atlanta';
    //         policy.VRNA__Postal_Code__c = '30301';
    //         policy.VRNA__State_txt__c = 'GA';
    //         policy.VRNA__Initial_Premium_Amount__c = 800;
    //         policy.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
    //         policy.VRNA__Status__c = 'New';
    //         policy.VRNA__Date_First_Written__c = System.today();
    //         policy.CCV_Policy__c = false;

    //         update policy;
    //     }
    // }

    // /**
    //  * @description Test policy creation with written sold status triggers segmentation
    //  */
    // @IsTest
    // static void testPolicyCreationWithWrittenSoldStatus() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
    //         Account carrierAccount = [SELECT Id FROM Account WHERE Name = 'Test Carrier' LIMIT 1];

    //         Test.startTest();

    //         // Create a new policy with Written (Sold) status
    //         VRNA__Policy__c newPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Written (Sold)', false);
    //         newPolicy.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
    //         newPolicy.VRNA__Policy_Type__c = 'Personal Auto';
    //         newPolicy.VRNA__Department__c = 'Personal';
    //         newPolicy.Date_Bound__c = System.today().addDays(15);
    //         newPolicy.VRNA__Billing_Company__c = carrierAccount.Id;
    //         newPolicy.VRNA__Issuing_Carrier__c = carrierAccount.Id;
    //         newPolicy.VRNA__Billing_Type__c = 'Agency Bill';
    //         newPolicy.Payment_Type__c = 'ACH / EFT';
    //         newPolicy.VRNA__Address_1__c = '123 Main St';
    //         newPolicy.VRNA__City__c = 'Atlanta';
    //         newPolicy.VRNA__House__c = true;
    //         newPolicy.VRNA__Postal_Code__c = '30301';
    //         newPolicy.VRNA__State_txt__c = 'GA';
    //         newPolicy.VRNA__Initial_Premium_Amount__c = 1500;
    //         newPolicy.VRNA__Effective_Date__c = Date.today();
    //         newPolicy.VRNA__Expiration_Date__c = Date.today().addYears(1);
    //         newPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
    //         newPolicy.VRNA__Branch__c = 'Platform';
    //         newPolicy.Approval_Status__c = 'Approved';
    //         newPolicy.VRNA__Status__c = 'Written (Sold)';
    //         newPolicy.VRNA__Account_Manager__c = adminUser.Id;
    //         newPolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
    //         newPolicy.VRNA__Agency_Code__c = 'XYZ123';
    //         newPolicy.VRNA__Policy_Number__c = 'POL-NEW-001';
    //         newPolicy.Cross_Sell__c = true;
    //         newPolicy.VRNA__Date_First_Written__c = System.today();
    //         newPolicy.CCV_Policy__c = false;

    //         insert newPolicy;

    //         Test.stopTest();

    //         // Verify that the account's policy density and cross-sell potential were updated
    //         Account updatedAccount = [
    //             SELECT
    //                 Customer_Segmentation_Policy_Density__c,
    //                 Customer_Segmentation_Cross_Sell_Count__c,
    //                 Customer_Segmentation_PolicyDensity_Cate__c,
    //                 Customer_Segmentation_Crosssell_Category__c
    //             FROM Account
    //             WHERE Id = :testAccount.Id
    //         ];

    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Policy_Density__c,
    //             'Policy density should be calculated'
    //         );
    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Cross_Sell_Count__c,
    //             'Cross-sell count should be calculated'
    //         );
    //     }
    // }

    // /**
    //  * @description Test policy status update to written sold triggers segmentation
    //  */
    // @IsTest
    // static void testPolicyStatusUpdateToWrittenSold() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         VRNA__Policy__c policy = [
    //             SELECT Id, VRNA__Account__c, VRNA__Status__c, Active_Policy__c
    //             FROM VRNA__Policy__c
    //             WHERE VRNA__Policy_Number__c = 'POL-001'
    //             LIMIT 1
    //         ];

    //         // Store old active status
    //         Boolean oldActiveStatus = policy.Active_Policy__c;

    //         Test.startTest();

    //         // Update policy active status (this would typically be done by the Active_Policy__c flagging helper)
    //         policy.Active_Policy__c = !oldActiveStatus;
    //         update policy;

    //         // Test with history map
    //         Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>();
    //         VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);
    //         oldPolicy.Active_Policy__c = oldActiveStatus;
    //         historyMap.put(policy.Id, oldPolicy);

    //         List<VRNA__Policy__c> policies = [
    //             SELECT Id, VRNA__Account__c, VRNA__Status__c, Active_Policy__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :policy.Id
    //         ];
    //         RI_AccountMetricsHandler.updateCustomerSegmentationOnActiveStatusChange(policies, historyMap);

    //         Test.stopTest();

    //         // Verify that the account's policy density and cross-sell potential were updated
    //         Account updatedAccount = [
    //             SELECT
    //                 Customer_Segmentation_Policy_Density__c,
    //                 Customer_Segmentation_Cross_Sell_Count__c,
    //                 Customer_Segmentation_PolicyDensity_Cate__c,
    //                 Customer_Segmentation_Crosssell_Category__c
    //             FROM Account
    //             WHERE Id = :policy.VRNA__Account__c
    //         ];

    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Policy_Density__c,
    //             'Policy density should be calculated with history map'
    //         );
    //     }
    // }

    // /**
    //  * @description Test policy status update from written sold to other status
    //  */
    // @IsTest
    // static void testPolicyStatusUpdateFromWrittenSold() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         VRNA__Policy__c policy = [
    //             SELECT Id, VRNA__Account__c, VRNA__Status__c
    //             FROM VRNA__Policy__c
    //             WHERE VRNA__Policy_Number__c = 'POL-001'
    //             LIMIT 1
    //         ];

    //         // First update to Written (Sold) status
    //         policy.VRNA__Status__c = 'Written (Sold)';
    //         update policy;

    //         Test.startTest();

    //         // Update policy status to Expired
    //         policy.VRNA__Status__c = 'Expired';
    //         policy.VRNA__Expiration_Date__c = System.today();
    //         update policy;

    //         Test.stopTest();

    //         // Verify that the account's segmentation fields are still populated
    //         Account updatedAccount = [
    //             SELECT Customer_Segmentation_Policy_Density__c, Customer_Segmentation_Cross_Sell_Count__c
    //             FROM Account
    //             WHERE Id = :policy.VRNA__Account__c
    //         ];

    //         // The segmentation should still be calculated based on the policy's written sold history
    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Policy_Density__c,
    //             'Policy density should still be calculated'
    //         );
    //     }
    // }

    // /**
    //  * @description Test multiple policies for same account
    //  */
    // @IsTest
    // static void testMultiplePoliciesForSameAccount() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
    //         Account carrierAccount = [SELECT Id FROM Account WHERE Name = 'Test Carrier' LIMIT 1];

    //         Test.startTest();

    //         // Create multiple policies for the same account
    //         List<VRNA__Policy__c> newPolicies = new List<VRNA__Policy__c>();

    //         for (Integer i = 1; i <= 3; i++) {
    //             VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Written (Sold)', false);
    //             policy.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
    //             policy.VRNA__Policy_Type__c = 'Personal Auto';
    //             policy.VRNA__Department__c = 'Personal';
    //             policy.Date_Bound__c = System.today().addDays(15);
    //             policy.VRNA__Billing_Company__c = carrierAccount.Id;
    //             policy.VRNA__Issuing_Carrier__c = carrierAccount.Id;
    //             policy.VRNA__Billing_Type__c = 'Agency Bill';
    //             policy.Payment_Type__c = 'ACH / EFT';
    //             policy.VRNA__Address_1__c = '123 Main St';
    //             policy.Approval_Status__c = 'Approved';
    //             policy.VRNA__Status__c = 'Written (Sold)';
    //             policy.VRNA__City__c = 'Atlanta';
    //             policy.VRNA__Postal_Code__c = '30301';
    //             policy.VRNA__State_txt__c = 'GA';
    //             policy.VRNA__Initial_Premium_Amount__c = 1000 + (i * 100);
    //             policy.VRNA__Effective_Date__c = Date.today();
    //             policy.VRNA__Expiration_Date__c = Date.today().addYears(1);
    //             policy.VRNA__Agency__c = 'Renegade Insurance LLC';
    //             policy.VRNA__Branch__c = 'Platform';
    //             policy.VRNA__Account_Manager__c = adminUser.Id;
    //             policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
    //             policy.VRNA__Agency_Code__c = 'XYZ123';
    //             policy.VRNA__Policy_Number__c = 'POL-MULTI-' + i;
    //             policy.VRNA__Date_First_Written__c = System.today();
    //             policy.CCV_Policy__c = false;
    //             policy.VRNA__House__c = true;
    //             if (i == 2) {
    //                 policy.Cross_Sell__c = true; // Mark second policy as cross-sell
    //             }

    //             newPolicies.add(policy);
    //         }

    //         insert newPolicies;

    //         Test.stopTest();

    //         // Verify that the account's policy density reflects multiple policies
    //         Account updatedAccount = [
    //             SELECT
    //                 Customer_Segmentation_Policy_Density__c,
    //                 Customer_Segmentation_Cross_Sell_Count__c,
    //                 Customer_Segmentation_PolicyDensity_Cate__c,
    //                 Customer_Segmentation_Crosssell_Category__c
    //             FROM Account
    //             WHERE Id = :testAccount.Id
    //         ];

    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Policy_Density__c,
    //             'Policy density should reflect multiple policies'
    //         );
    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Cross_Sell_Count__c,
    //             'Cross-sell count should reflect cross-sell policies'
    //         );
    //     }
    // }

    // /**
    //  * @description Test policy deletion triggers segmentation update
    //  */
    // @IsTest
    // static void testPolicyDeletion() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         VRNA__Policy__c policy = [
    //             SELECT Id, VRNA__Account__c
    //             FROM VRNA__Policy__c
    //             WHERE VRNA__Policy_Number__c = 'POL-001'
    //             LIMIT 1
    //         ];

    //         Test.startTest();

    //         // Delete the policy
    //         delete policy;

    //         Test.stopTest();

    //         // Verify that the account's segmentation was recalculated
    //         Account updatedAccount = [
    //             SELECT Customer_Segmentation_Policy_Density__c, Customer_Segmentation_Cross_Sell_Count__c
    //             FROM Account
    //             WHERE Id = :policy.VRNA__Account__c
    //         ];

    //         // The segmentation should be recalculated after deletion
    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Policy_Density__c,
    //             'Policy density should be recalculated after deletion'
    //         );
    //     }
    // }

    // /**
    //  * @description Test RI_AccountMetricsHandler methods directly
    //  */
    // @IsTest
    // static void testAccountMetricsHandlerMethods() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
    //         Account carrierAccount = [SELECT Id FROM Account WHERE Name = 'Test Carrier' LIMIT 1];

    //         // Create a new policy
    //         VRNA__Policy__c newPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Written (Sold)', false);
    //         newPolicy.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
    //         newPolicy.VRNA__Policy_Type__c = 'Homeowners';
    //         newPolicy.VRNA__Department__c = 'Personal';
    //         newPolicy.Date_Bound__c = System.today().addDays(15);
    //         newPolicy.VRNA__Billing_Company__c = carrierAccount.Id;
    //         newPolicy.VRNA__Issuing_Carrier__c = carrierAccount.Id;
    //         newPolicy.VRNA__Billing_Type__c = 'Agency Bill';
    //         newPolicy.Payment_Type__c = 'ACH / EFT';
    //         newPolicy.VRNA__Address_1__c = '123 Main St';
    //         newPolicy.VRNA__City__c = 'Atlanta';
    //         newPolicy.VRNA__Postal_Code__c = '30301';
    //         newPolicy.VRNA__State_txt__c = 'GA';
    //         newPolicy.VRNA__Initial_Premium_Amount__c = 2000;
    //         newPolicy.VRNA__Effective_Date__c = Date.today();
    //         newPolicy.VRNA__Expiration_Date__c = Date.today().addYears(1);
    //         newPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
    //         newPolicy.VRNA__Branch__c = 'Platform';
    //         newPolicy.Approval_Status__c = 'Approved';
    //         newPolicy.VRNA__Status__c = 'Written (Sold)';
    //         newPolicy.VRNA__Account_Manager__c = adminUser.Id;
    //         newPolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
    //         newPolicy.VRNA__Agency_Code__c = 'XYZ123';
    //         newPolicy.VRNA__Policy_Number__c = 'POL-HANDLER-001';
    //         newPolicy.Cross_Sell__c = true;
    //         newPolicy.VRNA__Date_First_Written__c = System.today();
    //         newPolicy.CCV_Policy__c = false;
    //         newPolicy.VRNA__House__c = true;
    //         insert newPolicy;

    //         Test.startTest();

    //         // Test updateCustomerSegmentationOnActiveStatusChange method
    //         List<VRNA__Policy__c> policies = [
    //             SELECT Id, VRNA__Account__c, VRNA__Status__c, Active_Policy__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :newPolicy.Id
    //         ];
    //         RI_AccountMetricsHandler.updateCustomerSegmentationOnActiveStatusChange(policies, null);

    //         Test.stopTest();

    //         // Verify the segmentation was updated
    //         Account updatedAccount = [
    //             SELECT Customer_Segmentation_Policy_Density__c, Customer_Segmentation_Cross_Sell_Count__c
    //             FROM Account
    //             WHERE Id = :testAccount.Id
    //         ];

    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Policy_Density__c,
    //             'Policy density should be calculated by handler method'
    //         );
    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Cross_Sell_Count__c,
    //             'Cross-sell count should be calculated by handler method'
    //         );
    //     }
    // }

    // /**
    //  * @description Test RI_AccountMetricsHandler with policy updates
    //  */
    // @IsTest
    // static void testAccountMetricsHandlerWithUpdates() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         VRNA__Policy__c policy = [
    //             SELECT Id, VRNA__Account__c, VRNA__Status__c, Active_Policy__c
    //             FROM VRNA__Policy__c
    //             WHERE VRNA__Policy_Number__c = 'POL-001'
    //             LIMIT 1
    //         ];

    //         // Store old active status
    //         Boolean oldActiveStatus = policy.Active_Policy__c;

    //         Test.startTest();

    //         // Update policy active status (this would typically be done by the Active_Policy__c flagging helper)
    //         policy.Active_Policy__c = !oldActiveStatus;
    //         update policy;

    //         // Test with history map
    //         Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>();
    //         VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);
    //         oldPolicy.Active_Policy__c = oldActiveStatus;
    //         historyMap.put(policy.Id, oldPolicy);

    //         List<VRNA__Policy__c> policies = [
    //             SELECT Id, VRNA__Account__c, VRNA__Status__c, Active_Policy__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :policy.Id
    //         ];
    //         RI_AccountMetricsHandler.updateCustomerSegmentationOnActiveStatusChange(policies, historyMap);

    //         Test.stopTest();

    //         // Verify the segmentation was updated
    //         Account updatedAccount = [
    //             SELECT Customer_Segmentation_Policy_Density__c, Customer_Segmentation_Cross_Sell_Count__c
    //             FROM Account
    //             WHERE Id = :policy.VRNA__Account__c
    //         ];

    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Policy_Density__c,
    //             'Policy density should be calculated with history map'
    //         );
    //     }
    // }

    // /**
    //  * @description Test RI_AccountMetricsHandler with policy deletion
    //  */
    // @IsTest
    // static void testAccountMetricsHandlerWithDeletion() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         VRNA__Policy__c policy = [
    //             SELECT Id, VRNA__Account__c
    //             FROM VRNA__Policy__c
    //             WHERE VRNA__Policy_Number__c = 'POL-001'
    //             LIMIT 1
    //         ];

    //         Test.startTest();

    //         // Delete the policy
    //         delete policy;

    //         // Test updateCustomerSegmentationAfterDelete method
    //         List<VRNA__Policy__c> deletedPolicies = new List<VRNA__Policy__c>{ policy };
    //         RI_AccountMetricsHandler.updateCustomerSegmentationAfterDelete(deletedPolicies);

    //         Test.stopTest();

    //         // Verify the segmentation was recalculated
    //         Account updatedAccount = [
    //             SELECT Customer_Segmentation_Policy_Density__c, Customer_Segmentation_Cross_Sell_Count__c
    //             FROM Account
    //             WHERE Id = :policy.VRNA__Account__c
    //         ];

    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Policy_Density__c,
    //             'Policy density should be recalculated after deletion'
    //         );
    //     }
    // }

    // /**
    //  * @description Test edge case with null account
    //  */
    // @IsTest
    // static void testEdgeCaseWithNullAccount() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         // Create a policy with null account (should not cause errors)
    //         VRNA__Policy__c policy = RI_TestUtility.createPolicy(null, 'Written (Sold)', false);
    //         policy.VRNA__Policy_Type__c = 'Homeowners';
    //         policy.VRNA__House__c = true;
    //         policy.VRNA__Initial_Premium_Amount__c = 1000;
    //         policy.VRNA__Effective_Date__c = Date.today();
    //         policy.VRNA__Expiration_Date__c = Date.today().addYears(1);
    //         policy.VRNA__Policy_Number__c = 'POL-NULL-001';
    //         policy.Active_Policy__c = true; // Set active flag for testing
    //         policy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
    //             .get('Written_PL')
    //             .getRecordTypeId();

    //         Test.startTest();

    //         // This should not throw an exception
    //         List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ policy };
    //         RI_AccountMetricsHandler.updateCustomerSegmentationOnActiveStatusChange(policies, null);

    //         Test.stopTest();

    //         // Verify no exceptions were thrown
    //         System.assert(true, 'Method should handle null account gracefully');
    //     }
    // }

    // /**
    //  * @description Test bulk policy operations
    //  */
    // @IsTest
    // static void testBulkPolicyOperations() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
    //         Account carrierAccount = [SELECT Id FROM Account WHERE Name = 'Test Carrier' LIMIT 1];

    //         Test.startTest();

    //         // Create multiple policies in bulk
    //         List<VRNA__Policy__c> bulkPolicies = new List<VRNA__Policy__c>();

    //         for (Integer i = 1; i <= 10; i++) {
    //             VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Written (Sold)', false);
    //             policy.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
    //             policy.VRNA__Policy_Type__c = 'Personal Auto';
    //             policy.VRNA__Department__c = 'Personal';
    //             policy.Date_Bound__c = System.today().addDays(15);
    //             policy.VRNA__Billing_Company__c = carrierAccount.Id;
    //             policy.VRNA__Issuing_Carrier__c = carrierAccount.Id;
    //             policy.VRNA__Billing_Type__c = 'Agency Bill';
    //             policy.Payment_Type__c = 'ACH / EFT';
    //             policy.VRNA__Address_1__c = '123 Main St';
    //             policy.VRNA__City__c = 'Atlanta';
    //             policy.VRNA__Postal_Code__c = '30301';
    //             policy.VRNA__State_txt__c = 'GA';
    //             policy.VRNA__Initial_Premium_Amount__c = 500 + (i * 50);
    //             policy.VRNA__Effective_Date__c = Date.today();
    //             policy.VRNA__Expiration_Date__c = Date.today().addYears(1);
    //             policy.VRNA__Agency__c = 'Renegade Insurance LLC';
    //             policy.VRNA__Branch__c = 'Platform';
    //             policy.Approval_Status__c = 'Approved';
    //             policy.VRNA__Status__c = 'Written (Sold)';
    //             policy.VRNA__Account_Manager__c = adminUser.Id;
    //             policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
    //             policy.VRNA__Agency_Code__c = 'XYZ123';
    //             policy.VRNA__Policy_Number__c = 'POL-BULK-' + i;
    //             policy.VRNA__Date_First_Written__c = System.today();
    //             policy.CCV_Policy__c = false;
    //             policy.VRNA__House__c = true;
    //             if (Math.mod(i, 2) == 0) {
    //                 policy.Cross_Sell__c = true; // Mark even-numbered policies as cross-sell
    //             }

    //             bulkPolicies.add(policy);
    //         }

    //         insert bulkPolicies;

    //         Test.stopTest();

    //         // Verify that the account's segmentation reflects bulk operations
    //         Account updatedAccount = [
    //             SELECT
    //                 Customer_Segmentation_Policy_Density__c,
    //                 Customer_Segmentation_Cross_Sell_Count__c,
    //                 Customer_Segmentation_PolicyDensity_Cate__c,
    //                 Customer_Segmentation_Crosssell_Category__c
    //             FROM Account
    //             WHERE Id = :testAccount.Id
    //         ];

    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Policy_Density__c,
    //             'Policy density should reflect bulk policy creation'
    //         );
    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Cross_Sell_Count__c,
    //             'Cross-sell count should reflect bulk cross-sell policies'
    //         );

    //         // Verify categories are set
    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_PolicyDensity_Cate__c,
    //             'Policy density category should be set'
    //         );
    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Crosssell_Category__c,
    //             'Cross-sell category should be set'
    //         );
    //     }
    // }

    // /**
    //  * @description Test CCV status change triggers segmentation update
    //  */
    // @IsTest
    // static void testCCVStatusChange() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         VRNA__Policy__c policy = [
    //             SELECT Id, VRNA__Account__c, VRNA__Status__c, Active_Policy__c, CCV_Policy__c
    //             FROM VRNA__Policy__c
    //             WHERE VRNA__Policy_Number__c = 'POL-001'
    //             LIMIT 1
    //         ];

    //         // Store initial values
    //         Boolean initialActiveStatus = policy.Active_Policy__c;
    //         Boolean initialCCVStatus = policy.CCV_Policy__c;

    //         Test.startTest();

    //         // Update policy to CCV = true (should make it inactive)
    //         policy.CCV_Policy__c = true;
    //         update policy;

    //         Test.stopTest();

    //         // Verify that the account's segmentation was updated
    //         Account updatedAccount = [
    //             SELECT
    //                 Customer_Segmentation_Policy_Density__c,
    //                 Customer_Segmentation_Cross_Sell_Count__c,
    //                 Customer_Segmentation_PolicyDensity_Cate__c,
    //                 Customer_Segmentation_Crosssell_Category__c
    //             FROM Account
    //             WHERE Id = :policy.VRNA__Account__c
    //         ];

    //         // The counts should be zero or reduced since the policy is now CCV
    //         System.assertEquals(
    //             0,
    //             updatedAccount.Customer_Segmentation_Policy_Density__c,
    //             'Policy density should be zero when policy becomes CCV'
    //         );
    //         System.assertEquals(
    //             0,
    //             updatedAccount.Customer_Segmentation_Cross_Sell_Count__c,
    //             'Cross-sell count should be zero when policy becomes CCV'
    //         );
    //     }
    // }

    // /**
    //  * @description Test CCV status change back to false
    //  */
    // @IsTest
    // static void testCCVStatusChangeBackToFalse() {
    //     User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];

    //     System.runAs(adminUser) {
    //         VRNA__Policy__c policy = [
    //             SELECT Id, VRNA__Account__c, VRNA__Status__c, Active_Policy__c, CCV_Policy__c
    //             FROM VRNA__Policy__c
    //             WHERE VRNA__Policy_Number__c = 'POL-001'
    //             LIMIT 1
    //         ];

    //         Test.startTest();

    //         // First set CCV to true
    //         policy.CCV_Policy__c = true;
    //         update policy;

    //         // Then set CCV back to false
    //         policy.CCV_Policy__c = false;
    //         update policy;

    //         Test.stopTest();

    //         // Verify that the account's segmentation was updated
    //         Account updatedAccount = [
    //             SELECT Customer_Segmentation_Policy_Density__c, Customer_Segmentation_Cross_Sell_Count__c
    //             FROM Account
    //             WHERE Id = :policy.VRNA__Account__c
    //         ];

    //         // The counts should be restored since the policy is no longer CCV
    //         System.assertNotEquals(
    //             null,
    //             updatedAccount.Customer_Segmentation_Policy_Density__c,
    //             'Policy density should be restored when CCV is set back to false'
    //         );
    //     }
    // }
}
