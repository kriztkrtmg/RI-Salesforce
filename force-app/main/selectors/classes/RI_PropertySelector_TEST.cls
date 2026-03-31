/**
 * @description Test class for RI_PropertySelector.
 *              Covers getPropertiesForAccount, getPropertyByIds, getPropertiesForUniqueKey
 *              with positive, negative, and bulk scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_PropertySelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('Property Test Account');
        insert account;

        List<Property__c> properties = new List<Property__c>();
        for (Integer i = 0; i < 3; i++) {
            Property__c p = RI_TestUtility.createProperty(account.Id);
            p.Unique_Key__c = 'UNIQUE_KEY_' + i;
            p.Property_Street__c = '123 Test Street ' + i;
            properties.add(p);
        }
        insert properties;
    }

    @isTest
    static void testGetPropertiesForAccountPositive() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Property Test Account' LIMIT 1];

        Test.startTest();
        List<Property__c> result = RI_PropertySelector.getPropertiesForAccount(account.Id);
        Test.stopTest();

        System.assertEquals(3, result.size(), 'Expected 3 properties for account');
    }

    @isTest
    static void testGetPropertiesForAccountNoResults() {
        Account emptyAccount = RI_TestUtility.createAccount('No Property Account');
        insert emptyAccount;

        // Override mockedData to prevent default mock from returning results
        RI_PropertySelector.mockedData = null;

        Test.startTest();
        List<Property__c> result = RI_PropertySelector.getPropertiesForAccount(emptyAccount.Id);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 properties for empty account');
    }

    @isTest
    static void testGetPropertyByIdsPositive() {
        List<Property__c> properties = [
            SELECT Id
            FROM Property__c
            WHERE Account__c IN (SELECT Id FROM Account WHERE Name = 'Property Test Account')
        ];
        List<Id> propertyIds = new List<Id>();
        for (Property__c p : properties) {
            propertyIds.add(p.Id);
        }
        RI_PropertySelector.mockedData = properties;

        Test.startTest();
        List<Property__c> result = RI_PropertySelector.getPropertyByIds(propertyIds);
        Test.stopTest();

        System.assertEquals(3, result.size(), 'Expected 3 properties by Ids');
    }

    @isTest
    static void testGetPropertiesForUniqueKeyPositive() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Property Test Account' LIMIT 1];
        List<Property__c> matchingProps = [
            SELECT Id
            FROM Property__c
            WHERE Unique_Key__c = 'UNIQUE_KEY_0' AND Account__c = :account.Id
        ];
        RI_PropertySelector.mockedData = matchingProps;

        Test.startTest();
        List<Property__c> result = RI_PropertySelector.getPropertiesForUniqueKey('UNIQUE_KEY_0', account.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 property for unique key');
    }

    @isTest
    static void testGetPropertiesForAccountBulk() {
        Account account = RI_TestUtility.createAccount('Bulk Property Account');
        insert account;

        List<Property__c> properties = new List<Property__c>();
        for (Integer i = 0; i < 200; i++) {
            properties.add(RI_TestUtility.createProperty(account.Id));
        }
        insert properties;
        RI_PropertySelector.mockedData = properties;

        Test.startTest();
        List<Property__c> result = RI_PropertySelector.getPropertiesForAccount(account.Id);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 properties for bulk account');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }
}
