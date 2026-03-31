/**
 * @description Test class for RI_VehicleSelector.
 *              Covers getVehicleById and getVehiclesForAccount with
 *              positive, negative, extra-fields, and bulk (200-record) scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_VehicleSelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('Vehicle Test Account');
        insert account;

        List<Vehicle__c> vehicles = new List<Vehicle__c>();
        for (Integer i = 0; i < 5; i++) {
            Vehicle__c v = RI_TestUtility.createVehicle(account.Id);
            v.VIN__c = 'VIN00000000000' + String.valueOf(i).leftPad(3, '0');
            vehicles.add(v);
        }
        insert vehicles;
    }

    // ── getVehicleById ─────────────────────────────────────────────────────────

    @isTest
    static void testGetVehicleByIdPositive() {
        Vehicle__c vehicle = [SELECT Id FROM Vehicle__c LIMIT 1];

        Test.startTest();
        List<Vehicle__c> result = RI_VehicleSelector.getVehicleById(null, vehicle.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 vehicle by Id');
        System.assertEquals(vehicle.Id, result[0].Id, 'Vehicle Id mismatch');
    }

    @isTest
    static void testGetVehicleByIdWithExtraFields() {
        Vehicle__c vehicle = [SELECT Id FROM Vehicle__c LIMIT 1];
        List<String> extraFields = new List<String>{ 'VIN__c' };

        Test.startTest();
        List<Vehicle__c> result = RI_VehicleSelector.getVehicleById(extraFields, vehicle.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 vehicle with extra fields');
        System.assertNotEquals(null, result[0].VIN__c, 'VIN should be populated');
    }

    @isTest
    static void testGetVehicleByIdNotFound() {
        Id fakeId = RI_TestUtility.getFakeId(Vehicle__c.SObjectType);
        RI_VehicleSelector.mockedData = new List<Vehicle__c>();

        Test.startTest();
        List<Vehicle__c> result = RI_VehicleSelector.getVehicleById(null, fakeId);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 vehicles for invalid Id');
    }

    // ── getVehiclesForAccount ─────────────────────────────────────────────────

    @isTest
    static void testGetVehiclesForAccountPositive() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Vehicle Test Account' LIMIT 1];

        Test.startTest();
        List<Vehicle__c> result = RI_VehicleSelector.getVehiclesForAccount(null, account.Id);
        Test.stopTest();

        System.assertEquals(5, result.size(), 'Expected 5 vehicles for account');
    }

    @isTest
    static void testGetVehiclesForAccountWithExtraFields() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Vehicle Test Account' LIMIT 1];
        List<String> extraFields = new List<String>{ 'VIN__c', 'Make__c' };

        Test.startTest();
        List<Vehicle__c> result = RI_VehicleSelector.getVehiclesForAccount(extraFields, account.Id);
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Expected vehicles for account');
        System.assertEquals('HONDA', result[0].Make__c, 'Make should be HONDA');
    }

    @isTest
    static void testGetVehiclesForAccountNoResults() {
        Account emptyAccount = RI_TestUtility.createAccount('Empty Account');
        insert emptyAccount;

        Test.startTest();
        List<Vehicle__c> result = RI_VehicleSelector.getVehiclesForAccount(null, emptyAccount.Id);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected no vehicles for empty account');
    }

    @isTest
    static void testGetVehiclesForAccountBulk() {
        Account bulkAccount = RI_TestUtility.createAccount('Bulk Account');
        insert bulkAccount;

        List<Vehicle__c> vehicles = new List<Vehicle__c>();
        for (Integer i = 0; i < 200; i++) {
            Vehicle__c v = RI_TestUtility.createVehicle(bulkAccount.Id);
            vehicles.add(v);
        }
        insert vehicles;

        Test.startTest();
        List<Vehicle__c> result = RI_VehicleSelector.getVehiclesForAccount(null, bulkAccount.Id);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 vehicles for bulk account');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }

    // ── mockedData override ───────────────────────────────────────────────────

    @isTest
    static void testGetVehicleByIdWithMockedData() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Vehicle Test Account' LIMIT 1];
        Vehicle__c mockVehicle = new Vehicle__c(Account__c = account.Id, Make__c = 'TOYOTA');
        RI_VehicleSelector.mockedData = new List<Vehicle__c>{ mockVehicle };

        Test.startTest();
        List<Vehicle__c> result = RI_VehicleSelector.getVehicleById(null, account.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 mocked vehicle');
        System.assertEquals('TOYOTA', result[0].Make__c, 'Expected mocked make TOYOTA');
    }
}
