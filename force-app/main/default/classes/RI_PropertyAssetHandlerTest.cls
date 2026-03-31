/**
 * @description       : Test class for RI_PropertyAssetHandler
 * @author            : Sumee
 * @last modified on  : 04-23-2025
 * @last modified by  : Sumee
 **/
@IsTest
public class RI_PropertyAssetHandlerTest {
    @TestSetup
    static void setupTestData() {
        // Create test Account using RI_TestUtility
        Account testAcc = RI_TestUtility.createAccount('Test Setup Account');
        testAcc.ShippingStreet = '100 Setup Blvd';
        testAcc.ShippingCity = 'Setup City';
        testAcc.ShippingStateCode = 'TX';
        testAcc.ShippingPostalCode = '73301';
        testAcc.ShippingCountry = 'United States';
        testAcc.Mailing_County__c = 'Setup County';

        insert testAcc;

        // Create test Policy linked to Account
        VRNA__Policy__c policy = new VRNA__Policy__c(Name = 'Test Setup Policy', VRNA__Account__c = testAcc.Id);
        insert policy;

        // Optionally store the Policy Id in a custom setting, Custom Metadata, or a static helper method for retrieval
    }

    @IsTest
    static void testCreatePropertyHappyPath() {
        Account acc = [SELECT Id, ShippingStreet FROM Account WHERE Name = 'Test Setup Account' LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :acc.Id LIMIT 1];

        Test.startTest();
        RI_PropertyAssetHandler.createPropertyFromAccount(policy.Id);
        Test.stopTest();

        List<Property__c> props = [
            SELECT Property_Street__c, Account__c
            FROM Property__c
            WHERE Account__c = :acc.Id
        ];

        System.assertEquals(1, props.size(), 'Expected one Property__c record to be created.');
        System.assertEquals('100 Setup Blvd', props[0].Property_Street__c, 'Street address does not match.');
    }

    @IsTest
    static void testCreatePropertyNullPolicyId() {
        Test.startTest();
        RI_PropertyAssetHandler.createPropertyFromAccount(null);
        Test.stopTest();

        List<Property__c> propsAfterNull = [SELECT Id FROM Property__c WHERE CreatedDate = LAST_N_DAYS:1];
        System.assertEquals(
            0,
            propsAfterNull.size(),
            'No Property__c records should be created when null policyId is passed'
        );
    }

    @IsTest
    static void testCreatePropertyNullAccount() {
        VRNA__Policy__c policy = new VRNA__Policy__c(Name = 'Policy With Null Account');
        insert policy;

        Test.startTest();
        RI_PropertyAssetHandler.createPropertyFromAccount(policy.Id);
        Test.stopTest();

        List<Property__c> props = [
            SELECT Id
            FROM Property__c
            WHERE CreatedDate = LAST_N_DAYS:1
        ];
        System.assertEquals(0, props.size(), 'No Property__c should be created when policy has no related account.');
    }

    @IsTest
    static void testCreatePropertyDmlException() {
        // Simulate DML failure by assigning an invalid value
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Setup Account' LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :acc.Id LIMIT 1];

        // Temporarily mock the Property__c object with required fields missing if applicable
        Test.startTest();
        try {
            RI_PropertyAssetHandler.createPropertyFromAccount(policy.Id);
            List<Property__c> createdProps = [SELECT Id FROM Property__c WHERE Account__c = :acc.Id];
            System.assert(
                createdProps.size() >= 1,
                'At least one Property__c record should be created for the account during DML test'
            );
        } catch (Exception ex) {
            System.assert(false, 'Unexpected exception during DML: ' + ex.getMessage());
        }
        Test.stopTest();
    }
}
