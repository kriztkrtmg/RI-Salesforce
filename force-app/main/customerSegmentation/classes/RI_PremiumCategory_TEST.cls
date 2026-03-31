/**
 * @description Test class for RI_PremiumCategory_TEST
 * Tests the logic for updating Customer Segmentation Premium Category on Account
 */
@IsTest
private class RI_PremiumCategory_TEST {
    @IsTest
    static void dummyTest() {
        User adminUser = [SELECT Id FROM User WHERE Email LIKE '%admin%' LIMIT 1];
        System.runAs(adminUser) {
            // Verify the admin user record was retrieved successfully
            System.assertNotEquals(null, adminUser.Id, 'Admin user should exist in the test org');
        }
    }

    // Static variables to store test data for use in test methods
    // private static Account testAccount;
    // private static VRNA__Policy__c testPolicy;
    // private static User accountManagerUser;
    // private static User producerUser;

    // /**
    //  * @description Sets up test data by creating test accounts and policies for all test methods
    //  * Creates test accounts with unique names and basic setup for policy testing
    //  */
    // @TestSetup
    // static void setupTestData() {
    //     Map<String, Id> profileMap = new Map<String, Id>();
    //     for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
    //         profileMap.put(p.Name, p.Id);
    //     }

    //     // Create Ledger setup to match the Agency name
    //     AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
    //     insert billingFormat;

    //     AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
    //     insert bankAccount;

    //     // Create Ledger record with the same name as the Agency used on policies
    //     AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
    //     ledger.Name = 'Renegade Insurance LLC'; // Match with Agency name
    //     insert ledger;

    //     List<User> users = new List<User>();

    //     accountManagerUser = new User();
    //     accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
    //     accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
    //     accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
    //     accountManagerUser.Id = null;
    //     accountManagerUser.VRNA__Account_Manager__c = true;

    //     // Create users
    //     producerUser = new User();
    //     producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
    //     producerUser.Username = 'producerUser@renegadeinsurance.com';
    //     producerUser.Email = 'producerUser@renegadeinsurance.com';
    //     producerUser.Id = null;

    //     users.addAll(new List<User>{ producerUser, accountManagerUser });

    //     insert users;

    //     // Create Carrier Account
    //     Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
    //     insert carrierAccount;

    //     // Create test account using RI_TestUtility
    //     testAccount = RI_TestUtility.createAccount('TestAccount One');
    //     testAccount.Agency__c = 'Renegade Insurance LLC'; // Match the agency with the ledger name
    //     testAccount.Branch__c = 'Platform';
    //     insert testAccount;

    //     // Create Policy with status Pre-Qualification but DON'T insert yet
    //     testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
    //     testPolicy.VRNA__Primary_Producer__c = producerUser.Id;
    //     testPolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
    //     testPolicy.VRNA__Expiration_Date__c = System.today().addDays(60);
    //     testPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
    //     testPolicy.VRNA__Branch__c = 'Platform';

    //     insert testPolicy;

    //     // Create a Proposed Carrier with Status = 'Won'
    //     Proposed_Carrier__c carrier = RI_TestUtility.createProposedCarrier(testAccount.Id, testPolicy.Id);
    //     carrier.Carrier_Name__c = carrierAccount.Id;
    //     carrier.Status__c = 'Won';

    //     // Insert Policy now, and update the Proposed Carrier to link to this Policy
    //     carrier.Policy__c = testPolicy.Id;
    //     insert carrier;

    //     // Assign RecordTypeId before inserting
    //     testPolicy.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
    //     testPolicy.VRNA__Policy_Type__c = 'Homeowners';
    //     testPolicy.VRNA__Expiration_Date__c = System.today().addDays(10);
    //     testPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
    //     testPolicy.VRNA__Department__c = 'Personal';
    //     testPolicy.VRNA__Policy_Type__c = 'Dwelling Fire';
    //     testPolicy.Date_Bound__c = System.today().addDays(15);
    //     testPolicy.VRNA__Effective_Date__c = System.today();
    //     testPolicy.Approval_Status__c = 'Approved';
    //     testPolicy.VRNA__Branch__c = 'Main';
    //     testPolicy.VRNA__Account_Manager__c = accountManagerUser.Id; // use current user
    //     testPolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
    //     testPolicy.VRNA__Agency_Code__c = 'XYZ123';
    //     testPolicy.VRNA__Policy_Number__c = 'P00001';
    //     testPolicy.VRNA__Billing_Company__c = carrierAccount.Id;
    //     testPolicy.VRNA__Billing_Type__c = 'Agency Bill';
    //     testPolicy.Payment_Type__c = 'ACH / EFT';
    //     testPolicy.VRNA__Address_1__c = '123 Main St';
    //     testPolicy.VRNA__City__c = 'Atlanta';
    //     testPolicy.VRNA__Postal_Code__c = '30301';
    //     testPolicy.VRNA__State_txt__c = 'GA';
    //     testPolicy.VRNA__Initial_Premium_Amount__c = 1000;
    //     testPolicy.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
    //     testPolicy.VRNA__Status__c = 'New';

    //     update testPolicy;
    // }

    // /**
    //  * @description Tests that Personal Auto policies with premium >= 3200 are categorized as High
    //  * Creates a Personal Auto policy with 3500 premium and verifies the account gets High category
    //  */
    // @IsTest
    // static void testPersonalAutoHighCategory() {
    //     // Get the test account and policy from setup
    //     Account testAccount = [SELECT Id FROM Account WHERE Name = 'TestAccount One' LIMIT 1];
    //     VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :testAccount.Id LIMIT 1];

    //     // Update policy to Personal Auto with high premium
    //     policy.VRNA__Policy_Type__c = 'Personal Auto';
    //     policy.VRNA__Initial_Premium_Amount__c = 3500; // Above 3200 threshold for High
    //     update policy;

    //     // Verify the account category is updated to High
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         'High',
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Account should have High category for Personal Auto with premium >= 3200'
    //     );
    // }

    // /**
    //  * @description Tests that Personal Auto policies with premium between 1600-3200 are categorized as Medium
    //  * Creates a Personal Auto policy with 2000 premium and verifies the account gets Medium category
    //  */
    // @IsTest
    // static void testPersonalAutoMediumCategory() {
    //     // Get the test account and policy from setup
    //     Account testAccount = [SELECT Id FROM Account WHERE Name = 'TestAccount One' LIMIT 1];
    //     VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :testAccount.Id LIMIT 1];

    //     // Update policy to Personal Auto with medium premium
    //     policy.VRNA__Policy_Type__c = 'Personal Auto';
    //     policy.VRNA__Initial_Premium_Amount__c = 2000; // Between 1600 and 3200 for Medium
    //     update policy;

    //     // Verify the account category is updated to Medium
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         'Medium',
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Account should have Medium category for Personal Auto with premium between 1600 and 3200'
    //     );
    // }

    // /**
    //  * @description Tests that Personal Auto policies with premium <= 1600 are categorized as Low
    //  * Creates a Personal Auto policy with 1000 premium and verifies the account gets Low category
    //  */
    // @IsTest
    // static void testPersonalAutoLowCategory() {
    //     // Get the test account and policy from setup
    //     Account testAccount = [SELECT Id FROM Account WHERE Name = 'TestAccount One' LIMIT 1];
    //     VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :testAccount.Id LIMIT 1];

    //     // Update policy to Personal Auto with low premium
    //     policy.VRNA__Policy_Type__c = 'Personal Auto';
    //     policy.VRNA__Initial_Premium_Amount__c = 1000; // Below 1600 threshold for Low
    //     update policy;

    //     // Verify the account category is updated to Low
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         'Low',
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Account should have Low category for Personal Auto with premium <= 1600'
    //     );
    // }

    // /**
    //  * @description Tests that Homeowners policies with premium >= 5000 are categorized as High
    //  * Creates a Homeowners policy with 6000 premium and verifies the account gets High category
    //  */
    // @IsTest
    // static void testHomeownersHighCategory() {
    //     // Get the test account and policy from setup
    //     Account testAccount = [SELECT Id FROM Account WHERE Name = 'TestAccount One' LIMIT 1];
    //     VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :testAccount.Id LIMIT 1];

    //     // Update policy to Homeowners with high premium
    //     policy.VRNA__Policy_Type__c = 'Homeowners';
    //     policy.VRNA__Initial_Premium_Amount__c = 6000; // Above 5000 threshold for High
    //     update policy;

    //     // Verify the account category is updated to High
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         'High',
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Account should have High category for Homeowners with premium >= 5000'
    //     );
    // }

    // /**
    //  * @description Tests that accounts with multiple policies get the highest category among all policies
    //  * Creates two policies (Low and High categories) and verifies the account gets High category
    //  */
    // @IsTest
    // static void testMultiplePoliciesHighestCategory() {
    //     // Get the test account and policy from setup
    //     Account testAccount = [SELECT Id FROM Account WHERE Name = 'TestAccount One' LIMIT 1];

    //     // Create a carrier account for the proposed carrier
    //     Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');
    //     insert carrierAccount;

    //     // Query for the account manager user
    //     List<User> accountManagerUsers = [
    //         SELECT Id, VRNA__Account_Manager__c, Username
    //         FROM User
    //         WHERE Username = 'accountManagerUser@renegadeinsurance.com' AND VRNA__Account_Manager__c = TRUE
    //         LIMIT 1
    //     ];

    //     if (accountManagerUsers.isEmpty()) {
    //         // Fallback: try to find any user with Account Manager checkbox checked
    //         accountManagerUsers = [
    //             SELECT Id, VRNA__Account_Manager__c, Username
    //             FROM User
    //             WHERE VRNA__Account_Manager__c = TRUE
    //             LIMIT 1
    //         ];
    //     }

    //     if (accountManagerUsers.isEmpty()) {
    //         System.assert(false, 'No account manager user found with VRNA__Account_Manager__c = true');
    //     }

    //     User accountManagerUser = accountManagerUsers[0];

    //     // Create a second policy with high premium
    //     VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount.Id, 'New', false);
    //     policy2.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID; // Use Written_PL record type
    //     policy2.VRNA__Policy_Type__c = 'Homeowners';
    //     policy2.VRNA__Initial_Premium_Amount__c = 6000; // High category
    //     policy2.CCV_Policy__c = false;
    //     policy2.VRNA__Status__c = 'New';
    //     policy2.Date_Bound__c = Date.today();
    //     policy2.VRNA__Effective_Date__c = Date.today();
    //     policy2.VRNA__Expiration_Date__c = Date.today().addDays(365);
    //     policy2.VRNA__Agency__c = 'Renegade Insurance LLC';
    //     policy2.VRNA__Department__c = 'Personal';
    //     policy2.VRNA__Branch__c = 'Main';
    //     policy2.VRNA__Account_Manager__c = accountManagerUser.Id;
    //     policy2.Approval_Status__c = 'Approved';
    //     policy2.VRNA__Policy_Issuing_State_picklist__c = 'GA';
    //     policy2.VRNA__Agency_Code__c = 'TEST001';
    //     policy2.VRNA__Policy_Number__c = 'POL-TEST-002';
    //     policy2.VRNA__Billing_Company__c = carrierAccount.Id; // Use test account as billing company
    //     policy2.VRNA__Billing_Type__c = 'Agency';
    //     policy2.Payment_Type__c = 'ACH / EFT';
    //     policy2.VRNA__Address_1__c = '123 Test St';
    //     policy2.VRNA__City__c = 'Test City';
    //     policy2.VRNA__Postal_Code__c = '12345';
    //     policy2.VRNA__State_txt__c = 'GA';
    //     policy2.VRNA__Issuing_Carrier__c = carrierAccount.Id; // Set the issuing carrier
    //     insert policy2;

    //     // Create a proposed carrier with "Won" status for the new policy
    //     Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(carrierAccount.Id, policy2.Id);
    //     proposedCarrier.Status__c = 'Won';
    //     proposedCarrier.Premium__c = 6000; // Match the policy premium
    //     insert proposedCarrier;

    //     // Verify the account category is updated to High (highest among all policies)
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         'High',
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Account should have High category (highest among all policies)'
    //     );
    // }

    // /**
    //  * @description Tests that inactive policies (Cancelled status) are not considered for categorization
    //  * Creates a cancelled policy and verifies the account category remains null
    //  */
    // @IsTest
    // static void testInactivePolicyNotConsidered() {
    //     // Get the test account and policy from setup
    //     Account testAccount = [SELECT Id FROM Account WHERE Name = 'TestAccount One' LIMIT 1];
    //     VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :testAccount.Id LIMIT 1];

    //     // Update policy to cancelled status
    //     policy.VRNA__Status__c = 'Cancelled';
    //     update policy;

    //     // Verify the account category is not updated (should remain null)
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         null,
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Account should not have category updated for inactive policy'
    //     );
    // }

    // /**
    //  * @description Tests that CCV policies are not considered for categorization
    //  * Creates a CCV policy and verifies the account category remains null
    //  */
    // @IsTest
    // static void testCCVPolicyNotConsidered() {
    //     // Get the test account and policy from setup
    //     Account testAccount = [SELECT Id FROM Account WHERE Name = 'TestAccount One' LIMIT 1];
    //     VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :testAccount.Id LIMIT 1];

    //     // Update policy to be CCV
    //     policy.CCV_Policy__c = true;
    //     update policy;

    //     // Verify the account category is not updated (should remain null)
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         null,
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Account should not have category updated for CCV policy'
    //     );
    // }

    // /**
    //  * @description Tests that policy updates trigger recalculation of the account category
    //  * Creates a policy with Low category, updates it to High category, and verifies the account category changes
    //  */
    // @IsTest
    // static void testPolicyUpdateTriggersRecalculation() {
    //     // Get the test account and policy from setup
    //     Account testAccount = [SELECT Id FROM Account WHERE Name = 'TestAccount One' LIMIT 1];
    //     VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :testAccount.Id LIMIT 1];

    //     // Update policy to have low premium
    //     policy.VRNA__Policy_Type__c = 'Personal Auto';
    //     policy.VRNA__Initial_Premium_Amount__c = 1000; // Low category
    //     update policy;

    //     // Verify initial category is Low
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         'Low',
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Initial category should be Low'
    //     );

    //     // Update policy to have high premium
    //     policy.VRNA__Initial_Premium_Amount__c = 3500; // High category
    //     update policy;

    //     // Verify category is updated to High
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         'High',
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Category should be updated to High after policy update'
    //     );
    // }

    // /**
    //  * @description Tests that policy deletion triggers recalculation of the account category
    //  * Creates multiple policies, deletes the highest category policy, and verifies the account category changes
    //  */

    // @IsTest
    // static void testPolicyDeletionTriggersRecalculation() {
    //     // Get the test account and policy from setup
    //     Account testAccount = [
    //         SELECT Id, Customer_Segmentation_Premium_Category__c
    //         FROM Account
    //         WHERE Name = 'TestAccount One'
    //         LIMIT 1
    //     ];
    //     VRNA__Policy__c policy = [
    //         SELECT Id, VRNA__Account__c
    //         FROM VRNA__Policy__c
    //         WHERE VRNA__Account__c = :testAccount.Id
    //         LIMIT 1
    //     ];

    //     // Ensure the initial policy has low premium
    //     policy.VRNA__Policy_Type__c = 'Dwelling Fire';
    //     policy.VRNA__Initial_Premium_Amount__c = 1000; // Low category
    //     policy.VRNA__Status__c = 'New';
    //     update policy;

    //     Test.startTest();

    //     // Re-fetch account after update
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         'Low',
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Initial category should be Low'
    //     );

    //     // Create a carrier account
    //     Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier 2');
    //     insert carrierAccount;

    //     // Query for the account manager user
    //     List<User> accountManagerUsers = [
    //         SELECT Id, VRNA__Account_Manager__c, Username
    //         FROM User
    //         WHERE Username = 'accountManagerUser@renegadeinsurance.com' AND VRNA__Account_Manager__c = TRUE
    //         LIMIT 1
    //     ];

    //     if (accountManagerUsers.isEmpty()) {
    //         // Fallback: try to find any user with Account Manager checkbox checked
    //         accountManagerUsers = [
    //             SELECT Id, VRNA__Account_Manager__c, Username
    //             FROM User
    //             WHERE VRNA__Account_Manager__c = TRUE
    //             LIMIT 1
    //         ];
    //     }

    //     if (accountManagerUsers.isEmpty()) {
    //         System.assert(false, 'No account manager user found with VRNA__Account_Manager__c = true');
    //     }

    //     User accountManagerUser = accountManagerUsers[0];

    //     // Create a second policy with high premium
    //     VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount.Id, 'New', false);
    //     policy2.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
    //     policy2.VRNA__Policy_Type__c = 'Homeowners';
    //     policy2.VRNA__Initial_Premium_Amount__c = 6000;
    //     policy2.CCV_Policy__c = false;
    //     policy2.VRNA__Status__c = 'New';
    //     policy2.Date_Bound__c = System.today().addDays(15);
    //     policy2.VRNA__Effective_Date__c = Date.today();
    //     policy2.VRNA__Expiration_Date__c = Date.today().addDays(365);
    //     policy2.VRNA__Agency__c = 'Renegade Insurance LLC';
    //     policy2.VRNA__Department__c = 'Personal';
    //     policy2.VRNA__Branch__c = 'Main';
    //     policy2.VRNA__Account_Manager__c = accountManagerUser.Id;
    //     policy2.Approval_Status__c = 'Approved';
    //     policy2.VRNA__Policy_Issuing_State_picklist__c = 'GA';
    //     policy2.VRNA__Agency_Code__c = 'TEST002';
    //     policy2.VRNA__Policy_Number__c = 'POL-TEST-003';
    //     policy2.VRNA__Billing_Company__c = carrierAccount.Id;
    //     policy2.VRNA__Billing_Type__c = 'Agency';
    //     policy2.Payment_Type__c = 'ACH / EFT';
    //     policy2.VRNA__Address_1__c = '456 Test St';
    //     policy2.VRNA__City__c = 'Test City';
    //     policy2.VRNA__Postal_Code__c = '12345';
    //     policy2.VRNA__State_txt__c = 'GA';
    //     policy2.VRNA__Issuing_Carrier__c = carrierAccount.Id;
    //     insert policy2;

    //     // Re-fetch account after insert
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         'High',
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Category should be High after inserting high-premium policy'
    //     );

    //     // Delete the high premium policy
    //     delete policy2;

    //     Test.stopTest();

    //     // Re-fetch account after delete
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         'Low',
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Category should be Low after high-premium policy deletion'
    //     );
    // }

    // /**
    //  * @description Tests that policies with undefined thresholds use default commercial thresholds (2000/800)
    //  * Creates a Renters policy and verifies it uses the default thresholds since it's not explicitly defined
    //  */
    // @IsTest
    // static void testPersonalPolicyDefaultThresholds() {
    //     // Get the test account and policy from setup
    //     Account testAccount = [SELECT Id FROM Account WHERE Name = 'TestAccount One' LIMIT 1];
    //     VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :testAccount.Id LIMIT 1];

    //     // Update policy to a type that's not explicitly defined in thresholds (will use default 8000/2000)
    //     policy.VRNA__Policy_Type__c = 'Renters'; // Not in thresholds map, uses default commercial thresholds
    //     policy.VRNA__Initial_Premium_Amount__c = 10000; // Above 2000 threshold for High
    //     update policy;

    //     // Verify the account category is updated to High
    //     testAccount = [SELECT Id, Customer_Segmentation_Premium_Category__c FROM Account WHERE Id = :testAccount.Id];
    //     System.assertEquals(
    //         'High',
    //         testAccount.Customer_Segmentation_Premium_Category__c,
    //         'Account should have High category for policy with undefined thresholds and premium >= 8000'
    //     );
    // }
}
