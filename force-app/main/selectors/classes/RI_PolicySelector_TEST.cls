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
        insert policyAuto;

        VRNA__Policy__c policyAutoNoVehicle = RI_TestUtility.createPolicy(account.Id, null, false);
        policyAutoNoVehicle.VRNA__Policy_Number__c = 'POL Auto No Vehicle';
        policyAutoNoVehicle.VRNA__Policy_Type__c = 'Personal Auto';
        policyAutoNoVehicle.VRNA__Effective_Date__c = Date.today().addDays(-1);
        insert policyAutoNoVehicle;

        VRNA__Policy__c policyHome = RI_TestUtility.createPolicy(account.Id, null, false);
        policyHome.VRNA__Policy_Number__c = 'POL Home';
        policyHome.VRNA__Policy_Type__c = 'Homeowners';
        policyHome.VRNA__Effective_Date__c = Date.today().addDays(-2);
        insert policyHome;

        VRNA__Policy__c policyHomeNoSchedule = RI_TestUtility.createPolicy(account.Id, null, false);
        policyHomeNoSchedule.VRNA__Policy_Number__c = 'POL Home No Schedule';
        policyHomeNoSchedule.VRNA__Policy_Type__c = 'Homeowners';
        policyHomeNoSchedule.VRNA__Effective_Date__c = Date.today().addDays(-3);
        insert policyHomeNoSchedule;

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
        System.assertEquals(null, response.policies, 'Expected no policies for invalid policy number');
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
        String invalidPolicyId = '001000000000000';

        // Act
        RI_PolicyDetailsResponse response = RI_PolicySelector.getPolicyDetailsByPolicyId(invalidPolicyId);

        // Assert
        System.assertEquals(null, response, 'Response should be null for invalid policy ID');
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
        String invalidAccountId = '001000000000000';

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
        System.assertEquals(null, response.vehicles, 'Expected no vehicles');
        System.assertEquals(null, response.schedules, 'Expected no schedules');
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
