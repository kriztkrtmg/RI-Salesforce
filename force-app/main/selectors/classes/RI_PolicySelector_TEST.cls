/**
 * @description       : Test class for RI_PolicySelector class.
 *                      This class tests the functionality of retrieving policies, vehicles, and schedules based on a phone number.
 * @author            : Arijeet
 * @last modified on  : 11-06-2024
 **/
@isTest
private class RI_PolicySelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('Test Account');
        account.VRNA__Email__c = 'account.a@yopmail.com';
        account.Phone = '2234567890';
        account.VRNA__First_Name__c = 'First Name';
        account.VRNA__Last_Name__c = 'Last Name';
        account.BillingPostalCode = '10101';
        account.ShippingPostalCode = '10101';
        insert account;

        VRNA__Policy__c policyAuto = RI_TestUtility.createPolicy(account.Id, null, false);
        policyAuto.VRNA__Policy_Number__c = 'POL Auto';
        policyAuto.VRNA__Policy_Type__c = 'Personal Auto';
        policyAuto.VRNA__Effective_Date__c = Date.today();
        // insert policyAuto;

        VRNA__Policy__c policyAutoNoVehicle = RI_TestUtility.createPolicy(account.Id, null, false);
        policyAutoNoVehicle.VRNA__Policy_Number__c = 'POL Auto No Vehicle';
        policyAutoNoVehicle.VRNA__Policy_Type__c = 'Personal Auto';
        policyAutoNoVehicle.VRNA__Effective_Date__c = Date.today().addDays(-1);
        // insert policyAutoNoVehicle;

        VRNA__Policy__c policyHome = RI_TestUtility.createPolicy(account.Id, null, false);
        policyHome.VRNA__Policy_Number__c = 'POL Home';
        policyHome.VRNA__Policy_Type__c = 'Homeowners';
        policyHome.VRNA__Effective_Date__c = Date.today().addDays(-2);
        // insert policyHome;

        VRNA__Policy__c policyHomeNoSchedule = RI_TestUtility.createPolicy(account.Id, null, false);
        policyHomeNoSchedule.VRNA__Policy_Number__c = 'POL Home No Schedule';
        policyHomeNoSchedule.VRNA__Policy_Type__c = 'Homeowners';
        policyHomeNoSchedule.VRNA__Effective_Date__c = Date.today().addDays(-3);
        // insert policyHomeNoSchedule;

        List<VRNA__Policy__c> policiesToInsert = new List<VRNA__Policy__c>{
            policyAuto,
            policyAutoNoVehicle,
            policyHome,
            policyHomeNoSchedule
        };
        insert policiesToInsert;

        VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
            VRNA__Policy__c = policyAuto.Id,
            VRNA__Vehicle_VINIdentifier__c = '1HGCM82633A123456'
        );
        insert vehicle;

        VRNA__PL_Schedule__c schedule = new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyHome.Id,
            VRNA__Reference_Loan__c = 'Loan 123'
        );
        insert schedule;
    }

    @isTest
    static void testGetPoliciesByPhoneNumberNotFound() {
        RI_PolicyDetailsResponse policyDetailsResponse = RI_PolicySelector.getPoliciesByPhoneNumber('(987) 654-3210');
        System.assertEquals(0, policyDetailsResponse.policies.size(), 'Expected no policy');
        System.assertEquals(null, policyDetailsResponse.vehicles, 'Expected no vehicle');
        System.AssertEquals(null, policyDetailsResponse.schedules, 'Expected no schedule');
    }

    @isTest
    static void testGetPoliciesByPhoneNumber() {
        String phoneNumber = '2234567890';

        RI_PolicyDetailsResponse response = RI_PolicySelector.getPoliciesByPhoneNumber(phoneNumber);

        System.assertEquals(4, response.policies.size(), 'Expected 4 policies');
        System.assertEquals(1, response.vehicles.size(), 'Expected 1 vehicle');
        System.assertEquals(1, response.schedules.size(), 'Expected 1 schedule');

        VRNA__Policy__c policyA = response.policies[0];
        VRNA__Policy__c policyANoVehicle = response.policies[1];
        VRNA__Policy__c policyH = response.policies[2];
        VRNA__Policy__c policyHNoSchedule = response.policies[3];

        System.assertNotEquals(null, policyA, 'Expected policy A to be found');
        System.assertNotEquals(null, policyANoVehicle, 'Expected policy A (no vehicle) to be found');
        System.assertNotEquals(null, policyH, 'Expected policy H to be found');
        System.assertNotEquals(null, policyHNoSchedule, 'Expected policy H (no schedule) to be found');

        System.assertEquals('POL Auto', policyA.VRNA__Policy_Number__c, 'Policy number mismatch');
        System.AssertEquals('Personal Auto', policyA.VRNA__Policy_Type__c, 'Policy type mismatch');

        System.AssertEquals('POL Home', policyH.VRNA__Policy_Number__c, 'Policy number mismatch');
        System.AssertEquals('Homeowners', policyH.VRNA__Policy_Type__c, 'Policy type mismatch');

        VRNA__PL_Vehicle__c vehicle = response.vehicles[0];
        System.assertEquals('1HGCM82633A123456', vehicle.VRNA__Vehicle_VINIdentifier__c, 'Vehicle VIN mismatch');
        System.assertEquals(policyA.id, vehicle.VRNA__Policy__c, 'Incorrect Policy for vehicle');
        System.assertNotEquals(null, vehicle.VRNA__Vehicle_VINIdentifier__c, 'VIN should be present');

        VRNA__PL_Schedule__c schedule = response.schedules[0];
        System.assertEquals('Loan 123', schedule.VRNA__Reference_Loan__c, 'Schedule reference loan mismatch');
        System.assertEquals(policyH.id, schedule.VRNA__Policy__c, 'Incorrect Policy for schedule');
        System.assertNotEquals(null, schedule.VRNA__Reference_Loan__c, 'Loan should be present');
    }

    @isTest
    static void testGetPolicyDetailsByPolicyNumberValidPolicyNumber() {
        // Arrange
        String validPolicyNumber = 'POL Auto';

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPolicyDetailsByPolicyNumber(validPolicyNumber);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(1, response.policies.size(), 'Expected 1 policy');
        System.assertEquals('POL Auto', response.policies[0].VRNA__Policy_Number__c, 'Policy number mismatch');
    }

    @isTest
    static void testGetPolicyDetailsByPolicyNumberInvalidPolicyNumber() {
        // Arrange
        String invalidPolicyNumber = 'INVALID_POLICY';

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPolicyDetailsByPolicyNumber(invalidPolicyNumber);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(
            true,
            response.policies == null || response.policies.isEmpty(),
            'Expected no policies for invalid policy number'
        );
    }

    @isTest
    static void testgetPolicyDetailsByPolicyId() {
        // Arrange
        Id policyId = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'POL Auto' LIMIT 1].Id;

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPolicyDetailsByPolicyId((String) policyId);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.policy, 'Policy should not be null');
        System.assertEquals('POL Auto', response.policy.VRNA__Policy_Number__c, 'Policy number mismatch');
    }

    @isTest
    static void testgetPolicyDetailsByPolicyIdInvalidId() {
        // Arrange
        String invalidPolicyId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].id;

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPolicyDetailsByPolicyId(invalidPolicyId);

        // Assert
        System.assertEquals(null, response, 'Response should be null for invalid policy ID');
    }

    @isTest
    static void testgetPolicyDetailsByPolicyIdWithSchedulesAndCoverages() {
        // Arrange - Create a policy with schedules and coverages
        Account account = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policyWithSchedules = RI_TestUtility.createPolicy(account.Id, null, false);
        policyWithSchedules.VRNA__Policy_Number__c = 'POL With Schedules';
        policyWithSchedules.VRNA__Policy_Type__c = 'Homeowners';
        policyWithSchedules.VRNA__Effective_Date__c = Date.today().addDays(-5);
        insert policyWithSchedules;

        // Create schedule
        VRNA__PL_Schedule__c schedule = new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyWithSchedules.Id,
            VRNA__Reference_Loan__c = 'Loan 456'
        );
        insert schedule;

        // Create coverage
        VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c(
            VRNA__Policy__c = policyWithSchedules.Id,
            VRNA__Bodily_Injury_Liability_Each_Person__c = 25000
        );
        insert coverage;

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPolicyDetailsByPolicyId(
            (String) policyWithSchedules.Id
        );

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.policy, 'Policy should not be null');
        System.assertEquals('POL With Schedules', response.policy.VRNA__Policy_Number__c, 'Policy number mismatch');
        System.assertNotEquals(null, response.schedules, 'Schedules should not be null');
        System.assertEquals(1, response.schedules.size(), 'Expected 1 schedule');
        System.assertNotEquals(null, response.coverages, 'Coverages should not be null');
        System.assertEquals(1, response.coverages.size(), 'Expected 1 coverage');
    }

    @isTest
    static void testgetPolicyDetailsByPolicyIdWithPersonalAutoAndVehicles() {
        // Arrange - Create a Personal Auto policy with vehicles
        Account account = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policyWithVehicles = RI_TestUtility.createPolicy(account.Id, null, false);
        policyWithVehicles.VRNA__Policy_Number__c = 'POL With Vehicles';
        policyWithVehicles.VRNA__Policy_Type__c = 'Personal Auto';
        policyWithVehicles.VRNA__Effective_Date__c = Date.today().addDays(-6);
        insert policyWithVehicles;

        // Create vehicle
        VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
            VRNA__Policy__c = policyWithVehicles.Id,
            VRNA__Vehicle_VINIdentifier__c = '1HGCM82633A123456'
        );
        insert vehicle;

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPolicyDetailsByPolicyId(
            (String) policyWithVehicles.Id
        );

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.policy, 'Policy should not be null');
        System.assertEquals('POL With Vehicles', response.policy.VRNA__Policy_Number__c, 'Policy number mismatch');
        System.assertEquals('Personal Auto', response.policy.VRNA__Policy_Type__c, 'Policy type mismatch');
    }

    @isTest
    static void testgetPolicyDetailsByPolicyIdWithEmptyScheduleIds() {
        // Arrange - Create a policy without any schedule junctions
        Account account = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policyNoSchedules = RI_TestUtility.createPolicy(account.Id, null, false);
        policyNoSchedules.VRNA__Policy_Number__c = 'POL No Schedules';
        policyNoSchedules.VRNA__Policy_Type__c = 'Personal Auto';
        policyNoSchedules.VRNA__Effective_Date__c = Date.today().addDays(-7);
        insert policyNoSchedules;

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPolicyDetailsByPolicyId((String) policyNoSchedules.Id);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.policy, 'Policy should not be null');
        System.assertEquals('POL No Schedules', response.policy.VRNA__Policy_Number__c, 'Policy number mismatch');
        System.assertEquals(null, response.schedules, 'Schedules should be null when no schedule IDs');
        System.assertEquals(null, response.coverages, 'Coverages should be null when no schedule IDs');
        System.assertEquals(
            true,
            response.vehicles == null || response.vehicles.isEmpty(),
            'Vehicles should be null or empty for non-Personal Auto policy'
        );
    }

    @isTest
    static void testgetPolicyDetailsByPolicyIdWithEmptySchedules() {
        // Arrange - Create a policy with schedule junction but no actual schedule
        Account account = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policyEmptySchedules = RI_TestUtility.createPolicy(account.Id, null, false);
        policyEmptySchedules.VRNA__Policy_Number__c = 'POL Empty Schedules';
        policyEmptySchedules.VRNA__Policy_Type__c = 'Homeowners';
        policyEmptySchedules.VRNA__Effective_Date__c = Date.today().addDays(-8);
        insert policyEmptySchedules;

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPolicyDetailsByPolicyId(
            (String) policyEmptySchedules.Id
        );

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.policy, 'Policy should not be null');
        System.assertEquals('POL Empty Schedules', response.policy.VRNA__Policy_Number__c, 'Policy number mismatch');
        System.assertEquals(null, response.schedules, 'Schedules should be null when schedules are empty');
        System.assertEquals(null, response.coverages, 'Coverages should be null when schedules are empty');
    }

    @isTest
    static void testgetPolicyDetailsByPolicyIdNonPersonalAutoPolicy() {
        // Arrange - Create a non-Personal Auto policy
        Account account = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policyNonAuto = RI_TestUtility.createPolicy(account.Id, null, false);
        policyNonAuto.VRNA__Policy_Number__c = 'POL Non Auto';
        policyNonAuto.VRNA__Policy_Type__c = 'Homeowners';
        policyNonAuto.VRNA__Effective_Date__c = Date.today().addDays(-9);
        insert policyNonAuto;

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPolicyDetailsByPolicyId((String) policyNonAuto.Id);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.policy, 'Policy should not be null');
        System.assertEquals('POL Non Auto', response.policy.VRNA__Policy_Number__c, 'Policy number mismatch');
        System.assertEquals('Homeowners', response.policy.VRNA__Policy_Type__c, 'Policy type mismatch');
        System.assertEquals(
            true,
            response.vehicles == null || response.vehicles.isEmpty(),
            'Vehicles should be null or empty for non-Personal Auto policy'
        );
    }

    @isTest
    static void testgetPolicyDetailsByPolicyIdCompleteFlow() {
        // Arrange - Create a Personal Auto policy with schedules, coverages, and vehicles
        Account account = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policyComplete = RI_TestUtility.createPolicy(account.Id, null, false);
        policyComplete.VRNA__Policy_Number__c = 'POL Complete';
        policyComplete.VRNA__Policy_Type__c = 'Personal Auto';
        policyComplete.VRNA__Effective_Date__c = Date.today().addDays(-10);
        insert policyComplete;

        // Create schedule
        VRNA__PL_Schedule__c schedule = new VRNA__PL_Schedule__c(
            VRNA__Policy__c = policyComplete.Id,
            VRNA__Reference_Loan__c = 'Loan 789'
        );
        insert schedule;

        // Create coverage
        VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c(
            VRNA__Policy__c = policyComplete.Id,
            VRNA__Bodily_Injury_Liability_Each_Person__c = 50000
        );
        insert coverage;
        // Create vehicle
        VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
            VRNA__Policy__c = policyComplete.Id,
            VRNA__Vehicle_VINIdentifier__c = '3HGCM82633A987654'
        );
        insert vehicle;

        // Create vehicle junction
        VRNA__PL_Vehicle_Junction__c vehicleJunction = new VRNA__PL_Vehicle_Junction__c(
            VRNA__Policy__c = policyComplete.Id,
            VRNA__PL_Vehicle__c = vehicle.Id
        );
        insert vehicleJunction;

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPolicyDetailsByPolicyId((String) policyComplete.Id);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.policy, 'Policy should not be null');
        System.assertEquals('POL Complete', response.policy.VRNA__Policy_Number__c, 'Policy number mismatch');
        System.assertEquals('Personal Auto', response.policy.VRNA__Policy_Type__c, 'Policy type mismatch');
        System.assertNotEquals(null, response.schedules, 'Schedules should not be null');
        System.assertEquals(1, response.schedules.size(), 'Expected 1 schedule');
        System.assertNotEquals(null, response.coverages, 'Coverages should not be null');
        System.assertEquals(1, response.coverages.size(), 'Expected 1 coverage');
        System.assertNotEquals(null, response.vehicles, 'Vehicles should not be null');
        System.assertEquals(1, response.vehicles.size(), 'Expected 1 vehicle');
    }

    @isTest
    static void testgetPoliciesByVINNumber() {
        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPoliciesByVINNumber('1HGCM82633A123456');

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(1, response.policies.size(), 'Expected 1 policy for VIN');
        System.assertEquals('POL Auto', response.policies[0].VRNA__Policy_Number__c, 'Policy number mismatch');
    }

    @isTest
    static void testgetPoliciesByVINNumberInvalidVIN() {
        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPoliciesByVINNumber('INVALID_VIN');

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(0, response.policies.size(), 'Expected no policies for invalid VIN');
    }

    @isTest
    static void testgetPoliciesByNameAndZip() {
        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPoliciesByNameAndZip(
            'Last Name',
            'First Name',
            '10101'
        );

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(4, response.policies.size(), 'Expected 4 policies for name and zip');
    }

    @isTest
    static void testgetPoliciesByNameAndZipInvalidData() {
        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPoliciesByNameAndZip(
            'Invalid Name',
            'Invalid First',
            '99999'
        );

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(0, response.policies.size(), 'Expected no policies for invalid name and zip');
    }

    @isTest
    static void testPolicyGetById() {
        Id policyId = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'POL Auto' LIMIT 1].Id;
        // Act
        List<VRNA__Policy__c> response = RI_PolicySelector.getPolicyById(policyId);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(1, response.size(), 'Expected 1 policy');
        System.assertEquals('POL Auto', response[0].VRNA__Policy_Number__c, 'Policy number mismatch');
    }

    @isTest
    static void testGetPoliciesByAccountId() {
        // Arrange
        Id accountId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;

        // Act
        List<VRNA__Policy__c> response = RI_PolicySelector.getPoliciesByAccountId(accountId);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(4, response.size(), 'Expected 4 policies for account');
    }

    @isTest
    static void testGetPoliciesByAccountIdInvalidId() {
        // Arrange
        Id invalidAccountId = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'POL Auto' LIMIT 1].Id;
        // Act
        List<VRNA__Policy__c> response = RI_PolicySelector.getPoliciesByAccountId(invalidAccountId);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(0, response.size(), 'Expected no policies for invalid account ID');
    }

    @isTest
    static void testGetPoliciesByPolicyNumber() {
        // Arrange
        String policyNumber = 'POL Auto';

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPoliciesByPolicyNumber(policyNumber);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(1, response.policies.size(), 'Expected 1 policy');
        System.assertEquals('POL Auto', response.policies[0].VRNA__Policy_Number__c, 'Policy number mismatch');
        System.assertEquals(1, response.vehicles.size(), 'Expected 1 vehicle');
    }

    @isTest
    static void testGetPoliciesByPolicyNumberInvalidNumber() {
        // Arrange
        String invalidPolicyNumber = 'INVALID_POLICY';

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPoliciesByPolicyNumber(invalidPolicyNumber);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(0, response.policies.size(), 'Expected no policies for invalid policy number');
        System.assertEquals(true, response.vehicles == null || response.vehicles.isEmpty(), 'Expected no vehicles');
        System.assertEquals(true, response.schedules == null || response.schedules.isEmpty(), 'Expected no schedules');
    }

    @isTest
    static void testGetPoliciesByPhoneNumberWithNullVehiclesAndSchedules() {
        // Create a policy without vehicles or schedules
        Account account = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        VRNA__Policy__c policyOther = RI_TestUtility.createPolicy(account.Id, null, false);
        policyOther.VRNA__Policy_Number__c = 'POL Other';
        policyOther.VRNA__Policy_Type__c = 'Personal Auto';
        policyOther.VRNA__Effective_Date__c = Date.today().addDays(-4);
        insert policyOther;

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPoliciesByPhoneNumber('2234567890');

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(5, response.policies.size(), 'Expected 5 policies including the new one');
        // Should still have 1 vehicle and 1 schedule from the original policies
        System.assertEquals(1, response.vehicles.size(), 'Expected 1 vehicle');
        System.assertEquals(1, response.schedules.size(), 'Expected 1 schedule');
    }

    @isTest
    static void testGetPoliciesByPhoneNumberWithSpecialCharacters() {
        // Test with phone number containing special characters
        String phoneNumberWithSpecialChars = '(223) 456-7890';

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPoliciesByPhoneNumber(phoneNumberWithSpecialChars);

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(0, response.policies.size(), 'Expected no policies for phone with special characters');
    }

    @isTest
    static void testGetPoliciesByNameAndZipWithSpecialCharacters() {
        // Test with names containing special characters
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPoliciesByNameAndZip(
            'Last\'Name',
            'First\'Name',
            '10101'
        );

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(0, response.policies.size(), 'Expected no policies for names with special characters');
    }

    @isTest
    static void testGetPoliciesByVINNumberWithSpecialCharacters() {
        // Test with VIN containing special characters
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPoliciesByVINNumber('1HGCM82633A123456\'');

        // Assert
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(0, response.policies.size(), 'Expected no policies for VIN with special characters');
    }
}
