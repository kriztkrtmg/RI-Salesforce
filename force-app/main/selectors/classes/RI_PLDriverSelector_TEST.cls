/**
 * @description Test class for RI_PLDriverSelector.
 *              Covers getDriverById, getDriversForPolicy with positive,
 *              negative, extra-fields, and bulk scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_PLDriverSelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('PLDriver Test Account');
        insert account;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        List<VRNA__PL_Schedule__c> drivers = new List<VRNA__PL_Schedule__c>();
        for (Integer i = 0; i < 3; i++) {
            VRNA__PL_Schedule__c d = RI_TestUtility.createPLDriverSchedule(policy.Id, null);
            d.VRNA__Driver_GivenName__c = 'Driver ' + i;
            drivers.add(d);
        }
        insert drivers;
    }

    @isTest
    static void testGetDriverByIdPositive() {
        VRNA__PL_Schedule__c driver = [
            SELECT Id
            FROM VRNA__PL_Schedule__c
            WHERE VRNA__Driver_GivenName__c LIKE 'Driver%'
            LIMIT 1
        ];

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_PLDriverSelector.getDriverById(null, driver.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 PL driver by Id');
        System.assertEquals(driver.Id, result[0].Id, 'Driver Id mismatch');
    }

    @isTest
    static void testGetDriverByIdWithExtraFields() {
        VRNA__PL_Schedule__c driver = [
            SELECT Id
            FROM VRNA__PL_Schedule__c
            WHERE VRNA__Driver_GivenName__c LIKE 'Driver%'
            LIMIT 1
        ];
        List<String> extraFields = new List<String>{ 'VRNA__Driver_GivenName__c' };

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_PLDriverSelector.getDriverById(extraFields, driver.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 PL driver with extra fields');
        System.assertNotEquals(null, result[0].VRNA__Driver_GivenName__c, 'Driver first name should not be null');
    }

    @isTest
    static void testGetDriverByIdNotFound() {
        RI_PLDriverSelector.mockedData = new List<VRNA__PL_Schedule__c>();

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_PLDriverSelector.getDriverById(
            null,
            RI_TestUtility.getFakeId(VRNA__PL_Schedule__c.SObjectType)
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 drivers for fake Id');
    }

    @isTest
    static void testGetDriversForPolicyPositive() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_PLDriverSelector.getDriversForPolicy(null, policy.Id);
        Test.stopTest();

        System.assertEquals(3, result.size(), 'Expected 3 PL drivers for policy');
    }

    @isTest
    static void testGetDriversForPolicyNoResults() {
        Account emptyAccount = RI_TestUtility.createAccount('Empty PLDriver Account');
        insert emptyAccount;
        VRNA__Policy__c emptyPolicy = RI_TestUtility.createPolicy(emptyAccount.Id, null, false);
        insert emptyPolicy;

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_PLDriverSelector.getDriversForPolicy(null, emptyPolicy.Id);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 PL drivers for empty policy');
    }

    @isTest
    static void testGetDriversForPolicyBulk() {
        Account account = RI_TestUtility.createAccount('Bulk PLDriver Account');
        insert account;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        List<VRNA__PL_Schedule__c> drivers = new List<VRNA__PL_Schedule__c>();
        for (Integer i = 0; i < 200; i++) {
            drivers.add(RI_TestUtility.createPLDriverSchedule(policy.Id, null));
        }
        insert drivers;

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_PLDriverSelector.getDriversForPolicy(null, policy.Id);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 PL drivers for bulk policy');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }

    @isTest
    static void testSetFieldList() {
        Set<String> customFields = new Set<String>{ 'Id', 'VRNA__Driver_GivenName__c' };

        Test.startTest();
        RI_PLDriverSelector.setFieldList(customFields);
        Test.stopTest();

        System.assert(true, 'setFieldList should not throw');
    }
}
