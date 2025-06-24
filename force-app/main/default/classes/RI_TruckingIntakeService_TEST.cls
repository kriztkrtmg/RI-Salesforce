/**
 * @description       : Test class for RI_TruckingIntakeService
 * @author            : Arijeet
 * @last modified on  : 05-21-2025
 **/
@isTest
private class RI_TruckingIntakeService_TEST {
    @TestSetup
    static void setupTestData() {
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

        User fakeCSR = RI_TestUtility.createUser('Test', 'CSR', profileId);
        fakeCSR.Username = 'test.csr@yopmail.com';
        fakeCSR.Email = 'test.csr@yopmail.com';
        fakeCSR.CSR__c = true;
        fakeCSR.IsActive = true;
        fakeCSR.Id = null;

        User fakeAccountManager = RI_TestUtility.createUser('Test', 'AccountManager', profileId);
        fakeAccountManager.Username = 'test.accountmanager@yopmail.com';
        fakeAccountManager.Email = 'test.accountmanager@yopmail.com';
        fakeAccountManager.VRNA__Account_Manager__c = true;
        fakeAccountManager.IsActive = true;
        fakeAccountManager.Id = null;

        insert fakeCSR;
        insert fakeAccountManager;

        // Create test account using RI_TestUtility, then update with fake IDs
        Account testAccount = RI_TestUtility.createAccountCL('Test Trucking Company');
        testAccount.Customer_Service_Rep__c = fakeCSR.Id;
        testAccount.VRNA__Account_Manager__c = fakeAccountManager.Id;
        testAccount.ShippingStateCode = 'CA';
        insert testAccount;

        // Create test vehicles
        List<Vehicle__c> testVehicles = new List<Vehicle__c>{
            new Vehicle__c(
                Account__c = testAccount.Id,
                Body_Type__c = 'Tractor',
                Year__c = '2023',
                Make__c = 'Freightliner',
                Model__c = 'Cascadia',
                VIN__c = '12345678901234567'
            ),
            new Vehicle__c(
                Account__c = testAccount.Id,
                Body_Type__c = 'Trailer',
                Year__c = '2023',
                Make__c = 'Great Dane',
                Model__c = 'Reefer',
                VIN__c = '76543210987654321'
            )
        };
        insert testVehicles;

        // Create test drivers
        List<Driver__c> testDrivers = new List<Driver__c>{
            new Driver__c(
                Account__c = testAccount.Id,
                First_name__c = 'John',
                Last_Name__c = 'Doe',
                Driver_License__c = 'DL123456',
                State__c = 'CA',
                Years_Experience__c = 5
            ),
            new Driver__c(
                Account__c = testAccount.Id,
                First_name__c = 'Jane',
                Last_Name__c = 'Smith',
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
        List<Vehicle__c> vehicles = (List<Vehicle__c>) result.get('vehicles');
        System.assertEquals('Tractor', vehicles[0].Body_Type__c, 'First vehicle should be a Tractor');
        System.assertEquals('Trailer', vehicles[1].Body_Type__c, 'Second vehicle should be a Trailer');

        // Verify driver details
        List<Driver__c> drivers = (List<Driver__c>) result.get('drivers');
        System.assertEquals(
            'John Doe',
            drivers[0].First_name__c + ' ' + drivers[0].Last_Name__c,
            'Driver Name should be John Doe'
        );
        System.assertEquals(
            'Jane Smith',
            drivers[1].First_name__c + ' ' + drivers[1].Last_Name__c,
            'Driver Name should be Jane Smith'
        );
    }

    @isTest
    static void testUpdateAccountAndAddRelated() {
        // Get test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Prepare updated fields
        Map<String, Object> updatedFields = new Map<String, Object>{
            'Phone' => '9876543210',
            'VRNA__Email__c' => 'updated@example.com'
        };

        // Prepare new vehicles
        List<Map<String, Object>> newVehicles = new List<Map<String, Object>>{
            new Map<String, Object>{
                'Body_Type__c' => 'Truck',
                'Year__c' => '2024',
                'Make__c' => 'Peterbilt',
                'Model__c' => '579',
                'VIN__c' => '12345678901234568'
            }
        };

        // Prepare new drivers
        List<Map<String, Object>> newDrivers = new List<Map<String, Object>>{
            new Map<String, Object>{
                'First_Name__c' => 'New',
                'Last_Name__c' => 'Driver',
                'Driver_License__c' => 'DL999999',
                'State__c' => 'TX',
                'Years_Experience__c' => 2
            }
        };

        Test.startTest();
        Map<String, Object> result = RI_TruckingIntakeService.updateAccountAndAddRelated(
            testAccount.Id,
            updatedFields,
            newVehicles,
            newDrivers,
            false // addNewPolicy
        );
        Test.stopTest();

        // Verify results
        System.assertEquals(1, (Integer) result.get('vehiclesAdded'), 'Should have added 1 vehicle');
        System.assertEquals(1, (Integer) result.get('driversAdded'), 'Should have added 1 driver');
        System.assertEquals(false, (Boolean) result.get('policyCreated'), 'Policy should not be created');
        System.assertEquals(null, result.get('policyId'), 'PolicyId should be null');

        // Verify account updates
        Account updatedAccount = [SELECT Phone, VRNA__Email__c FROM Account WHERE Id = :testAccount.Id];
        System.assertEquals('9876543210', updatedAccount.Phone, 'Phone should be updated');
        System.assertEquals('updated@example.com', updatedAccount.VRNA__Email__c, 'Email should be updated');

        // Verify new vehicle
        List<Vehicle__c> newVehiclesList = [
            SELECT Make__c, Model__c
            FROM Vehicle__c
            WHERE VIN__c = '12345678901234568'
        ];
        System.assertEquals(1, newVehiclesList.size(), 'Should find the new vehicle');
        System.assertEquals('Peterbilt', newVehiclesList[0].Make__c, 'Should have correct make');
        System.assertEquals('579', newVehiclesList[0].Model__c, 'Should have correct model');

        // Verify new driver
        List<Driver__c> newDriversList = [
            SELECT First_Name__c, Last_Name__c, State__c
            FROM Driver__c
            WHERE Driver_License__c = 'DL999999'
        ];
        System.assertEquals(1, newDriversList.size(), 'Should find the new driver');
        System.assertEquals('New', newDriversList[0].First_Name__c, 'Should have correct name');
        System.assertEquals('Driver', newDriversList[0].Last_Name__c, 'Should have correct name');
        System.assertEquals('TX', newDriversList[0].State__c, 'Should have correct state');
    }

    @isTest
    static void testUpdateAccountAndAddRelatedWithPolicy() {
        // Get test account
        Account testAccount = [
            SELECT Id, Customer_Service_Rep__c, VRNA__Account_Manager__c, ShippingStateCode
            FROM Account
            LIMIT 1
        ];

        // Prepare updated fields
        Map<String, Object> updatedFields = new Map<String, Object>{ 'Phone' => '1234567890' };

        // No vehicles or drivers
        List<Map<String, Object>> newVehicles = new List<Map<String, Object>>();
        List<Map<String, Object>> newDrivers = new List<Map<String, Object>>();

        Test.startTest();
        Map<String, Object> result = RI_TruckingIntakeService.updateAccountAndAddRelated(
            testAccount.Id,
            updatedFields,
            newVehicles,
            newDrivers,
            true // addNewPolicy
        );
        Test.stopTest();

        // Verify policy creation
        System.assertEquals(true, (Boolean) result.get('policyCreated'), 'Policy should be created');
        System.assertNotEquals(null, result.get('policyId'), 'PolicyId should not be null');
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Policy_Type__c,
                VRNA__Account__c,
                Customer_Service_Representative__c,
                VRNA__Account_Manager__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__Department__c
            FROM VRNA__Policy__c
            WHERE Id = :((Id) result.get('policyId'))
        ];
        System.assertEquals('Truckers', policy.VRNA__Policy_Type__c, 'Policy type should be Truckers');
        System.assertEquals(testAccount.Id, policy.VRNA__Account__c, 'Policy should be linked to the account');
        // Assert the new fields are set correctly
        System.assertEquals(
            testAccount.Customer_Service_Rep__c,
            policy.Customer_Service_Representative__c,
            'CSR should match'
        );
        System.assertEquals(
            testAccount.VRNA__Account_Manager__c,
            policy.VRNA__Account_Manager__c,
            'Account Manager should match'
        );
        System.assertEquals(
            testAccount.ShippingStateCode,
            policy.VRNA__Policy_Issuing_State_picklist__c,
            'Policy Risk State should match'
        );
        System.assertEquals('Trucking', policy.VRNA__Department__c, 'Department should be Trucking');
    }

    @isTest
    static void testUpdateAccountAndAddRelatedEmptyRequest() {
        // Get test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Prepare empty fields
        Map<String, Object> updatedFields = new Map<String, Object>();
        List<Map<String, Object>> newVehicles = new List<Map<String, Object>>();
        List<Map<String, Object>> newDrivers = new List<Map<String, Object>>();

        Test.startTest();
        Map<String, Object> result = RI_TruckingIntakeService.updateAccountAndAddRelated(
            testAccount.Id,
            updatedFields,
            newVehicles,
            newDrivers,
            false // addNewPolicy
        );
        Test.stopTest();

        // Verify results
        System.assertEquals(0, (Integer) result.get('vehiclesAdded'), 'Should not add any vehicles');
        System.assertEquals(0, (Integer) result.get('driversAdded'), 'Should not add any drivers');
        System.assertEquals(false, (Boolean) result.get('policyCreated'), 'Policy should not be created');
        System.assertEquals(null, result.get('policyId'), 'PolicyId should be null');
    }

    // @SuppressWarnings('PMD.AvoidHardcodingId')
    // @isTest
    // static void testUpdateAccountAndAddRelatedInvalidAccount() {
    //     // Prepare invalid account ID
    //     Id invalidAccountId = '001000000000000'; // Invalid ID
    //     Map<String, Object> updatedFields = new Map<String, Object>();
    //     List<Map<String, Object>> newVehicles = new List<Map<String, Object>>();
    //     List<Map<String, Object>> newDrivers = new List<Map<String, Object>>();

    //     Test.startTest();
    //     try {
    //         RI_TruckingIntakeService.updateAccountAndAddRelated(
    //             invalidAccountId,
    //             updatedFields,
    //             newVehicles,
    //             newDrivers,
    //             false // addNewPolicy
    //         );
    //         System.assert(false, 'Should have thrown an exception');
    //     } catch (Exception e) {
    //         System.assert(e.getMessage().contains('Invalid account ID') || e.getMessage().contains('FIELD_INTEGRITY_EXCEPTION'), 'Should throw appropriate error message');
    //     }
    //     Test.stopTest();
    // }
}
