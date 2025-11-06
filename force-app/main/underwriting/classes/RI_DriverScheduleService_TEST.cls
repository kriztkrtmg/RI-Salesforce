/**
 * @description Test class for RI_DriverScheduleService and RI_DriverScheduleCreationHelper
 * @author Sumee
 * @group Underwriting
 * @last modified on 2025-10-16
 */
@IsTest
private class RI_DriverScheduleService_TEST {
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
        testUser.Username = 'test.driver.schedule@yopmail.com';
        testUser.Email = 'test.driver.schedule@yopmail.com';
        testUser.id = null;
        insert testUser;

        // Assign minimal access permission set
        Id minimalPermSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1]
        .Id;
        insert new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = minimalPermSetId);

        System.runAs(testUser) {
            // Create test account
            testAccount = RI_TestUtility.createAccount('Test Driver Account');
            testAccount.Agency__c = 'Renegade Insurance LLC';
            testAccount.Branch__c = 'Platform';
            insert testAccount;

            // Create test policy
            testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            testPolicy.VRNA__First_Named_Insured__c = 'Test Driver Account';
            testPolicy.VRNA__Policy_Type__c = 'Accident';
            testPolicy.OwnerId = testUser.Id;
            insert testPolicy;
        }
    }

    /**
     * @description Test successful retrieval of driver record type ID
     */
    @IsTest
    static void testGetDriverRecordTypeIdSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // When
            Test.startTest();
            Id recordTypeId = RI_DriverScheduleService.getDriverRecordTypeId();
            Test.stopTest();

            // Then
            System.assertNotEquals(null, recordTypeId, 'Driver record type ID should not be null');

            // Verify it's a valid record type
            RecordType driverRecordType = [SELECT Id, Name FROM RecordType WHERE Id = :recordTypeId];
            System.assertEquals('Driver', driverRecordType.Name, 'Record type should be Driver');
        }
    }

    /**
     * @description Test driver record type ID retrieval for LWC
     */
    @IsTest
    static void testGetDriverRecordTypeIdForLWCSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // When
            Test.startTest();
            Id recordTypeId = RI_DriverScheduleService.getDriverRecordTypeIdForLWC();
            Test.stopTest();

            // Then
            System.assertNotEquals(null, recordTypeId, 'Driver record type ID should not be null');
        }
    }

    /**
     * @description Test successful retrieval of driver schedules for policy
     */
    @IsTest
    static void testGetDriverSchedulesForPolicySuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
            Id driverRecordTypeId = RI_DriverScheduleService.getDriverRecordTypeId();

            // Create test driver schedule
            VRNA__Schedule__c driverSchedule = new VRNA__Schedule__c(
                RecordTypeId = driverRecordTypeId,
                VRNA__Policy__c = policy.Id,
                VRNA__Account__c = policy.VRNA__Account__c,
                VRNA__First_Name__c = 'John',
                VRNA__Last_Name__c = 'Doe',
                VRNA__Date_of_Birth__c = Date.newInstance(1990, 1, 1),
                VRNA__Sex__c = 'Male',
                VRNA__Marital_Stat__c = 'Single',
                VRNA__Driver_s_License_Number__c = 'DL123456',
                VRNA__State_Lic__c = 'CA'
            );
            insert driverSchedule;

            // When
            Test.startTest();
            List<VRNA__Schedule__c> schedules = RI_DriverScheduleService.getDriverSchedulesForPolicy(
                policy.Id,
                driverRecordTypeId
            );
            Test.stopTest();

            // Then
            System.assertEquals(1, schedules.size(), 'Should return 1 driver schedule');
            System.assertEquals('John', schedules[0].VRNA__First_Name__c, 'First name should match');
            System.assertEquals('Doe', schedules[0].VRNA__Last_Name__c, 'Last name should match');
        }
    }

    /**
     * @description Test successful conversion of schedules to drivers
     */
    @IsTest
    static void testConvertSchedulesToDriversSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
            Id driverRecordTypeId = RI_DriverScheduleService.getDriverRecordTypeId();

            VRNA__Schedule__c driverSchedule = new VRNA__Schedule__c(
                RecordTypeId = driverRecordTypeId,
                VRNA__Policy__c = policy.Id,
                VRNA__Account__c = policy.VRNA__Account__c,
                VRNA__First_Name__c = 'Jane',
                VRNA__Last_Name__c = 'Smith',
                VRNA__Date_of_Birth__c = Date.newInstance(1985, 5, 15),
                VRNA__Sex__c = 'Female',
                VRNA__Marital_Stat__c = 'Married',
                VRNA__Driver_s_License_Number__c = 'DL789012',
                VRNA__State_Lic__c = 'NY'
            );
            insert driverSchedule;

            List<VRNA__Schedule__c> schedules = [
                SELECT
                    Id,
                    VRNA__First_Name__c,
                    VRNA__Middle_Name__c,
                    VRNA__Last_Name__c,
                    VRNA__Date_of_Birth__c,
                    VRNA__Sex__c,
                    VRNA__Marital_Stat__c,
                    VRNA__Driver_s_License_Number__c,
                    VRNA__State_Lic__c,
                    VRNA__Full_Name__c
                FROM VRNA__Schedule__c
                WHERE Id = :driverSchedule.Id
            ];

            // When
            Test.startTest();
            List<Map<String, Object>> drivers = RI_DriverScheduleService.convertSchedulesToDrivers(schedules);
            Test.stopTest();

            // Then
            System.assertEquals(1, drivers.size(), 'Should return 1 driver map');
            System.assertEquals('Jane', drivers[0].get('firstName'), 'First name should match');
            System.assertEquals('Smith', drivers[0].get('lastName'), 'Last name should match');
            System.assertEquals('Female', drivers[0].get('gender'), 'Gender should match');
            System.assertEquals('Married', drivers[0].get('maritalStatus'), 'Marital status should match');
        }
    }

    /**
     * @description Test successful retrieval of driver schedules for policy LWC
     */
    @IsTest
    static void testGetDriverSchedulesForPolicyLWCSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
            Id driverRecordTypeId = RI_DriverScheduleService.getDriverRecordTypeId();

            VRNA__Schedule__c driverSchedule = new VRNA__Schedule__c(
                RecordTypeId = driverRecordTypeId,
                VRNA__Policy__c = policy.Id,
                VRNA__Account__c = policy.VRNA__Account__c,
                VRNA__First_Name__c = 'Bob',
                VRNA__Last_Name__c = 'Johnson',
                VRNA__Date_of_Birth__c = Date.newInstance(1980, 12, 25),
                VRNA__Sex__c = 'Male',
                VRNA__Marital_Stat__c = 'Divorced',
                VRNA__Driver_s_License_Number__c = 'DL345678',
                VRNA__State_Lic__c = 'TX'
            );
            insert driverSchedule;

            // When
            Test.startTest();
            List<Map<String, Object>> drivers = RI_DriverScheduleService.getDriverSchedulesForPolicyLWC(
                policy.Id,
                driverRecordTypeId
            );
            Test.stopTest();

            // Then
            System.assertEquals(1, drivers.size(), 'Should return 1 driver map');
            System.assertEquals('Bob', drivers[0].get('firstName'), 'First name should match');
            System.assertEquals('Johnson', drivers[0].get('lastName'), 'Last name should match');
        }
    }

    /**
     * @description Test driver schedule creation with valid data
     */
    @IsTest
    static void testCreateDriverScheduleRecordsSuccess() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            Map<String, Object> driverData = new Map<String, Object>{
                'firstName' => 'Alice',
                'lastName' => 'Brown',
                'dateOfBirth' => '1992-03-10',
                'gender' => 'Female',
                'maritalStatus' => 'Single',
                'driversLicenseNumber' => 'DL901234',
                'stateLicensed' => 'FL'
            };

            Map<String, Object> data = new Map<String, Object>{ 'drivers' => new List<Object>{ driverData } };

            // When
            Test.startTest();
            RI_DriverScheduleCreationHelper.createDriverScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [
                SELECT Id, VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Sex__c, VRNA__Marital_Stat__c
                FROM VRNA__Schedule__c
                WHERE VRNA__Policy__c = :policy.Id
            ];

            System.assertEquals(1, schedules.size(), 'Should create 1 driver schedule');
            System.assertEquals('Alice', schedules[0].VRNA__First_Name__c, 'First name should match');
            System.assertEquals('Brown', schedules[0].VRNA__Last_Name__c, 'Last name should match');
            System.assertEquals('Female', schedules[0].VRNA__Sex__c, 'Gender should match');
            System.assertEquals('Single', schedules[0].VRNA__Marital_Stat__c, 'Marital status should match');
        }
    }

    /**
     * @description Test driver schedule creation with null policy
     */
    @IsTest
    static void testCreateDriverScheduleRecordsWithNullPolicy() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            Map<String, Object> data = new Map<String, Object>{
                'drivers' => new List<Object>{ new Map<String, Object>{ 'firstName' => 'Test' } }
            };

            // When
            Test.startTest();
            RI_DriverScheduleCreationHelper.createDriverScheduleRecords(null, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [SELECT Id FROM VRNA__Schedule__c];
            System.assertEquals(0, schedules.size(), 'Should not create any schedules with null policy');
        }
    }

    /**
     * @description Test driver schedule creation with null data
     */
    @IsTest
    static void testCreateDriverScheduleRecordsWithNullData() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            // When
            Test.startTest();
            RI_DriverScheduleCreationHelper.createDriverScheduleRecords(policy, null);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [SELECT Id FROM VRNA__Schedule__c];
            System.assertEquals(0, schedules.size(), 'Should not create any schedules with null data');
        }
    }

    /**
     * @description Test driver schedule creation with empty drivers list
     */
    @IsTest
    static void testCreateDriverScheduleRecordsWithEmptyDrivers() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{ 'drivers' => new List<Object>() };

            // When
            Test.startTest();
            RI_DriverScheduleCreationHelper.createDriverScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [SELECT Id FROM VRNA__Schedule__c];
            System.assertEquals(0, schedules.size(), 'Should not create any schedules with empty drivers list');
        }
    }

    /**
     * @description Test driver schedule creation with multiple drivers
     */
    @IsTest
    static void testCreateDriverScheduleRecordsWithMultipleDrivers() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            Map<String, Object> driver1 = new Map<String, Object>{
                'firstName' => 'Driver',
                'lastName' => 'One',
                'dateOfBirth' => '1985-01-01',
                'gender' => 'Male',
                'maritalStatus' => 'Single',
                'driversLicenseNumber' => 'DL111111',
                'stateLicensed' => 'CA'
            };

            Map<String, Object> driver2 = new Map<String, Object>{
                'firstName' => 'Driver',
                'lastName' => 'Two',
                'dateOfBirth' => '1990-02-02',
                'gender' => 'Female',
                'maritalStatus' => 'Married',
                'driversLicenseNumber' => 'DL222222',
                'stateLicensed' => 'NY'
            };

            Map<String, Object> data = new Map<String, Object>{ 'drivers' => new List<Object>{ driver1, driver2 } };

            // When
            Test.startTest();
            RI_DriverScheduleCreationHelper.createDriverScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [
                SELECT Id, VRNA__First_Name__c, VRNA__Last_Name__c
                FROM VRNA__Schedule__c
                WHERE VRNA__Policy__c = :policy.Id
                ORDER BY VRNA__First_Name__c
            ];

            System.assertEquals(2, schedules.size(), 'Should create 2 driver schedules');
            System.assertEquals('Driver', schedules[0].VRNA__First_Name__c, 'First driver first name should match');
            System.assertEquals('One', schedules[0].VRNA__Last_Name__c, 'First driver last name should match');
            System.assertEquals('Driver', schedules[1].VRNA__First_Name__c, 'Second driver first name should match');
            System.assertEquals('Two', schedules[1].VRNA__Last_Name__c, 'Second driver last name should match');
        }
    }

    /**
     * @description Test buildDriverDisplayName in RI_DriverScheduleCreationHelper with only lastName
     */
    @IsTest
    static void testCreateDriverScheduleRecordsLastNameOnly() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            Map<String, Object> driverData = new Map<String, Object>{
                'firstName' => '', // Empty first name
                'lastName' => 'Smith', // Only last name
                'dateOfBirth' => '1985-05-15',
                'gender' => 'Female',
                'maritalStatus' => 'Married',
                'driversLicenseNumber' => 'DL789012',
                'stateLicensed' => 'NY'
            };

            Map<String, Object> data = new Map<String, Object>{ 'drivers' => new List<Object>{ driverData } };

            // When
            Test.startTest();
            RI_DriverScheduleCreationHelper.createDriverScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [
                SELECT Id, VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Full_Name__c
                FROM VRNA__Schedule__c
                WHERE VRNA__Policy__c = :policy.Id
            ];

            System.assertEquals(1, schedules.size(), 'Should create 1 driver schedule');
            System.assertEquals('Smith', schedules[0].VRNA__Full_Name__c, 'Full name should be last name only');
        }
    }

    /**
     * @description Test buildDriverDisplayName in RI_DriverScheduleCreationHelper with only firstName
     */
    @IsTest
    static void testCreateDriverScheduleRecordsFirstNameOnly() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            Map<String, Object> driverData = new Map<String, Object>{
                'firstName' => 'John', // Only first name
                'lastName' => '', // Empty last name
                'dateOfBirth' => '1985-05-15',
                'gender' => 'Male',
                'maritalStatus' => 'Single',
                'driversLicenseNumber' => 'DL789012',
                'stateLicensed' => 'NY'
            };

            Map<String, Object> data = new Map<String, Object>{ 'drivers' => new List<Object>{ driverData } };

            // When
            Test.startTest();
            RI_DriverScheduleCreationHelper.createDriverScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [
                SELECT Id, VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Full_Name__c
                FROM VRNA__Schedule__c
                WHERE VRNA__Policy__c = :policy.Id
            ];

            System.assertEquals(1, schedules.size(), 'Should create 1 driver schedule');
            System.assertEquals('John', schedules[0].VRNA__Full_Name__c, 'Full name should be first name only');
        }
    }

    /**
     * @description Test buildDriverDisplayName in RI_DriverScheduleCreationHelper with final fallback
     */
    @IsTest
    static void testCreateDriverScheduleRecordsFinalFallback() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            Map<String, Object> driverData = new Map<String, Object>{
                'firstName' => '', // Empty first name
                'lastName' => '', // Empty last name
                'dateOfBirth' => '1985-05-15',
                'gender' => 'Female',
                'maritalStatus' => 'Married',
                'driversLicenseNumber' => 'DL789012',
                'stateLicensed' => 'NY'
            };

            Map<String, Object> data = new Map<String, Object>{ 'drivers' => new List<Object>{ driverData } };

            // When
            Test.startTest();
            RI_DriverScheduleCreationHelper.createDriverScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [
                SELECT Id, VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Full_Name__c
                FROM VRNA__Schedule__c
                WHERE VRNA__Policy__c = :policy.Id
            ];

            System.assertEquals(1, schedules.size(), 'Should create 1 driver schedule');
            System.assertEquals('Driver', schedules[0].VRNA__Full_Name__c, 'Full name should be "Driver" fallback');
        }
    }

    /**
     * @description Test getDecimalValue method with null input
     */
    @IsTest
    static void testCreateDriverScheduleRecordsWithNullDecimal() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            Map<String, Object> driverData = new Map<String, Object>{
                'firstName' => 'John',
                'lastName' => 'Doe',
                'dateOfBirth' => null, // This will test getDecimalValue with null
                'gender' => 'Male',
                'maritalStatus' => 'Single',
                'driversLicenseNumber' => 'DL789012',
                'stateLicensed' => 'NY'
            };

            Map<String, Object> data = new Map<String, Object>{ 'drivers' => new List<Object>{ driverData } };

            // When
            Test.startTest();
            RI_DriverScheduleCreationHelper.createDriverScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [
                SELECT Id, VRNA__Date_of_Birth__c
                FROM VRNA__Schedule__c
                WHERE VRNA__Policy__c = :policy.Id
            ];

            System.assertEquals(1, schedules.size(), 'Should create 1 driver schedule');
            System.assertEquals(null, schedules[0].VRNA__Date_of_Birth__c, 'Date of birth should be null');
        }
    }

    /**
     * @description Test getDecimalValue method with invalid input
     */
    @IsTest
    static void testCreateDriverScheduleRecordsWithInvalidDecimal() {
        User user = [SELECT Id FROM User WHERE Username = 'test.driver.schedule@yopmail.com' LIMIT 1];
        System.runAs(user) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            Map<String, Object> driverData = new Map<String, Object>{
                'firstName' => 'John',
                'lastName' => 'Doe',
                'dateOfBirth' => 'invalid-date', // This will test getDecimalValue with invalid input
                'gender' => 'Male',
                'maritalStatus' => 'Single',
                'driversLicenseNumber' => 'DL789012',
                'stateLicensed' => 'NY'
            };

            Map<String, Object> data = new Map<String, Object>{ 'drivers' => new List<Object>{ driverData } };

            // When
            Test.startTest();
            RI_DriverScheduleCreationHelper.createDriverScheduleRecords(policy, data);
            Test.stopTest();

            // Then
            List<VRNA__Schedule__c> schedules = [
                SELECT Id, VRNA__Date_of_Birth__c
                FROM VRNA__Schedule__c
                WHERE VRNA__Policy__c = :policy.Id
            ];

            System.assertEquals(1, schedules.size(), 'Should create 1 driver schedule');
            System.assertEquals(
                null,
                schedules[0].VRNA__Date_of_Birth__c,
                'Date of birth should be null for invalid input'
            );
        }
    }
}
