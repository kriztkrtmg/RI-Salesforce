/**
 * @description       : Test class for RI_TruckingIntakeService
 * @author            : Arijeet
 * @last modified on  : 05-06-2025
**/
@isTest
private class RI_TruckingIntakeService_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccountCL('Test Trucking Company');
        insert testAccount;

        // Create test vehicles
        List<Vehicle__c> testVehicles = new List<Vehicle__c>{
            new Vehicle__c(
                Account__c = testAccount.Id,
                Body_Type__c = 'Tractor',
                Year__c = '2023',
                Make__c = 'Freightliner',
                Model__c = 'Cascadia',
                VIN__c = 'TEST123456789'
            ),
            new Vehicle__c(
                Account__c = testAccount.Id,
                Body_Type__c = 'Trailer',
                Year__c = '2023',
                Make__c = 'Great Dane',
                Model__c = 'Reefer',
                VIN__c = 'TEST987654321'
            )
        };
        insert testVehicles;

        // Create test drivers
        List<Driver__c> testDrivers = new List<Driver__c>{
            new Driver__c(
                Account__c = testAccount.Id,
                First_name__c = 'John',
                Last_Name__c = 'Doe',
                Date_of_Birth__c = Date.newInstance(1990, 1, 1),
                Date_of_Hire__c = Date.newInstance(2020, 1, 1),
                Driver_License__c = 'DL123456',
                State__c = 'CA',
                Years_Experience__c = 5
            ),
            new Driver__c(
                Account__c = testAccount.Id,
                First_name__c = 'Jane',
                Last_Name__c = 'Smith',
                Date_of_Birth__c = Date.newInstance(1992, 2, 2),
                Date_of_Hire__c = Date.newInstance(2021, 2, 2),
                Driver_License__c = 'DL654321',
                State__c = 'NY',
                Years_Experience__c = 3
            )
        };
        insert testDrivers;
    }

    @isTest
    static void testGetRelatedRecords() {
        // Get test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        Map<String, List<SObject>> result = RI_TruckingIntakeService.getRelatedRecords(testAccount.Id);
        Test.stopTest();

        // Verify results
        System.assertEquals(2, result.get('vehicles').size(), 'Should return 2 vehicles');
        System.assertEquals(2, result.get('drivers').size(), 'Should return 2 drivers');

        // Verify vehicle details
        List<Vehicle__c> vehicles = (List<Vehicle__c>)result.get('vehicles');
        System.assertEquals('Tractor', vehicles[0].Body_Type__c, 'First vehicle should be a Tractor');
        System.assertEquals('Trailer', vehicles[1].Body_Type__c, 'Second vehicle should be a Trailer');

        // Verify driver details
        List<Driver__c> drivers = (List<Driver__c>)result.get('drivers');
        System.assertEquals('John Doe', drivers[0].Name, 'First driver should be John Doe');
        System.assertEquals('Jane Smith', drivers[1].Name, 'Second driver should be Jane Smith');
    }

    @isTest
    static void testUpdateAccountAndAddRelated() {
        // Get test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Prepare request
        RI_TruckingIntakeService.TruckingIntakeRequest request = new RI_TruckingIntakeService.TruckingIntakeRequest();
        request.accountId = testAccount.Id;
        
        // Prepare updated fields
        request.updatedFields = new Map<String, Object>{
            'Phone' => '9876543210',
            'VRNA__Email__c' => 'updated@example.com'
        };

        // Prepare new vehicles
        request.newVehicles = new List<Map<String, Object>>{
            new Map<String, Object>{
                'Body_Type__c' => 'Tractor',
                'Year__c' => '2024',
                'Make__c' => 'Peterbilt',
                'Model__c' => '579',
                'VIN__c' => 'NEW123456789'
            }
        };

        // Prepare new drivers
        request.newDrivers = new List<Map<String, Object>>{
            new Map<String, Object>{
                'Name' => 'New Driver',
                'Date_of_Birth__c' => Date.newInstance(1995, 3, 3),
                'Date_of_Hire__c' => Date.newInstance(2024, 3, 3),
                'Driver_License__c' => 'DL999999',
                'State__c' => 'TX',
                'Years_Experience__c' => 2
            }
        };

        Test.startTest();
        Map<String, Integer> result = RI_TruckingIntakeService.updateAccountAndAddRelated(request);
        Test.stopTest();

        // Verify results
        System.assertEquals(1, result.get('vehiclesAdded'), 'Should have added 1 vehicle');
        System.assertEquals(1, result.get('driversAdded'), 'Should have added 1 driver');

        // Verify account updates
        Account updatedAccount = [SELECT Phone, VRNA__Email__c FROM Account WHERE Id = :testAccount.Id];
        System.assertEquals('9876543210', updatedAccount.Phone, 'Phone should be updated');
        System.assertEquals('updated@example.com', updatedAccount.VRNA__Email__c, 'Email should be updated');

        // Verify new vehicle
        List<Vehicle__c> newVehicles = [SELECT Make__c, Model__c FROM Vehicle__c WHERE VIN__c = 'NEW123456789'];
        System.assertEquals(1, newVehicles.size(), 'Should find the new vehicle');
        System.assertEquals('Peterbilt', newVehicles[0].Make__c, 'Should have correct make');
        System.assertEquals('579', newVehicles[0].Model__c, 'Should have correct model');

        // Verify new driver
        List<Driver__c> newDrivers = [SELECT Name, State__c FROM Driver__c WHERE Driver_License__c = 'DL999999'];
        System.assertEquals(1, newDrivers.size(), 'Should find the new driver');
        System.assertEquals('New Driver', newDrivers[0].Name, 'Should have correct name');
        System.assertEquals('TX', newDrivers[0].State__c, 'Should have correct state');
    }

    @isTest
    static void testUpdateAccountAndAddRelatedEmptyRequest() {
        // Get test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Prepare empty request
        RI_TruckingIntakeService.TruckingIntakeRequest request = new RI_TruckingIntakeService.TruckingIntakeRequest();
        request.accountId = testAccount.Id;
        request.updatedFields = new Map<String, Object>();
        request.newVehicles = new List<Map<String, Object>>();
        request.newDrivers = new List<Map<String, Object>>();

        Test.startTest();
        Map<String, Integer> result = RI_TruckingIntakeService.updateAccountAndAddRelated(request);
        Test.stopTest();

        // Verify results
        System.assertEquals(0, result.get('vehiclesAdded'), 'Should not add any vehicles');
        System.assertEquals(0, result.get('driversAdded'), 'Should not add any drivers');
    }

    @isTest
    static void testUpdateAccountAndAddRelatedInvalidAccount() {
        // Prepare request with invalid account ID
        RI_TruckingIntakeService.TruckingIntakeRequest request = new RI_TruckingIntakeService.TruckingIntakeRequest();
        request.accountId = '001000000000000'; // Invalid ID
        request.updatedFields = new Map<String, Object>();
        request.newVehicles = new List<Map<String, Object>>();
        request.newDrivers = new List<Map<String, Object>>();

        Test.startTest();
        try {
            RI_TruckingIntakeService.updateAccountAndAddRelated(request);
            System.assert(false, 'Should have thrown an exception');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Invalid account ID'), 'Should throw appropriate error message');
        }
        Test.stopTest();
    }
} 