/**
 * @author: Davleen Kaur
 * @date: 2025-09-18
 * @description Comprehensive test class for the Coverage Gap Analysis.
 *              Tests the integration of RI_CoverageQueryService, RI_CoverageMapper, and all other mappers.
 */
@IsTest
private class RI_CoverageGapScheduler_TEST {
	
	/**
	 * @description Mock class for successful coverage gap analysis API callouts
	 * Returns mock responses for token generation and coverage analysis endpoints
	 */
	private class CoverageGapCalloutMock implements HttpCalloutMock {
		private String policyId;
		
		/**
		 * @description Constructor for the mock callout
		 * @param policyId The policy ID to include in mock responses
		 */
		public CoverageGapCalloutMock(String policyId) {
			this.policyId = policyId;
		}
		/**
		 * @description Returns a successful HTTP response for testing
		 * @param req The HTTP request
		 * @return HTTPResponse with mock data
		 */
		public HTTPResponse respond(HTTPRequest req) {
			HttpResponse res = new HttpResponse();
			if (req.getEndpoint().contains('/token')) {
				res.setStatusCode(200);
				res.setBody(
					'{"status":200,"message":"Token generated successfully","timestamp":"2025-09-18T14:46:55.770009Z","data":{"access_token":"dummy_token","token_type":"bearer"}}'
				);
			} else if (req.getEndpoint().contains('/api/v1/policy/coverage_analysis')) {
				res.setStatusCode(200);
				res.setBody(
					'{"status":200,"message":"Coverage gap analysis completed","timestamp":"2025-09-18T14:46:55.770009Z","data":{"policy_id":"' +
						policyId +
						'","analysis_id":"18ea5bfa-82b7-4ca5-a71e-17f94a1983ae","compliance_status":"Non-Compliant","violations":[{"rule_category":"State Minimum","issue":"Bodily Injury coverage below state minimum","recommendation":"Increase to 25/50","justification":"Does not meet 2025 legal minimum for CA","source":"State Regulations"}],"non_violations":[],"coverage_flags":[{"coverage_area":"Collision","your_coverage":"500","recommendation":"Consider increasing to 1000","justification":"Higher deductible may reduce premium but increase out-of-pocket costs"}],"analysis_summary":"Policy has compliance violations and coverage gaps that need attention."}}'
				);
			} else {
				res.setStatusCode(400);
				res.setBody('{"error":"Unexpected endpoint"}');
			}
			return res;
		}
	}

	/**
	 * @description Mock class for failed coverage gap analysis API callouts
	 * Returns error responses to simulate API failures
	 */
	private class CoverageGapCalloutFailedMock implements HttpCalloutMock {
		/**
		 * @description Returns a failed HTTP response for testing error scenarios
		 * @param req The HTTP request
		 * @return HTTPResponse with error status
		 */
		public HTTPResponse respond(HTTPRequest req) {
			HttpResponse res = new HttpResponse();
			res.setStatusCode(400);
			res.setBody('{"error":"API call failed"}');
			return res;
		}
	}

	/**
	 * @description Tests the complete batch execution flow with new architecture
	 * Verifies that policies are processed and coverage gap analysis responses are stored
	 */
	@IsTest
	static void testBatchExecution() {
		// Create all required test data before Test.startTest()
		Account account = RI_TestUtility.createAccount('Test Account Coverage Gap ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Effective_Date__c = Date.today().addDays(-10);
		policy.VRNA__Expiration_Date__c = Date.today().addDays(355);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Policy_Number__c = 'TEST-' + System.currentTimeMillis();
		policy.VRNA__Address_1__c = '123 Test St';
		policy.VRNA__City__c = 'Test City';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Postal_Code__c = '12345';
		insert policy;

		// Create vehicle with specific coverage and deductible data
		VRNA__PL_Vehicle__c vehicle = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
		vehicle.VRNA__Vehicle_VINIdentifier__c = '1HGBH41JXMN' + String.valueOf(System.currentTimeMillis()).right(6);
		vehicle.VRNA__Vehicle_ModelYear__c = '2021';
		vehicle.VRNA__Vehicle_ModelName__c = 'Civic';
		vehicle.VRNA__Vehicle_ManufacturersName__c = 'Honda';
		vehicle.VRNA__Vehicle_Collision_DeductibleAmount__c = 500;
		vehicle.VRNA__Vehicle_Comprehensive_DeductibleAmount__c = 500;
		vehicle.VRNA__Vehicle_UninsuredMotorist_PropDmgPALimit__c = 25000;
		insert vehicle;

		// Create driver schedule
		VRNA__PL_Schedule__c schedule = RI_TestUtility.createPLDriverSchedule(policy.Id, null);
		schedule.RecordTypeId = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
			.get('PL Drivers')
			.getRecordTypeId();
		schedule.VRNA__Driver_BirthDate__c = Date.today().addYears(-30);
		schedule.VRNA__Driver_LicenseNumberIdentifier__c = 'D' + String.valueOf(System.currentTimeMillis()).right(8);
		schedule.VRNA__Driver_LicensedStateOrProvinceCode__c = 'CA';
		schedule.VRNA__Driver_LicensedDate__c = Date.today().addYears(-10);
		insert schedule;

		// Create coverage options with the specific fields
		VRNA__PL_Coverage_Options__c coverage = RI_TestUtility.createAutoCoverage(policy.Id, 25000, 50000, 25000);
		coverage.VRNA__Uninsured_Underinsured_Motorists_BI__c = 25000;
		coverage.VRNA__Underinsured_Motorist_BI_Combined_Single__c = 25000;
		insert coverage;

		// Create property for homeowners policies
		Property__c property = new Property__c(
			Account__c = account.Id,
			Property_Street__c = '123 Test St',
			Property_City__c = 'Test City',
			Property_State__c = 'CA',
			Property_Postal_Code__c = '12345',
			Year_Built__c = '2010'
		);
		insert property;

		// Create Kaleidoscope credentials
		RI_Kaleidoscope_Creds__c setting = new RI_Kaleidoscope_Creds__c(
			url__c = 'https://qa-api.example.com/',
			username__c = 'user',
			password__c = 'user'
		);
		insert setting;

		// Register the mock
		Test.setMock(HttpCalloutMock.class, new CoverageGapCalloutMock(policy.Id));

		Test.startTest();
		Set<Id> policyIds = new Set<Id>{ policy.Id };
		RI_CoverageGapScheduler scheduler = new RI_CoverageGapScheduler(policyIds);
		Database.executeBatch(scheduler, 1);
		Test.stopTest();

		// Verify the policy was updated with coverage gap analysis
		VRNA__Policy__c updatedPolicy = [SELECT Coverage_Gap_Analysis_Response__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
		System.assertNotEquals(null, updatedPolicy.Coverage_Gap_Analysis_Response__c, 'Coverage Gap Analysis should be set');
		System.assert(updatedPolicy.Coverage_Gap_Analysis_Response__c.contains('Non-Compliant'), 'Should contain compliance status');
		System.assert(updatedPolicy.Coverage_Gap_Analysis_Response__c.contains('Bodily Injury coverage below state minimum'), 'Should contain violation details');
		System.assert(updatedPolicy.Coverage_Gap_Analysis_Response__c.contains('"violations"'), 'Should contain violations array');
		System.assert(updatedPolicy.Coverage_Gap_Analysis_Response__c.contains('"coverage_flags"'), 'Should contain coverage flags array');
	}

	/**
	 * @description Tests the RI_CoverageQueryService integration
	 * Verifies that policy details are correctly fetched and structured
	 */
	@IsTest
	static void testCoverageQueryServiceIntegration() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account Query Service ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Policy_Number__c = 'QUERY-' + System.currentTimeMillis();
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

	/**
	 * @description Tests the RI_CoverageMapper integration
	 * Verifies that JSON is correctly built using the mapper architecture
	 */
	@IsTest
	static void testCoverageMapperIntegration() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account Mapper ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Policy_Number__c = 'MAPPER-' + System.currentTimeMillis();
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

	/**
	 * @description Tests homeowners policy processing
	 * Verifies property details, coverage mapping, and related policy types
	 */
	@IsTest
	static void testHomeownersPolicy(){
		// Create test data for homeowners policy
		Account account = RI_TestUtility.createAccount('Test Account Homeowners New ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Homeowners';
		policy.VRNA__Address_1__c = '123 Test St';
		policy.VRNA__City__c = 'Test City';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Postal_Code__c = '12345';
		policy.VRNA__Policy_Number__c = 'HOME-NEW-' + System.currentTimeMillis();
		policy.VRNA__Annualized_Premium__c = 1500.00;
		insert policy;

		// Create property with matching address
		Property__c property = new Property__c(
			Account__c = account.Id,
			Property_Street__c = '123 Test St',
			Property_City__c = 'Test City',
			Property_State__c = 'CA',
			Property_Postal_Code__c = '12345',
			Year_Built__c = '2010'
		);
		insert property;

		// Create homeowners coverage
		VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c();
		coverage.VRNA__Policy__c = policy.Id;
		coverage.VRNA__Dwelling_LimitAmount__c = 500000;
		coverage.VRNA__LossOfUse_LimitAmount__c = 100000;
		coverage.VRNA__Medical_Expenses_Each_Person__c = 5000;
		coverage.VRNA__Base_Deductible__c = 1000;
		coverage.VRNA__Annual_Hurricane_Deductible__c = 5000;
		coverage.VRNA__Replacement_Cost_Percent__c = '100'; // 100% replacement cost
		insert coverage;

		Test.startTest();
		RI_CoverageQueryService queryService = new RI_CoverageQueryService();
		RI_PolicyDetailsResponse details = queryService.getPolicyDetails(policy);
		
		String jsonBody = RI_CoverageMapper.buildCoverageJson(details);
		Test.stopTest();

		// Verify request body contains homeowners-specific data
		Map<String, Object> parsedBody = (Map<String, Object>) JSON.deserializeUntyped(jsonBody);
		
		System.assertEquals('Homeowners', parsedBody.get('policyType'), 'Should be homeowners policy');
		System.assert(parsedBody.containsKey('propertyDetails'), 'Should contain property details');
		
		// Verify coverages contain homeowners fields
		Map<String, Object> coverages = (Map<String, Object>) parsedBody.get('coverages');
		System.assert(coverages.containsKey('Coverage A'), 'Should contain Coverage A (Dwelling)');
		System.assert(coverages.containsKey('Coverage D'), 'Should contain Coverage D (Loss of Use)');
		System.assert(coverages.containsKey('MedPay'), 'Should contain MedPay');
		
		// Verify deductibles contain homeowners fields
		Map<String, Object> deductibles = (Map<String, Object>) parsedBody.get('deductibles');
		System.assert(deductibles.containsKey('baseDeductible'), 'Should contain base deductible');
		System.assert(deductibles.containsKey('hurricaneDeductible'), 'Should contain hurricane deductible');
		
		// Verify property details
		List<Object> propertyDetails = (List<Object>) parsedBody.get('propertyDetails');
		System.assertNotEquals(null, propertyDetails, 'Property details should not be null');
		if (!propertyDetails.isEmpty()) {
			Map<String, Object> propertyDetail = (Map<String, Object>) propertyDetails[0];
			System.assertEquals('2010', propertyDetail.get('builtYear'), 'Should contain built year');
			System.assert(propertyDetail.containsKey('replacementCost'), 'Should contain replacement cost');
		}
	}

	/**
	 * @description Tests related policy types integration
	 * Verifies that related policies are correctly identified and included in coverage mapping
	 */
	@IsTest
	static void testRelatedPolicyTypesIntegration() {
		// Create test data for homeowners policy with related policies
		Account account = RI_TestUtility.createAccount('Test Account Related Policies ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c homeownersPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
		homeownersPolicy.VRNA__Policy_Type__c = 'Homeowners';
		homeownersPolicy.VRNA__Policy_Number__c = 'HOME-REL-' + System.currentTimeMillis();
		insert homeownersPolicy;

		// Create related policies
		VRNA__Policy__c floodPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
		floodPolicy.VRNA__Policy_Type__c = 'Flood';
		floodPolicy.VRNA__Policy_Number__c = 'FLOOD-' + System.currentTimeMillis();
		insert floodPolicy;

		VRNA__Policy__c earthquakePolicy = RI_TestUtility.createPolicy(account.Id, null, false);
		earthquakePolicy.VRNA__Policy_Type__c = 'Earthquake';
		earthquakePolicy.VRNA__Policy_Number__c = 'EQ-' + System.currentTimeMillis();
		insert earthquakePolicy;

		// Create homeowners coverage
		VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c();
		coverage.VRNA__Policy__c = homeownersPolicy.Id;
		coverage.VRNA__Dwelling_LimitAmount__c = 500000;
		insert coverage;

		Test.startTest();
		RI_CoverageQueryService queryService = new RI_CoverageQueryService();
		RI_PolicyDetailsResponse details = queryService.getPolicyDetails(homeownersPolicy);
		
		String jsonBody = RI_CoverageMapper.buildCoverageJson(details);
		Test.stopTest();

		// Verify related policy types are included
		Map<String, Object> parsedBody = (Map<String, Object>) JSON.deserializeUntyped(jsonBody);
		Map<String, Object> coverages = (Map<String, Object>) parsedBody.get('coverages');
		
		System.assertEquals('included', coverages.get('Flood'), 'Should include Flood policy');
		System.assertEquals('included', coverages.get('Earthquake'), 'Should include Earthquake policy');
	}

	/**
	 * @description Tests failed batch execution with 
	 * Verifies that policies are not updated when API calls fail
	 */
	@IsTest
	static void testFailedBatchExecutionWithNewArchitecture() {
		Account account = RI_TestUtility.createAccount('Test Account Failed New ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__Policy_Number__c = 'FAILED-NEW-' + System.currentTimeMillis();
		insert policy;

		RI_Kaleidoscope_Creds__c setting = new RI_Kaleidoscope_Creds__c(
			url__c = 'https://qa-api.example.com',
			username__c = 'user',
			password__c = 'user'
		);
		insert setting;

		// Register the failed mock
		Test.setMock(HttpCalloutMock.class, new CoverageGapCalloutFailedMock());

		Test.startTest();
		Set<Id> policyIds = new Set<Id>{ policy.Id };
		RI_CoverageGapScheduler scheduler = new RI_CoverageGapScheduler(policyIds);
		Database.executeBatch(scheduler, 1);
		Test.stopTest();

		// Verify the policy was not updated
		VRNA__Policy__c updatedPolicy = [SELECT Coverage_Gap_Analysis_Response__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
		System.assertEquals(null, updatedPolicy.Coverage_Gap_Analysis_Response__c, 'Coverage Gap Analysis should not be set');
	}

	/**
	 * @description Tests the schedulable interface execution with new architecture
	 * Verifies that the scheduler can be executed without errors when no policy IDs are provided
	 */
	@IsTest
	static void testSchedulableExecution() {
		// Create Kaleidoscope credentials for the scheduler to work
		RI_Kaleidoscope_Creds__c setting = new RI_Kaleidoscope_Creds__c(
			url__c = 'https://qa-api.example.com/',
			username__c = 'user',
			password__c = 'user'
		);
		insert setting;

		Test.startTest();
		RI_CoverageGapScheduler scheduler = new RI_CoverageGapScheduler(new Set<Id>());
		scheduler.execute(null);
		Test.stopTest();
		
		// Verify that the scheduler executes without throwing exceptions
		System.assert(true, 'Schedulable interface should execute without errors');
	}

	/**
	 * @description Tests multiple vehicles processing with new architecture
	 * Verifies that different vehicles have different deductibles but same policy coverages
	 */
	@IsTest
	static void testMultipleVehicles() {
		// Create test data with multiple vehicles
		Account account = RI_TestUtility.createAccount('Test Account Multiple Vehicles New ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__Policy_Number__c = 'MULTI-NEW-' + System.currentTimeMillis();
		policy.VRNA__Address_1__c = '123 Test St';
		policy.VRNA__City__c = 'Test City';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Postal_Code__c = '12345';
		insert policy;

		// Create first vehicle
		VRNA__PL_Vehicle__c vehicle1 = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
		vehicle1.VRNA__Vehicle_VINIdentifier__c = '1HGBH41JXMN' + String.valueOf(System.currentTimeMillis()).right(6);
		vehicle1.VRNA__Vehicle_ModelYear__c = '2021';
		vehicle1.VRNA__Vehicle_ModelName__c = 'Civic';
		vehicle1.VRNA__Vehicle_ManufacturersName__c = 'Honda';
		vehicle1.VRNA__Vehicle_Collision_DeductibleAmount__c = 500;
		vehicle1.VRNA__Vehicle_Comprehensive_DeductibleAmount__c = 500;
		insert vehicle1;

		// Create second vehicle with different deductibles
		VRNA__PL_Vehicle__c vehicle2 = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
		vehicle2.VRNA__Vehicle_VINIdentifier__c = '2HGBH41JXMN' + String.valueOf(System.currentTimeMillis() + 1).right(6);
		vehicle2.VRNA__Vehicle_ModelYear__c = '2020';
		vehicle2.VRNA__Vehicle_ModelName__c = 'Camry';
		vehicle2.VRNA__Vehicle_ManufacturersName__c = 'Toyota';
		vehicle2.VRNA__Vehicle_Collision_DeductibleAmount__c = 1000;
		vehicle2.VRNA__Vehicle_Comprehensive_DeductibleAmount__c = 250;
		insert vehicle2;

		// Create coverage options
		VRNA__PL_Coverage_Options__c coverage = RI_TestUtility.createAutoCoverage(policy.Id, 100000, 300000, 100000);
		insert coverage;

		Test.startTest();
		RI_CoverageQueryService queryService = new RI_CoverageQueryService();
		RI_PolicyDetailsResponse details = queryService.getPolicyDetails(policy);
		
		String jsonBody = RI_CoverageMapper.buildCoverageJson(details);
		Test.stopTest();

		// Verify request body contains both vehicles with different deductibles
		Map<String, Object> parsedBody = (Map<String, Object>) JSON.deserializeUntyped(jsonBody);
		
		List<Object> vehicles = (List<Object>) parsedBody.get('vehicles');
		System.assertEquals(2, vehicles.size(), 'Should contain 2 vehicles');
		
		// Verify each vehicle has the correct deductibles
		Map<String, Object> vehicle1Data = (Map<String, Object>) vehicles[0];
		Map<String, Object> vehicle2Data = (Map<String, Object>) vehicles[1];
		
		Map<String, Object> vehicle1Deductibles = (Map<String, Object>) vehicle1Data.get('deductibles');
		Map<String, Object> vehicle2Deductibles = (Map<String, Object>) vehicle2Data.get('deductibles');
		
		// Both vehicles should have the same policy-level coverages but different deductibles
		Map<String, Object> vehicle1Coverages = (Map<String, Object>) vehicle1Data.get('coverages');
		Map<String, Object> vehicle2Coverages = (Map<String, Object>) vehicle2Data.get('coverages');
		
		System.assertEquals(vehicle1Coverages.get('Bodily Injury Liability'), vehicle2Coverages.get('Bodily Injury Liability'), 'Both vehicles should have same BI coverage');
		System.assertEquals(vehicle1Coverages.get('Property Damage Liability'), vehicle2Coverages.get('Property Damage Liability'), 'Both vehicles should have same PD coverage');
		
		// Verify different deductibles
		System.assertNotEquals(vehicle1Deductibles.get('Collision'), vehicle2Deductibles.get('Collision'), 'Vehicles should have different collision deductibles');
		System.assertNotEquals(vehicle1Deductibles.get('Comprehensive'), vehicle2Deductibles.get('Comprehensive'), 'Vehicles should have different comprehensive deductibles');
	}
}
