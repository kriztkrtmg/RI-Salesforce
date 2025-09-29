/**
 * @description Test class for RI_Vehicle
 * @author Sushant Babu Luitel
 * @date 2025-06-18
 */

@isTest
public class RI_VehicleHandler_TEST {
    /**
     * @description Test method for the trigger of Vehicle__c to verify unique key is set to record ID
     */
    @IsTest
    static void testTriggerOfVehicleUniqueKey() {
        // Create test account
        Account account = RI_TestUtility.createAccount('Account A');
        insert account;

        // Create test vehicle
        Vehicle__c vehicle = RI_TestUtility.createVehicle(account.Id);
        vehicle.VIN__c = '5J8TB1H58BA002459';

        Test.startTest();
        insert vehicle;
        Test.stopTest();

        // Query the inserted vehicle to verify unique key was set to record ID
        List<Vehicle__c> vehicles = [SELECT Id, Unique_Key__c FROM Vehicle__c WHERE Account__c = :account.Id];

        System.assertEquals(1, vehicles.size(), 'Should have exactly one vehicle');
        System.assertNotEquals(null, vehicles[0].Unique_Key__c, 'Unique key should not be null');
        System.assertEquals(vehicles[0].Id, vehicles[0].Unique_Key__c, 'Unique key should equal the record ID');
    }

    /**
     * @description Test method for bulk insert of Vehicle__c records to verify unique key is set to record ID for all
     */
    @IsTest
    static void testBulkInsertVehicleUniqueKey() {
        // Create test account
        Account account = RI_TestUtility.createAccount('Account A');
        insert account;

        // Create multiple test vehicles
        List<Vehicle__c> vehiclesToInsert = new List<Vehicle__c>();
        for (Integer i = 0; i < 5; i++) {
            Vehicle__c vehicle = RI_TestUtility.createVehicle(account.Id);
            vehicle.VIN__c = '5J8TB1H58BA00245' + i;
            vehiclesToInsert.add(vehicle);
        }

        Test.startTest();
        insert vehiclesToInsert;
        Test.stopTest();

        // Query the inserted vehicles to verify unique keys were set to record IDs
        List<Vehicle__c> vehicles = [
            SELECT Id, Unique_Key__c
            FROM Vehicle__c
            WHERE Account__c = :account.Id
            ORDER BY VIN__c
        ];

        System.assertEquals(5, vehicles.size(), 'Should have exactly 5 vehicles');

        for (Vehicle__c vehicle : vehicles) {
            System.assertNotEquals(
                null,
                vehicle.Unique_Key__c,
                'Unique key should not be null for vehicle: ' + vehicle.Id
            );
            System.assertEquals(
                vehicle.Id,
                vehicle.Unique_Key__c,
                'Unique key should equal the record ID for vehicle: ' + vehicle.Id
            );
        }
    }
}
