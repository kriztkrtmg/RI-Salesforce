/**
 * @description Test class for RI_RiskLocationService
 * @author Binod Mishra
 * @group Underwriting
 * @last modified on 2025-09-24
 */
@IsTest
private class RI_RiskLocationService_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Draft', false);
        insert testPolicy;

        // Create test underwriting submission
        Underwriting_Submission__c testSubmission = new Underwriting_Submission__c(
            Policy__c = testPolicy.Id,
            Status__c = 'Unclaimed'
        );
        insert testSubmission;
    }

    /**
     * @description Test getPremisesRecordTypeId success
     */
    @IsTest
    static void testGetPremisesRecordTypeIdSuccess() {
        // When
        Test.startTest();
        Id result = RI_RiskLocationService.getPremisesRecordTypeId();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, result, 'Should return a valid record type ID');
    }

    /**
     * @description Test getSchedulesForPolicy with valid policy
     */
    @IsTest
    static void testGetSchedulesForPolicySuccess() {
        // Given
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        Id premisesRecordTypeId = RI_RiskLocationService.getPremisesRecordTypeId();

        // Create test schedule
        VRNA__Schedule__c schedule = new VRNA__Schedule__c();
        schedule.VRNA__Policy__c = policy.Id;
        schedule.RecordTypeId = premisesRecordTypeId;
        schedule.VRNA__Address_Line_1__c = '123 Test Street';
        schedule.VRNA__City__c = 'Test City';
        schedule.VRNA__State__c = 'GA';
        schedule.VRNA__Postal_Code__c = '30309';
        schedule.VRNA__Country__c = 'US';
        schedule.VRNA__Account__c = policy.VRNA__Account__c;
        schedule.VRNA__Full_Name__c = '123 Test Street, Test City, GA 30309';
        insert schedule;

        // When
        Test.startTest();
        List<VRNA__Schedule__c> result = RI_RiskLocationService.getSchedulesForPolicy(policy.Id, premisesRecordTypeId);
        Test.stopTest();

        // Then
        System.assertNotEquals(null, result, 'Should return a list of schedules');
        System.assertEquals(1, result.size(), 'Should return one schedule');
    }

    /**
     * @description Test convertSchedulesToRiskLocations with data
     */
    @IsTest
    static void testConvertSchedulesToRiskLocations() {
        // Given
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        Id premisesRecordTypeId = RI_RiskLocationService.getPremisesRecordTypeId();

        VRNA__Schedule__c schedule = new VRNA__Schedule__c();
        schedule.VRNA__Policy__c = policy.Id;
        schedule.RecordTypeId = premisesRecordTypeId;
        schedule.VRNA__Address_Line_1__c = '123 Test Street';
        schedule.VRNA__City__c = 'Test City';
        schedule.VRNA__State__c = 'GA';
        schedule.VRNA__Postal_Code__c = '30309';
        schedule.VRNA__Country__c = 'US';
        schedule.VRNA__Account__c = policy.VRNA__Account__c;
        schedule.VRNA__Full_Name__c = '123 Test Street, Test City, GA 30309';
        insert schedule;

        List<VRNA__Schedule__c> schedules = new List<VRNA__Schedule__c>{ schedule };

        // When
        Test.startTest();
        List<Map<String, Object>> result = RI_RiskLocationService.convertSchedulesToRiskLocations(schedules);
        Test.stopTest();

        // Then
        System.assertNotEquals(null, result, 'Should return a list of risk locations');
        System.assertEquals(1, result.size(), 'Should return one risk location');

        Map<String, Object> location = result[0];
        System.assertEquals(1, location.get('locationNumber'), 'Should have location number 1');
        System.assertEquals('123 Test Street', location.get('street'), 'Should have correct street');
        System.assertEquals('Test City', location.get('city'), 'Should have correct city');
        System.assertEquals('GA', location.get('state'), 'Should have correct state');
        System.assertEquals('30309', location.get('postalCode'), 'Should have correct postal code');
        System.assertEquals('US', location.get('country'), 'Should have correct country');
    }

    /**
     * @description Test convertSchedulesToRiskLocations with empty list
     */
    @IsTest
    static void testConvertSchedulesToRiskLocationsEmpty() {
        // Given
        List<VRNA__Schedule__c> schedules = new List<VRNA__Schedule__c>();

        // When
        Test.startTest();
        List<Map<String, Object>> result = RI_RiskLocationService.convertSchedulesToRiskLocations(schedules);
        Test.stopTest();

        // Then
        System.assertNotEquals(null, result, 'Should return a list');
        System.assertEquals(0, result.size(), 'Should return empty list');
    }

    /**
     * @description Test convertSchedulesToRiskLocations with schedule without full name
     * This tests the buildFullAddress method when VRNA__Full_Name__c is blank
     */
    @IsTest
    static void testConvertSchedulesToRiskLocationsWithoutFullName() {
        // Given
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        Id premisesRecordTypeId = RI_RiskLocationService.getPremisesRecordTypeId();

        VRNA__Schedule__c schedule = new VRNA__Schedule__c();
        schedule.VRNA__Policy__c = policy.Id;
        schedule.RecordTypeId = premisesRecordTypeId;
        schedule.VRNA__Address_Line_1__c = '456 Another Street';
        schedule.VRNA__City__c = 'Another City';
        schedule.VRNA__State__c = 'FL';
        schedule.VRNA__Postal_Code__c = '33101';
        schedule.VRNA__Country__c = 'US';
        schedule.VRNA__Account__c = policy.VRNA__Account__c;
        // Don't set VRNA__Full_Name__c to test buildFullAddress method
        schedule.VRNA__Full_Name__c = null;
        insert schedule;

        List<VRNA__Schedule__c> schedules = new List<VRNA__Schedule__c>{ schedule };

        // When
        Test.startTest();
        List<Map<String, Object>> result = RI_RiskLocationService.convertSchedulesToRiskLocations(schedules);
        Test.stopTest();

        // Then
        System.assertNotEquals(null, result, 'Should return a list of risk locations');
        System.assertEquals(1, result.size(), 'Should return one risk location');

        Map<String, Object> location = result[0];
        System.assertEquals(1, location.get('locationNumber'), 'Should have location number 1');
        System.assertEquals('456 Another Street', location.get('street'), 'Should have correct street');
        System.assertEquals('Another City', location.get('city'), 'Should have correct city');
        System.assertEquals('FL', location.get('state'), 'Should have correct state');
        System.assertEquals('33101', location.get('postalCode'), 'Should have correct postal code');
        System.assertEquals('US', location.get('country'), 'Should have correct country');

        // Verify that fullAddress was built from individual fields
        String fullAddress = (String) location.get('fullAddress');
        System.assertNotEquals(null, fullAddress, 'Full address should not be null');
        System.assert(fullAddress.contains('456 Another Street'), 'Full address should contain street');
        System.assert(fullAddress.contains('Another City'), 'Full address should contain city');
        System.assert(fullAddress.contains('FL'), 'Full address should contain state');
        System.assert(fullAddress.contains('33101'), 'Full address should contain postal code');
        System.assert(fullAddress.contains('US'), 'Full address should contain country');
    }

    /**
     * @description Test convertSchedulesToRiskLocations with partial address data
     * This tests the buildFullAddress method with some blank fields
     */
    @IsTest
    static void testConvertSchedulesToRiskLocationsPartialData() {
        // Given
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        Id premisesRecordTypeId = RI_RiskLocationService.getPremisesRecordTypeId();

        VRNA__Schedule__c schedule = new VRNA__Schedule__c();
        schedule.VRNA__Policy__c = policy.Id;
        schedule.RecordTypeId = premisesRecordTypeId;
        schedule.VRNA__Address_Line_1__c = '789 Partial Street';
        schedule.VRNA__City__c = 'Partial City';
        schedule.VRNA__State__c = 'TX';
        // Leave postal code and country blank
        schedule.VRNA__Postal_Code__c = null;
        schedule.VRNA__Country__c = null;
        schedule.VRNA__Account__c = policy.VRNA__Account__c;
        schedule.VRNA__Full_Name__c = null; // Don't set full name
        insert schedule;

        List<VRNA__Schedule__c> schedules = new List<VRNA__Schedule__c>{ schedule };

        // When
        Test.startTest();
        List<Map<String, Object>> result = RI_RiskLocationService.convertSchedulesToRiskLocations(schedules);
        Test.stopTest();

        // Then
        System.assertNotEquals(null, result, 'Should return a list of risk locations');
        System.assertEquals(1, result.size(), 'Should return one risk location');

        Map<String, Object> location = result[0];
        System.assertEquals(1, location.get('locationNumber'), 'Should have location number 1');
        System.assertEquals('789 Partial Street', location.get('street'), 'Should have correct street');
        System.assertEquals('Partial City', location.get('city'), 'Should have correct city');
        System.assertEquals('TX', location.get('state'), 'Should have correct state');
        System.assertEquals(null, location.get('postalCode'), 'Postal code should be null');
        System.assertEquals(null, location.get('country'), 'Country should be null');

        // Verify that fullAddress was built from available fields only
        String fullAddress = (String) location.get('fullAddress');
        System.assertNotEquals(null, fullAddress, 'Full address should not be null');
        System.assert(fullAddress.contains('789 Partial Street'), 'Full address should contain street');
        System.assert(fullAddress.contains('Partial City'), 'Full address should contain city');
        System.assert(fullAddress.contains('TX'), 'Full address should contain state');
        // Should not contain postal code or country since they're null
        System.assert(!fullAddress.contains('null'), 'Full address should not contain null values');
    }
}
