/**
 * @description Test class for RI_DriverSelector.
 *              Covers getDriverById, getDriversForAccount with positive,
 *              negative, extra-fields, and bulk (200-record) scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_DriverSelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('Driver Test Account');
        insert account;

        List<Driver__c> drivers = new List<Driver__c>();
        for (Integer i = 0; i < 5; i++) {
            Driver__c d = RI_TestUtility.createDriver(account.Id);
            d.First_Name__c = 'Driver ' + i;
            drivers.add(d);
        }
        insert drivers;
    }

    // ── getDriverById ──────────────────────────────────────────────────────────

    @isTest
    static void testGetDriverByIdPositive() {
        Driver__c driver = [SELECT Id FROM Driver__c LIMIT 1];

        Test.startTest();
        List<Driver__c> result = RI_DriverSelector.getDriverById(null, driver.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 driver by Id');
        System.assertEquals(driver.Id, result[0].Id, 'Driver Id mismatch');
    }

    @isTest
    static void testGetDriverByIdWithExtraFields() {
        Driver__c driver = [SELECT Id FROM Driver__c LIMIT 1];
        List<String> extraFields = new List<String>{ 'First_Name__c', 'Last_Name__c' };

        Test.startTest();
        List<Driver__c> result = RI_DriverSelector.getDriverById(extraFields, driver.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 driver with extra fields');
    }

    @isTest
    static void testGetDriverByIdNotFound() {
        RI_DriverSelector.mockedData = new List<Driver__c>();

        Test.startTest();
        List<Driver__c> result = RI_DriverSelector.getDriverById(null, RI_TestUtility.getFakeId(Driver__c.SObjectType));
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 drivers for fake Id');
    }

    // ── getDriversForAccount ───────────────────────────────────────────────────

    @isTest
    static void testGetDriversForAccountPositive() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Driver Test Account' LIMIT 1];

        Test.startTest();
        List<Driver__c> result = RI_DriverSelector.getDriversForAccount(null, account.Id);
        Test.stopTest();

        System.assertEquals(5, result.size(), 'Expected 5 drivers for account');
    }

    @isTest
    static void testGetDriversForAccountNoResults() {
        Account emptyAccount = RI_TestUtility.createAccount('No Drivers Account');
        insert emptyAccount;

        Test.startTest();
        List<Driver__c> result = RI_DriverSelector.getDriversForAccount(null, emptyAccount.Id);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 drivers for account with no drivers');
    }

    @isTest
    static void testGetDriversForAccountBulk() {
        Account bulkAccount = RI_TestUtility.createAccount('Bulk Driver Account');
        insert bulkAccount;

        List<Driver__c> drivers = new List<Driver__c>();
        for (Integer i = 0; i < 200; i++) {
            drivers.add(RI_TestUtility.createDriver(bulkAccount.Id));
        }
        insert drivers;

        Test.startTest();
        List<Driver__c> result = RI_DriverSelector.getDriversForAccount(null, bulkAccount.Id);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 drivers for bulk account');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }

    @isTest
    static void testSetFieldList() {
        Set<String> customFields = new Set<String>{ 'Id', 'First_Name__c' };

        Test.startTest();
        RI_DriverSelector.setFieldList(customFields);
        Test.stopTest();

        // No assertion needed — just verify no exception is thrown
        System.assert(true, 'setFieldList should not throw');
    }
}
