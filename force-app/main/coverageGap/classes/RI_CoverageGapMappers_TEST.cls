/**
 * @author: Davleen Kaur
 * @date: 2025-09-18
 * @description Test class for individual Coverage Gap Analysis mapper classes.
 *              
 */
@IsTest
private class RI_CoverageGapMappers_TEST {

	@IsTest
	static void testCoverageQueryService() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account Query Service ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Policy_Number__c = 'QUERY-TEST-' + System.currentTimeMillis();
		policy.VRNA__Address_1__c = '123 Test St';
		policy.VRNA__City__c = 'Test City';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Postal_Code__c = '12345';
		insert policy;

		// Create vehicle
		VRNA__PL_Vehicle__c vehicle = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
		vehicle.VRNA__Vehicle_VINIdentifier__c = '1HGBH41JXMN' + String.valueOf(System.currentTimeMillis()).right(6);
		insert vehicle;

		// Create driver schedule
		VRNA__PL_Schedule__c schedule = RI_TestUtility.createPLDriverSchedule(policy.Id, null);
		schedule.RecordTypeId = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
			.get('PL Drivers')
			.getRecordTypeId();
		insert schedule;

		// Create coverage options
		VRNA__PL_Coverage_Options__c coverage = RI_TestUtility.createAutoCoverage(policy.Id, 100000, 300000, 100000);
		insert coverage;

		// Create property
		Property__c property = new Property__c(
			Account__c = account.Id,
			Property_Street__c = '123 Test St',
			Property_City__c = 'Test City',
			Property_State__c = 'CA',
			Property_Postal_Code__c = '12345',
			Year_Built__c = '2010'
		);
		insert property;

		Test.startTest();
		RI_CoverageQueryService queryService = new RI_CoverageQueryService();
		RI_PolicyDetailsResponse details = queryService.getPolicyDetails(policy);
		Test.stopTest();

		// Verify the response structure
		System.assertNotEquals(null, details, 'Response should not be null');
		System.assertEquals(policy.Id, details.policy.Id, 'Policy should match');
		System.assertNotEquals(null, details.coverages, 'Coverages should not be null');
		System.assertNotEquals(null, details.vehicles, 'Vehicles should not be null');
		System.assertNotEquals(null, details.schedules, 'Schedules should not be null');
		System.assertNotEquals(null, details.properties, 'Properties should not be null');
		System.assertNotEquals(null, details.relatedPolicyTypes, 'Related policy types should not be null');
	}

	@IsTest
	static void testPolicyMapper() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account Policy Mapper ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Policy_Number__c = 'POLICY-MAPPER-' + System.currentTimeMillis();
		policy.VRNA__Address_1__c = '123 Test St';
		policy.VRNA__City__c = 'Test City';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Postal_Code__c = '12345';
		policy.VRNA__Annualized_Premium__c = 1200.00;
		insert policy;

		Test.startTest();
		Map<String, Object> policyInfo = RI_PolicyMapper.mapPolicyToDto(policy);
		Map<String, Object> premiums = RI_PolicyMapper.mapPremiumsToDto(policy);
		Test.stopTest();

		// Verify policy mapping
		System.assertNotEquals(null, policyInfo, 'Policy info should not be null');
		System.assertEquals('Personal Auto', policyInfo.get('policyType'), 'Should contain policy type');
		System.assertEquals(policy.VRNA__Policy_Number__c, policyInfo.get('policyNumber'), 'Should contain policy number');

		// Verify premiums mapping
		System.assertNotEquals(null, premiums, 'Premiums should not be null');
		System.assertEquals(1200.00, premiums.get('annualPremium'), 'Should contain annual premium');
	}

	@IsTest
	static void testPropertyMapper() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account Property Mapper ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Homeowners';
		policy.VRNA__Address_1__c = '123 Test St';
		policy.VRNA__City__c = 'Test City';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Postal_Code__c = '12345';
		insert policy;

		Property__c property = new Property__c(
			Account__c = account.Id,
			Property_Street__c = '123 Test St',
			Property_City__c = 'Test City',
			Property_State__c = 'CA',
			Property_Postal_Code__c = '12345',
			Year_Built__c = '2010'
		);
		insert property;

		// Create coverage with replacement cost data
		VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c();
		coverage.VRNA__Policy__c = policy.Id;
		coverage.VRNA__Dwelling_LimitAmount__c = 500000;
		coverage.VRNA__Replacement_Cost_Percent__c = '100';
		insert coverage;

		Test.startTest();
		List<Map<String, Object>> propertyDetails = RI_PropertyMapper.mapPropertyDetailsToDto(property, new List<VRNA__PL_Coverage_Options__c>{coverage});
		Test.stopTest();

		// Verify property mapping
		System.assertNotEquals(null, propertyDetails, 'Property details should not be null');
		System.assertEquals(1, propertyDetails.size(), 'Should contain one property detail');
		
		Map<String, Object> propertyDetail = propertyDetails[0];
		System.assertEquals('2010', propertyDetail.get('builtYear'), 'Should contain built year');
		System.assert(propertyDetail.containsKey('replacementCost'), 'Should contain replacement cost');
		System.assertEquals(500000, propertyDetail.get('replacementCost'), 'Should calculate replacement cost correctly');
	}

	@IsTest
	static void testCoverageOptionsMapper() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account Coverage Options ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Homeowners';
		insert policy;

		// Create coverage options
		VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c();
		coverage.VRNA__Policy__c = policy.Id;
		coverage.VRNA__Dwelling_LimitAmount__c = 500000;
		coverage.VRNA__LossOfUse_LimitAmount__c = 100000;
		coverage.VRNA__Medical_Expenses_Each_Person__c = 5000;
		coverage.VRNA__Base_Deductible__c = 1000;
		coverage.VRNA__Annual_Hurricane_Deductible__c = 5000;
		insert coverage;

		// Create related policy types
		Map<String, Object> relatedPolicyTypes = new Map<String, Object>();
		relatedPolicyTypes.put('Flood', 'included');
		relatedPolicyTypes.put('Earthquake', 'included');

		Test.startTest();
		Map<String, Object> coverages = RI_CoverageOptionsMapper.mapCoveragesToDto(new List<VRNA__PL_Coverage_Options__c>{coverage}, relatedPolicyTypes);
		Map<String, Object> deductibles = RI_CoverageOptionsMapper.mapDeductiblesToDto(new List<VRNA__PL_Coverage_Options__c>{coverage});
		Test.stopTest();

		// Verify coverage mapping
		System.assertNotEquals(null, coverages, 'Coverages should not be null');
		System.assertEquals(500000, coverages.get('Coverage A'), 'Should contain Coverage A (Dwelling)');
		System.assertEquals(100000, coverages.get('Coverage D'), 'Should contain Coverage D (Loss of Use)');
		System.assertEquals(5000, coverages.get('MedPay'), 'Should contain MedPay');
		System.assertEquals('included', coverages.get('Flood'), 'Should include Flood policy');
		System.assertEquals('included', coverages.get('Earthquake'), 'Should include Earthquake policy');

		// Verify deductible mapping
		System.assertNotEquals(null, deductibles, 'Deductibles should not be null');
		System.assertEquals(1000, deductibles.get('baseDeductible'), 'Should contain base deductible');
		System.assertEquals(5000, deductibles.get('hurricaneDeductible'), 'Should contain hurricane deductible');
	}

	@IsTest
	static void testDriverMapper() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account Driver Mapper ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		insert policy;

		// Create driver schedule
		VRNA__PL_Schedule__c schedule = RI_TestUtility.createPLDriverSchedule(policy.Id, null);
		
		// Try to get the PL Drivers RecordType, if it doesn't exist, create a mock one
		try {
			schedule.RecordTypeId = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
				.get('PL Drivers')
				.getRecordTypeId();
		} catch (Exception e) {
			// If RecordType doesn't exist, query for any available RecordType
			List<RecordType> availableRecordTypes = [SELECT Id, Name FROM RecordType 
				WHERE SObjectType = 'VRNA__PL_Schedule__c' LIMIT 1];
			if (!availableRecordTypes.isEmpty()) {
				schedule.RecordTypeId = availableRecordTypes[0].Id;
			}
		}
		
		schedule.VRNA__Driver_BirthDate__c = Date.today().addYears(-30);
		schedule.VRNA__Driver_LicenseNumberIdentifier__c = 'D' + String.valueOf(System.currentTimeMillis()).right(8);
		schedule.VRNA__Driver_LicensedStateOrProvinceCode__c = 'CA';
		schedule.VRNA__Driver_LicensedDate__c = Date.today().addYears(-10);
		schedule.VRNA__Driver_GivenName__c = 'John';
		schedule.VRNA__Driver_Surname__c = 'Doe';
		insert schedule;
		
		// Query the schedule back to ensure RecordType relationship is populated
		// Include all fields that the mapper needs
		schedule = [SELECT Id, RecordTypeId, RecordType.Name, 
			VRNA__Driver_BirthDate__c, 
			VRNA__Driver_LicenseNumberIdentifier__c, 
			VRNA__Driver_LicensedStateOrProvinceCode__c, 
			VRNA__Driver_LicensedDate__c,
			VRNA__Driver_GivenName__c,
			VRNA__Driver_Surname__c
			FROM VRNA__PL_Schedule__c WHERE Id = :schedule.Id];

		Test.startTest();
		List<Map<String, Object>> drivers = RI_DriverMapper.mapDriversToDto(new List<VRNA__PL_Schedule__c>{schedule});
		Test.stopTest();

		// Verify driver mapping
		System.assertNotEquals(null, drivers, 'Drivers should not be null');
		System.assertEquals(1, drivers.size(), 'Should contain one driver');
		
		Map<String, Object> driver = drivers[0];
		System.assert(driver.containsKey('name'), 'Should contain name');
		System.assert(driver.containsKey('age'), 'Should contain age');
		System.assert(driver.containsKey('licenseNumber'), 'Should contain license number');
		System.assert(driver.containsKey('licensedState'), 'Should contain licensed state');
		System.assert(driver.containsKey('licenseIssueDate'), 'Should contain license issue date');
	}

	@IsTest
	static void testVehicleMapper() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account Vehicle Mapper ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		insert policy;

		// Create vehicle
		VRNA__PL_Vehicle__c vehicle = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
		vehicle.VRNA__Vehicle_VINIdentifier__c = '1HGBH41JXMN' + String.valueOf(System.currentTimeMillis()).right(6);
		vehicle.VRNA__Vehicle_ModelYear__c = '2021';
		vehicle.VRNA__Vehicle_ModelName__c = 'Civic';
		vehicle.VRNA__Vehicle_ManufacturersName__c = 'Honda';
		vehicle.VRNA__Vehicle_Collision_DeductibleAmount__c = 500;
		vehicle.VRNA__Vehicle_Comprehensive_DeductibleAmount__c = 500;
		insert vehicle;

		// Create coverage options
		VRNA__PL_Coverage_Options__c coverage = RI_TestUtility.createAutoCoverage(policy.Id, 100000, 300000, 100000);
		coverage.VRNA__Bodily_Injury_Liability_Each_Person__c = 100000;
		coverage.VRNA__Bodily_Injury_Liability_Each_Accident__c = 300000;
		coverage.VRNA__Property_Damage_Liability__c = 100000;
		insert coverage;

		Test.startTest();
		List<Map<String, Object>> vehicles = RI_VehicleMapper.mapVehiclesToDto(new List<VRNA__PL_Vehicle__c>{vehicle}, new List<VRNA__PL_Coverage_Options__c>{coverage});
		Test.stopTest();

		// Verify vehicle mapping
		System.assertNotEquals(null, vehicles, 'Vehicles should not be null');
		System.assertEquals(1, vehicles.size(), 'Should contain one vehicle');
		
		Map<String, Object> vehicleData = vehicles[0];
		System.assert(vehicleData.containsKey('vin'), 'Should contain VIN');
		System.assert(vehicleData.containsKey('year'), 'Should contain year');
		System.assert(vehicleData.containsKey('make'), 'Should contain make');
		System.assert(vehicleData.containsKey('model'), 'Should contain model');
		System.assert(vehicleData.containsKey('coverages'), 'Should contain coverages');
		System.assert(vehicleData.containsKey('deductibles'), 'Should contain deductibles');
		
		// Verify coverages
		Map<String, Object> coverages = (Map<String, Object>) vehicleData.get('coverages');
		System.assertEquals('100000/300000', coverages.get('Bodily Injury Liability'), 'Should contain BI coverage');
		System.assertEquals(100000, coverages.get('Property Damage Liability'), 'Should contain PD coverage');
		
		// Verify deductibles
		Map<String, Object> deductibles = (Map<String, Object>) vehicleData.get('deductibles');
		System.assertEquals(500, deductibles.get('Collision'), 'Should contain collision deductible');
		System.assertEquals(500, deductibles.get('Comprehensive'), 'Should contain comprehensive deductible');
	}

	@IsTest
	static void testCoverageMapperIntegration() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account Coverage Mapper ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Policy_Number__c = 'COVERAGE-MAPPER-' + System.currentTimeMillis();
		policy.VRNA__Address_1__c = '123 Test St';
		policy.VRNA__City__c = 'Test City';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Postal_Code__c = '12345';
		policy.VRNA__Annualized_Premium__c = 1200.00;
		insert policy;

		// Create vehicle
		VRNA__PL_Vehicle__c vehicle = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
		vehicle.VRNA__Vehicle_VINIdentifier__c = '1HGBH41JXMN' + String.valueOf(System.currentTimeMillis()).right(6);
		vehicle.VRNA__Vehicle_ModelYear__c = '2021';
		vehicle.VRNA__Vehicle_ModelName__c = 'Civic';
		vehicle.VRNA__Vehicle_ManufacturersName__c = 'Honda';
		vehicle.VRNA__Vehicle_Collision_DeductibleAmount__c = 500;
		vehicle.VRNA__Vehicle_Comprehensive_DeductibleAmount__c = 500;
		insert vehicle;

		// Create driver schedule
		VRNA__PL_Schedule__c schedule = RI_TestUtility.createPLDriverSchedule(policy.Id, null);
		schedule.RecordTypeId = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
			.get('PL Drivers')
			.getRecordTypeId();
		schedule.VRNA__Driver_BirthDate__c = Date.today().addYears(-30);
		schedule.VRNA__Driver_LicenseNumberIdentifier__c = 'D' + String.valueOf(System.currentTimeMillis()).right(8);
		schedule.VRNA__Driver_LicensedStateOrProvinceCode__c = 'CA';
		insert schedule;

		// Create coverage options
		VRNA__PL_Coverage_Options__c coverage = RI_TestUtility.createAutoCoverage(policy.Id, 100000, 300000, 100000);
		coverage.VRNA__Base_Deductible__c = 1000;
		coverage.VRNA__Annual_Hurricane_Deductible__c = 5000;
		insert coverage;

		// Create property
		Property__c property = new Property__c(
			Account__c = account.Id,
			Property_Street__c = '123 Test St',
			Property_City__c = 'Test City',
			Property_State__c = 'CA',
			Property_Postal_Code__c = '12345',
			Year_Built__c = '2010'
		);
		insert property;

		Test.startTest();
		RI_CoverageQueryService queryService = new RI_CoverageQueryService();
		RI_PolicyDetailsResponse details = queryService.getPolicyDetails(policy);
		
		String jsonBody = RI_CoverageMapper.buildCoverageJson(details);
		Test.stopTest();

		// Verify JSON structure
		System.assertNotEquals(null, jsonBody, 'JSON body should not be null');
		
		Map<String, Object> parsedBody = (Map<String, Object>) JSON.deserializeUntyped(jsonBody);
		System.assertEquals('Personal Auto', parsedBody.get('policyType'), 'Should contain policy type');
		System.assert(parsedBody.containsKey('vehicles'), 'Should contain vehicles array');
		System.assert(parsedBody.containsKey('coverages'), 'Should contain coverages');
		System.assert(parsedBody.containsKey('deductibles'), 'Should contain deductibles');
		System.assert(parsedBody.containsKey('drivers'), 'Should contain drivers array');
		System.assert(parsedBody.containsKey('propertyDetails'), 'Should contain property details');
		System.assert(parsedBody.containsKey('premiums'), 'Should contain premiums');
	}

	@IsTest
	static void testEmptyDataHandling() {
		// Test with null/empty data
		Test.startTest();
		
		// Test empty coverages
		Map<String, Object> emptyCoverages = RI_CoverageOptionsMapper.mapCoveragesToDto(new List<VRNA__PL_Coverage_Options__c>(), new Map<String, Object>());
		System.assertNotEquals(null, emptyCoverages, 'Empty coverages should return empty map');
		
		// Test empty deductibles
		Map<String, Object> emptyDeductibles = RI_CoverageOptionsMapper.mapDeductiblesToDto(new List<VRNA__PL_Coverage_Options__c>());
		System.assertNotEquals(null, emptyDeductibles, 'Empty deductibles should return empty map');
		
		// Test empty drivers
		List<Map<String, Object>> emptyDrivers = RI_DriverMapper.mapDriversToDto(new List<VRNA__PL_Schedule__c>());
		System.assertNotEquals(null, emptyDrivers, 'Empty drivers should return empty list');
		System.assertEquals(0, emptyDrivers.size(), 'Empty drivers should return empty list');
		
		// Test empty vehicles
		List<Map<String, Object>> emptyVehicles = RI_VehicleMapper.mapVehiclesToDto(new List<VRNA__PL_Vehicle__c>(), new List<VRNA__PL_Coverage_Options__c>());
		System.assertNotEquals(null, emptyVehicles, 'Empty vehicles should return empty list');
		System.assertEquals(0, emptyVehicles.size(), 'Empty vehicles should return empty list');
		
		// Test empty property details
		List<Map<String, Object>> emptyPropertyDetails = RI_PropertyMapper.mapPropertyDetailsToDto(null, new List<VRNA__PL_Coverage_Options__c>());
		System.assertNotEquals(null, emptyPropertyDetails, 'Empty property details should return empty list');
		System.assertEquals(0, emptyPropertyDetails.size(), 'Empty property details should return empty list');
		
		Test.stopTest();
	}
}
