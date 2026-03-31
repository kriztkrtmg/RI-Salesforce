/**
 * @description       : Test cases for the RI_ProductOfferingsController
 * @author            : Arijeet
 * @group             :
 * @last modified on  : 11-25-2024
 **/
@isTest
private class RI_ProductOfferingsController_TEST {
    @testSetup
    static void setup() {
        // Setup test data
        User adminUser = RI_TestUtility.createAdminUser();
        adminUser.VRNA__Account_Manager__c = true;
        adminUser.VRNA__Producer__c = true;
        update adminUser;
    }

    @isTest
    static void testGetNoProductOfferings() {
        // Given
        Account testAccount = RI_TestUtility.createAccount('testGetNoProductOfferings');
        insert testAccount;
        // When
        List<Product_Offering__c> result = RI_ProductOfferingsController.getProductOfferings(testAccount.Id);
        // Then
        System.assertEquals(0, result.size(), 'No Product Offerings should be returned');
    }

    @isTest
    static void testGetProductOfferingsOnAccount() {
        RI_Policy.bypassOfferingCreationTrigger = true;
        // Given
        Account testAccount = RI_TestUtility.createAccount('testGetProductOfferingsOnAccount');
        insert testAccount;
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        insert testPolicy;

        Product_Offering__c testProductOffering1 = new Product_Offering__c();
        testProductOffering1.Master_Account__c = testAccount.Id;
        testProductOffering1.Policy_Type__c = 'Personal Auto';
        testProductOffering1.Interested__c = 'Yes';
        RI_ProductOfferingsController.upsertProductOffering(testProductOffering1);

        Product_Offering__c testProductOffering2 = new Product_Offering__c();
        testProductOffering2.Master_Account__c = testAccount.Id;
        testProductOffering2.Master_Policy__c = testPolicy.Id;
        testProductOffering2.Policy_Type__c = 'Homeowners';
        testProductOffering2.Interested__c = 'Maybe';
        testProductOffering2.Follow_Up_Date__c = Date.today().addYears(1);
        testProductOffering2.Remarks__c = 'Possible sell in future';
        RI_ProductOfferingsController.upsertProductOffering(testProductOffering2);
        // When
        List<Product_Offering__c> result = RI_ProductOfferingsController.getProductOfferings(testAccount.Id);
        // Then
        System.assertEquals(2, result.size(), 'Two Product Offerings on Account should be returned');
    }

    @isTest
    static void testGetProductOfferingsOnPolicy() {
        RI_Policy.bypassOfferingCreationTrigger = true;
        // Given
        Account testAccount = RI_TestUtility.createAccount('testGetProductOfferingsOnPolicy');
        insert testAccount;
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        insert testPolicy;

        Product_Offering__c testProductOffering1 = new Product_Offering__c();
        testProductOffering1.Master_Account__c = testAccount.Id;
        testProductOffering1.Policy_Type__c = 'Homeowners';
        RI_ProductOfferingsController.upsertProductOffering(testProductOffering1);

        Product_Offering__c testProductOffering2 = new Product_Offering__c();
        testProductOffering2.Master_Account__c = testAccount.Id;
        testProductOffering2.Master_Policy__c = testPolicy.Id;
        testProductOffering2.Policy_Type__c = 'Personal Auto';
        testProductOffering2.Interested__c = 'Yes';

        RI_ProductOfferingsController.upsertProductOffering(testProductOffering2);

        // When
        List<Product_Offering__c> result = RI_ProductOfferingsController.getProductOfferings(testPolicy.Id);
        // Then
        System.assertEquals(1, result.size(), 'One Product Offering on Policy should be returned');
    }

    @isTest
    static void testSaveProductOfferingFailOnNoAccount() {
        try {
            // Given
            Account testAccount = RI_TestUtility.createAccount('testSaveProductOfferingFailOnNoAccount');
            insert testAccount;
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            insert testPolicy;

            Product_Offering__c testProductOffering = new Product_Offering__c();
            testProductOffering.Master_Account__c = null;
            testProductOffering.Master_Policy__c = testPolicy.Id;
            testProductOffering.Policy_Type__c = 'Personal Auto';
            // When
            Product_Offering__c result = RI_ProductOfferingsController.upsertProductOffering(testProductOffering);
            System.Assert(false, 'Product Offering should not have been created without Account');
        } catch (Exception e) {
            // Then
            System.Assert(true, 'Product Offering should not have been created without Account');
        }
    }

    @isTest
    static void testSaveProductOfferingFailOnWrongPolicy() {
        try {
            // Given
            Account testAccount1 = RI_TestUtility.createAccount('testAccount1');
            insert testAccount1;
            Account testAccount2 = RI_TestUtility.createAccount('testAccount2');
            insert testAccount2;
            VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount2.Id, 'Pre-Qualification', false);
            insert testPolicy2;

            Product_Offering__c testProductOffering = new Product_Offering__c();
            testProductOffering.Master_Account__c = testAccount1.Id;
            testProductOffering.Master_Policy__c = testPolicy2.Id;
            testProductOffering.Policy_Type__c = 'Personal Auto';
            testProductOffering.Interested__c = 'Maybe';
            // When
            Product_Offering__c result = RI_ProductOfferingsController.upsertProductOffering(testProductOffering);
            System.Assert(false, 'Product Offering should not have been created without Account');
        } catch (Exception e) {
            // Then
            System.Assert(true, 'Policy on Product Offering should have been associated to Account');
        }
    }

    @isTest
    static void testSaveProductOffering() {
        try {
            // Given
            Account testAccount = RI_TestUtility.createAccount('testSaveProductOffering');
            insert testAccount;
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            insert testPolicy;

            Product_Offering__c testProductOffering = new Product_Offering__c();
            testProductOffering.Master_Account__c = testAccount.Id;
            testProductOffering.Master_Policy__c = testPolicy.Id;
            testProductOffering.Policy_Type__c = 'Personal Auto';
            // When
            Product_Offering__c result = RI_ProductOfferingsController.upsertProductOffering(testProductOffering);
            // Then
            System.Assert.isNotNull(result.Id, 'Product Offering should have been created');
        } catch (Exception e) {
            // Then
            System.Assert(false, 'Product Offering should have been created');
        }
    }

    @isTest
    static void testSaveNullProductOffering() {
        try {
            // Given
            Product_Offering__c testProductOffering = null;
            // When
            Product_Offering__c result = RI_ProductOfferingsController.upsertProductOffering(testProductOffering);
        } catch (Exception e) {
            // Then
            System.Assert(true, 'Product Offering should not have been created');
        }
    }

    @isTest
    static void testEditProductOffering() {
        // Given
        Account testAccount = RI_TestUtility.createAccount('testEditProductOffering');
        insert testAccount;
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        insert testPolicy;

        Product_Offering__c testProductOffering = new Product_Offering__c();
        testProductOffering.Master_Account__c = testAccount.Id;
        testProductOffering.Policy_Type__c = 'Personal Auto';
        Product_Offering__c saveResult = RI_ProductOfferingsController.upsertProductOffering(testProductOffering);
        saveResult.Policy_Type__c = 'Homeowners';
        saveResult.Follow_Up_Date__c = Date.today().addMonths(1);
        saveResult.Remarks__c = 'Possible sell in future';
        saveResult.Master_Policy__c = testPolicy.Id;
        // When
        Product_Offering__c editResult = RI_ProductOfferingsController.upsertProductOffering(saveResult);
        // Then
        System.assertEquals(
            'Homeowners',
            editResult.Policy_Type__c,
            'Product Offering should have been updated with new values'
        );
        System.assertEquals(
            Date.today().addMonths(1),
            editResult.Follow_Up_Date__c,
            'Product Offering should have been updated with new values'
        );
        System.assertEquals(
            'Possible sell in future',
            editResult.Remarks__c,
            'Product Offering should have been updated with new values'
        );
        System.assertEquals(
            testPolicy.Id,
            editResult.Master_Policy__c,
            'Product Offering should have been updated with new values'
        );
    }

    @isTest
    static void testDeleteProductOffering() {
        RI_Policy.bypassOfferingCreationTrigger = true;
        try {
            // Given
            Account testAccount = RI_TestUtility.createAccount('testDeleteProductOffering');
            insert testAccount;
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            insert testPolicy;

            Product_Offering__c testProductOffering = new Product_Offering__c();
            testProductOffering.Master_Account__c = testAccount.Id;
            testProductOffering.Master_Policy__c = testPolicy.Id;
            testProductOffering.Policy_Type__c = 'Personal Auto';
            Product_Offering__c saveResult = RI_ProductOfferingsController.upsertProductOffering(testProductOffering);
            // When
            RI_ProductOfferingsController.deleteProductOffering(saveResult.Id);
            List<Product_Offering__c> getResult = RI_ProductOfferingsController.getProductOfferings(testAccount.Id);
            // Then
            System.assertEquals(0, getResult.size(), 'No Product Offerings should be returned');
        } catch (Exception e) {
            // Then
            System.assert(false, 'No Exceptions should be caught');
        }
    }

    @isTest
    static void testInvalidDeleteProductOffering() {
        try {
            // Given
            Id fakeId = '02i000000000000000';
            // When
            RI_ProductOfferingsController.deleteProductOffering(fakeId);
        } catch (Exception e) {
            // Then
            System.assert(
                e.getMessage() != null,
                'Expected exception was thrown when deleting with fake ID: ' + e.getMessage()
            );
        }
    }

    @isTest
    static void testGetPoliciesForAccountID() {
        // Given
        Account testAccount = RI_TestUtility.createAccount('testGetPoliciesForAccount');
        insert testAccount;

        VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        insert testPolicy1;
        VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        insert testPolicy2;
        // When
        List<VRNA__Policy__c> policies = RI_ProductOfferingsController.getPoliciesForAccount(testAccount.Id);
        // Then
        System.assertEquals(2, policies.size(), 'Two policies should have been returned');
        System.assertEquals(testPolicy1.Id, policies[0].Id, 'First policy should match testPolicy1');
        System.assertEquals(testPolicy2.Id, policies[1].Id, 'Second policy should match testPolicy2');
    }

    @isTest
    static void testGetPoliciesForPolicyId() {
        // Given
        Account testAccount = RI_TestUtility.createAccount('testGetPoliciesForPolicy');
        insert testAccount;
        VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        insert testPolicy1;
        VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        insert testPolicy2;
        // When
        List<VRNA__Policy__c> policies = RI_ProductOfferingsController.getPoliciesForAccount(testPolicy2.Id);
        // Then
        System.Assert.areEqual(1, policies.size(), 'One policy should have been returned');
        System.assertEquals(testPolicy2.Id, policies[0].Id, 'First policy should match testPolicy2');
    }
}
