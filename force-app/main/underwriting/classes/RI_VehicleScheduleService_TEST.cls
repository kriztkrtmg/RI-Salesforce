/**
 * @description Test class for RI_VehicleScheduleService and RI_VehicleScheduleCreationHelper
 * @author Sumee
 * @group Underwriting
 * @last modified on 2025-10-16
 */
@IsTest
private class RI_VehicleScheduleService_TEST {
    private static Account testAccount;
    private static VRNA__Policy__c testPolicy;
    private static User testUser;

    /**
     * @description Setup test data for all tests
     */
    @TestSetup
    static void setupTestData() {
        // Get RNG Producer Profile
        Profile rngProfile = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1];

        // Create test user
        testUser = RI_TestUtility.createUser('Test', 'User', rngProfile.Id);
        testUser.Username = 'test.vehicle.schedule@yopmail.com';
        testUser.Email = 'test.vehicle.schedule@yopmail.com';
        testUser.id = null;
        insert testUser;

        // Assign minimal access permission set
        Id minimalPermSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1]
        .Id;
        insert new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = minimalPermSetId);

        System.runAs(testUser) {
            // Create test account
            testAccount = RI_TestUtility.createAccount('Test Vehicle Account');
            testAccount.Agency__c = 'Renegade Insurance LLC';
            testAccount.Branch__c = 'Platform';
            insert testAccount;

            // Create test policy
            testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            testPolicy.VRNA__First_Named_Insured__c = 'Test Vehicle Account';
            testPolicy.VRNA__Policy_Type__c = 'Accident';
            testPolicy.OwnerId = testUser.Id;
            insert testPolicy;
        }
    }

    /**
     * @description Test successful retrieval of vehicle record type ID
     */
    @IsTest
    static void testGetVehicleRecordTypeIdSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // When
            Test.startTest();
            Id recordTypeId = RI_VehicleScheduleService.getVehicleRecordTypeId();
            Test.stopTest();

            // Then
            System.assertNotEquals(null, recordTypeId, 'Vehicle record type ID should not be null');

            // Verify it's a valid record type
            RecordType vehicleRecordType = [SELECT Id, Name FROM RecordType WHERE Id = :recordTypeId];
            System.assertEquals('Vehicle', vehicleRecordType.Name, 'Record type should be Vehicle');
        }
    }

    /**
     * @description Test vehicle record type ID retrieval for LWC
     */
    @IsTest
    static void testGetVehicleRecordTypeIdForLWCSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // When
            Test.startTest();
            Id recordTypeId = RI_VehicleScheduleService.getVehicleRecordTypeIdForLWC();
            Test.stopTest();

            // Then
            System.assertNotEquals(null, recordTypeId, 'Vehicle record type ID should not be null');
        }
    }

    /**
     * @description Test successful retrieval of vehicle schedules for policy
     */
    @IsTest
    static void testGetVehicleSchedulesForPolicySuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
            Id vehicleRecordTypeId = RI_VehicleScheduleService.getVehicleRecordTypeId();

            // Create test vehicle schedule
            VRNA__Schedule__c vehicleSchedule = new VRNA__Schedule__c(
                RecordTypeId = vehicleRecordTypeId,
                VRNA__Policy__c = policy.Id,
                VRNA__Account__c = policy.VRNA__Account__c,
                VRNA__Year__c = '2023',
                VRNA__Make__c = 'Toyota',
                VRNA__Model__c = 'Camry',
                VRNA__Body_Type__c = 'Sedan',
                VRNA__V_I_N__c = '1HGCM82633A123456',
                VRNA__Cost_New__c = 25000,
                VRNA__X15_Miles__c = false,
                VRNA__X15_Miles2__c = true,
                Vehicle_Mileage__c = 25
            );
            insert vehicleSchedule;

            // When
            Test.startTest();
            List<VRNA__Schedule__c> schedules = RI_VehicleScheduleService.getVehicleSchedulesForPolicy(
                policy.Id,
                vehicleRecordTypeId
            );
            Test.stopTest();

            // Then
            System.assertEquals(1, schedules.size(), 'Should return 1 vehicle schedule');
            System.assertEquals('2023', schedules[0].VRNA__Year__c, 'Year should match');
            System.assertEquals('Toyota', schedules[0].VRNA__Make__c, 'Make should match');
            System.assertEquals('Camry', schedules[0].VRNA__Model__c, 'Model should match');
        }
    }

    /**
     * @description Test successful conversion of schedules to vehicles
     */
    @IsTest
    static void testConvertSchedulesToVehiclesSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
            Id vehicleRecordTypeId = RI_VehicleScheduleService.getVehicleRecordTypeId();

            VRNA__Schedule__c vehicleSchedule = new VRNA__Schedule__c(
                RecordTypeId = vehicleRecordTypeId,
                VRNA__Policy__c = policy.Id,
                VRNA__Account__c = policy.VRNA__Account__c,
                VRNA__Year__c = '2024',
                VRNA__Make__c = 'Honda',
                VRNA__Model__c = 'Accord',
                VRNA__Body_Type__c = 'Sedan',
                VRNA__V_I_N__c = '1HGCM82633A789012',
                VRNA__Cost_New__c = 30000,
                VRNA__X15_Miles__c = true,
                VRNA__X15_Miles2__c = false,
                Vehicle_Mileage__c = 10
            );
            insert vehicleSchedule;

            List<VRNA__Schedule__c> schedules = [
                SELECT
                    Id,
                    VRNA__Policy__c,
                    VRNA__Account__c,
                    VRNA__Year__c,
                    VRNA__Make__c,
                    VRNA__Model__c,
                    VRNA__Body_Type__c,
                    VRNA__V_I_N__c,
                    VRNA__Cost_New__c,
                    VRNA__X15_Miles__c,
                    VRNA__X15_Miles2__c,
                    Vehicle_Mileage__c,
                    VRNA__Full_Name__c
                FROM VRNA__Schedule__c
                WHERE Id = :vehicleSchedule.Id
            ];

            // When
            Test.startTest();
            List<Map<String, Object>> vehicles = RI_VehicleScheduleService.convertSchedulesToVehicles(schedules);
            Test.stopTest();

            // Then
            System.assertEquals(1, vehicles.size(), 'Should return 1 vehicle map');
            System.assertEquals('2024', vehicles[0].get('year'), 'Year should match');
            System.assertEquals('Honda', vehicles[0].get('make'), 'Make should match');
            System.assertEquals('Accord', vehicles[0].get('model'), 'Model should match');
            System.assertEquals('Sedan', vehicles[0].get('body'), 'Body type should match');
        }
    }

    /**
     * @description Test successful retrieval of vehicle schedules for policy LWC
     */
    @IsTest
    static void testGetVehicleSchedulesForPolicyLWCSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
            Id vehicleRecordTypeId = RI_VehicleScheduleService.getVehicleRecordTypeId();

            VRNA__Schedule__c vehicleSchedule = new VRNA__Schedule__c(
                RecordTypeId = vehicleRecordTypeId,
                VRNA__Policy__c = policy.Id,
                VRNA__Account__c = policy.VRNA__Account__c,
                VRNA__Year__c = '2022',
                VRNA__Make__c = 'Ford',
                VRNA__Model__c = 'F-150',
                VRNA__Body_Type__c = 'Truck',
                VRNA__V_I_N__c = '1FTFW1ET5DFC12345',
                VRNA__Cost_New__c = 45000,
                VRNA__X15_Miles__c = false,
                VRNA__X15_Miles2__c = true,
                Vehicle_Mileage__c = 30
            );
            insert vehicleSchedule;

            // When
            Test.startTest();
            List<Map<String, Object>> vehicles = RI_VehicleScheduleService.getVehicleSchedulesForPolicyLWC(
                policy.Id,
                vehicleRecordTypeId
            );
            Test.stopTest();

            // Then
            System.assertEquals(1, vehicles.size(), 'Should return 1 vehicle map');
            System.assertEquals('2022', vehicles[0].get('year'), 'Year should match');
            System.assertEquals('Ford', vehicles[0].get('make'), 'Make should match');
            System.assertEquals('F-150', vehicles[0].get('model'), 'Model should match');
        }
    }

    /**
     * @description Test vehicle schedule creation with valid data
     */
    @IsTest
    static void testCreateVehicleScheduleRecordsSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            Map<String, Object> vehicleData = new Map<String, Object>{
                'year' => '2023',
                'make' => 'BMW',
                'model' => 'X5',
                'body' => 'SUV',
                'vin' => '5UXCR6C05L9B12345',
                'costNew' => 55000,
                'mileage' => 25
            };

            Map<String, Object> data = new Map<String, Object>{ 'vehicles' => new List<Object>{ vehicleData } };

            // When
            Test.startTest();
            RI_VehicleScheduleCreationHelper.createVehicleScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [
                SELECT
                    Id,
                    VRNA__Year__c,
                    VRNA__Make__c,
                    VRNA__Model__c,
                    VRNA__Body_Type__c,
                    VRNA__V_I_N__c,
                    VRNA__Cost_New__c,
                    VRNA__X15_Miles__c,
                    VRNA__X15_Miles2__c
                FROM VRNA__Schedule__c
                WHERE VRNA__Policy__c = :policy.Id
            ];

            System.assertEquals(1, schedules.size(), 'Should create 1 vehicle schedule');
            System.assertEquals('2023', schedules[0].VRNA__Year__c, 'Year should match');
            System.assertEquals('BMW', schedules[0].VRNA__Make__c, 'Make should match');
            System.assertEquals('X5', schedules[0].VRNA__Model__c, 'Model should match');
            System.assertEquals('SUV', schedules[0].VRNA__Body_Type__c, 'Body type should match');
            System.assertEquals('5UXCR6C05L9B12345', schedules[0].VRNA__V_I_N__c, 'VIN should match');
            System.assertEquals(55000, schedules[0].VRNA__Cost_New__c, 'Cost new should match');
            System.assertEquals(false, schedules[0].VRNA__X15_Miles__c, 'X15_Miles should be false for mileage >= 15');
            System.assertEquals(true, schedules[0].VRNA__X15_Miles2__c, 'X15_Miles2 should be true for mileage >= 15');
        }
    }

    /**
     * @description Test vehicle schedule creation with mileage less than 15
     */
    @IsTest
    static void testCreateVehicleScheduleRecordsWithLowMileage() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            Map<String, Object> vehicleData = new Map<String, Object>{
                'year' => '2024',
                'make' => 'Tesla',
                'model' => 'Model 3',
                'body' => 'Sedan',
                'vin' => '5YJ3E1EA4KF123456',
                'costNew' => 40000,
                'mileage' => 10
            };

            Map<String, Object> data = new Map<String, Object>{ 'vehicles' => new List<Object>{ vehicleData } };

            // When
            Test.startTest();
            RI_VehicleScheduleCreationHelper.createVehicleScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [
                SELECT Id, VRNA__X15_Miles__c, VRNA__X15_Miles2__c
                FROM VRNA__Schedule__c
                WHERE VRNA__Policy__c = :policy.Id
            ];

            System.assertEquals(1, schedules.size(), 'Should create 1 vehicle schedule');
            System.assertEquals(true, schedules[0].VRNA__X15_Miles__c, 'X15_Miles should be true for mileage < 15');
            System.assertEquals(false, schedules[0].VRNA__X15_Miles2__c, 'X15_Miles2 should be false for mileage < 15');
        }
    }

    /**
     * @description Test vehicle schedule creation with null policy
     */
    @IsTest
    static void testCreateVehicleScheduleRecordsWithNullPolicy() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            Map<String, Object> data = new Map<String, Object>{
                'vehicles' => new List<Object>{ new Map<String, Object>{ 'year' => '2023' } }
            };

            // When
            Test.startTest();
            RI_VehicleScheduleCreationHelper.createVehicleScheduleRecords(null, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [SELECT Id FROM VRNA__Schedule__c];
            System.assertEquals(0, schedules.size(), 'Should not create any schedules with null policy');
        }
    }

    /**
     * @description Test vehicle schedule creation with null data
     */
    @IsTest
    static void testCreateVehicleScheduleRecordsWithNullData() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            // When
            Test.startTest();
            RI_VehicleScheduleCreationHelper.createVehicleScheduleRecords(policy, null);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [SELECT Id FROM VRNA__Schedule__c];
            System.assertEquals(0, schedules.size(), 'Should not create any schedules with null data');
        }
    }

    /**
     * @description Test vehicle schedule creation with empty vehicles list
     */
    @IsTest
    static void testCreateVehicleScheduleRecordsWithEmptyVehicles() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{ 'vehicles' => new List<Object>() };

            // When
            Test.startTest();
            RI_VehicleScheduleCreationHelper.createVehicleScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [SELECT Id FROM VRNA__Schedule__c];
            System.assertEquals(0, schedules.size(), 'Should not create any schedules with empty vehicles list');
        }
    }

    /**
     * @description Test vehicle schedule creation with multiple vehicles
     */
    @IsTest
    static void testCreateVehicleScheduleRecordsWithMultipleVehicles() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            Map<String, Object> vehicle1 = new Map<String, Object>{
                'year' => '2023',
                'make' => 'Audi',
                'model' => 'A4',
                'body' => 'Sedan',
                'vin' => 'WAUAF48H17K123456',
                'costNew' => 35000,
                'mileage' => 20
            };

            Map<String, Object> vehicle2 = new Map<String, Object>{
                'year' => '2024',
                'make' => 'Mercedes',
                'model' => 'C-Class',
                'body' => 'Sedan',
                'vin' => 'WDDWF4HB5ER789012',
                'costNew' => 42000,
                'mileage' => 5
            };

            Map<String, Object> data = new Map<String, Object>{ 'vehicles' => new List<Object>{ vehicle1, vehicle2 } };

            // When
            Test.startTest();
            RI_VehicleScheduleCreationHelper.createVehicleScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [
                SELECT Id, VRNA__Make__c, VRNA__X15_Miles__c, VRNA__X15_Miles2__c
                FROM VRNA__Schedule__c
                WHERE VRNA__Policy__c = :policy.Id
                ORDER BY VRNA__Make__c
            ];

            System.assertEquals(2, schedules.size(), 'Should create 2 vehicle schedules');
            System.assertEquals('Audi', schedules[0].VRNA__Make__c, 'First vehicle make should match');
            System.assertEquals(
                false,
                schedules[0].VRNA__X15_Miles__c,
                'Audi should have X15_Miles false (mileage >= 15)'
            );
            System.assertEquals(
                true,
                schedules[0].VRNA__X15_Miles2__c,
                'Audi should have X15_Miles2 true (mileage >= 15)'
            );
            System.assertEquals('Mercedes', schedules[1].VRNA__Make__c, 'Second vehicle make should match');
            System.assertEquals(
                true,
                schedules[1].VRNA__X15_Miles__c,
                'Mercedes should have X15_Miles true (mileage < 15)'
            );
            System.assertEquals(
                false,
                schedules[1].VRNA__X15_Miles2__c,
                'Mercedes should have X15_Miles2 false (mileage < 15)'
            );
        }
    }

    /**
     * @description Test vehicle schedule creation with null mileage
     */
    @IsTest
    static void testCreateVehicleScheduleRecordsWithNullMileage() {
        User user = [SELECT Id FROM User WHERE Username = 'test.vehicle.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            Map<String, Object> vehicleData = new Map<String, Object>{
                'year' => '2023',
                'make' => 'Nissan',
                'model' => 'Altima',
                'body' => 'Sedan',
                'vin' => '1N4AL3AP8JC123456',
                'costNew' => 28000,
                'mileage' => null
            };

            Map<String, Object> data = new Map<String, Object>{ 'vehicles' => new List<Object>{ vehicleData } };

            // When
            Test.startTest();
            RI_VehicleScheduleCreationHelper.createVehicleScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [
                SELECT Id, VRNA__X15_Miles__c, VRNA__X15_Miles2__c
                FROM VRNA__Schedule__c
                WHERE VRNA__Policy__c = :policy.Id
            ];

            System.assertEquals(1, schedules.size(), 'Should create 1 vehicle schedule');
            System.assertEquals(false, schedules[0].VRNA__X15_Miles__c, 'X15_Miles should be false for null mileage');
            System.assertEquals(false, schedules[0].VRNA__X15_Miles2__c, 'X15_Miles2 should be false for null mileage');
        }
    }
}
