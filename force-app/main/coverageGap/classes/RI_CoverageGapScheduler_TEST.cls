@IsTest
private class RI_CoverageGapScheduler_TEST {
	
	private class CoverageGapCalloutMock implements HttpCalloutMock {
		private String policyId;
		public CoverageGapCalloutMock(String policyId) {
			this.policyId = policyId;
		}
		public HTTPResponse respond(HTTPRequest req) {
			HttpResponse res = new HttpResponse();
			if (req.getEndpoint().contains('/token')) {
				res.setStatusCode(200);
				res.setBody(
					'{"status":200,"message":"Token generated successfully","timestamp":"2025-01-27T14:46:55.770009Z","data":{"access_token":"dummy_token","token_type":"bearer"}}'
				);
			} else if (req.getEndpoint().contains('/api/v1/policy/coverage_analysis')) {
				res.setStatusCode(200);
				res.setBody(
					'{"status":200,"message":"Coverage gap analysis completed","timestamp":"2025-01-27T14:46:55.770009Z","data":{"policy_id":"' +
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

	private class CoverageGapCalloutFailedMock implements HttpCalloutMock {
		public HTTPResponse respond(HTTPRequest req) {
			HttpResponse res = new HttpResponse();
			res.setStatusCode(400);
			res.setBody('{"error":"API call failed"}');
			return res;
		}
	}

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


		// Create coverage options with the specific fields we're testing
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

	@IsTest
	static void testFailedBatchExecution() {
		Account account = RI_TestUtility.createAccount('Test Account Failed ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__Policy_Number__c = 'FAILED-' + System.currentTimeMillis();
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

	@IsTest
	static void testGetCoverageDetailsByPolicies() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account Coverage Details ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Policy_Number__c = 'COVERAGE-' + System.currentTimeMillis();
		insert policy;

		// Create vehicle with coverage data
		VRNA__PL_Vehicle__c vehicle = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
		vehicle.VRNA__Vehicle_VINIdentifier__c = '1HGBH41JXMN' + String.valueOf(System.currentTimeMillis()).right(6);
		vehicle.VRNA__Vehicle_Collision_DeductibleAmount__c = 1000;
		vehicle.VRNA__Vehicle_Comprehensive_DeductibleAmount__c = 500;
		insert vehicle;

		

		// Create coverage options
		VRNA__PL_Coverage_Options__c coverage = RI_TestUtility.createAutoCoverage(policy.Id, 100000, 300000, 100000);
		coverage.VRNA__Uninsured_Underinsured_Motorists_BI__c = 100000;
		coverage.VRNA__Underinsured_Motorist_BI_Combined_Single__c = 100000;
		insert coverage;

		Test.startTest();
		List<VRNA__Policy__c> policies = [SELECT Id,
        VRNA__Policy_Type__c,
        VRNA__Policy_Number__c,
        VRNA__Effective_Date__c,
        VRNA__Expiration_Date__c,
        VRNA__Annualized_Premium__c,
        VRNA__Address_1__c,
        VRNA__Address_2__c,
        VRNA__City__c,
        VRNA__State_txt__c,
        VRNA__Postal_Code__c,
        VRNA__Issuing_Carrier__r.Name,
        VRNA__Account__c,
        VRNA__Account__r.Name,
        VRNA__Account__r.ShippingStreet,
        VRNA__Account__r.ShippingCity,
        VRNA__Account__r.ShippingState,
        VRNA__Account__r.ShippingPostalCode
 FROM VRNA__Policy__c
 WHERE Id = :policy.Id];
		Map<Id, String> requestBodies = RI_CoverageGapScheduler.getCoverageDetailsByPolicies(policies);
		Test.stopTest();

		// Verify request body was generated
		System.assertEquals(1, requestBodies.size(), 'Should generate one request body');
		System.assert(requestBodies.containsKey(policy.Id), 'Should contain policy ID');
		
		String requestBody = requestBodies.get(policy.Id);
		System.assertNotEquals(null, requestBody, 'Request body should not be null');
		
		// Parse and verify JSON structure
		Map<String, Object> parsedBody = (Map<String, Object>) JSON.deserializeUntyped(requestBody);
		System.assertEquals('Personal Auto', parsedBody.get('policyType'), 'Should contain policy type');
		System.assert(parsedBody.containsKey('vehicles'), 'Should contain vehicles array');
		System.assert(parsedBody.containsKey('coverages'), 'Should contain coverages');
		System.assert(parsedBody.containsKey('deductibles'), 'Should contain deductibles');
		System.assert(parsedBody.containsKey('drivers'), 'Should contain drivers array');
	}

	@IsTest
	static void testSchedulableExecution() {
		Test.startTest();
		RI_CoverageGapScheduler scheduler = new RI_CoverageGapScheduler(new Set<Id>());
		scheduler.execute(null);
		Test.stopTest();
		
		// This test verifies the schedulable interface
	}

	@IsTest
	static void testHomeownersPolicyWithProperty() {
		// Create test data for homeowners policy
		Account account = RI_TestUtility.createAccount('Test Account Homeowners ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Homeowners';
		policy.VRNA__Address_1__c = '123 Test St';
		policy.VRNA__City__c = 'Test City';
		policy.VRNA__State_txt__c = 'CA';
		policy.VRNA__Postal_Code__c = '12345';
		policy.VRNA__Policy_Number__c = 'HOME-' + System.currentTimeMillis();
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
		List<VRNA__Policy__c> policies = [SELECT Id,
        VRNA__Policy_Type__c,
        VRNA__Policy_Number__c,
        VRNA__Effective_Date__c,
        VRNA__Expiration_Date__c,
        VRNA__Annualized_Premium__c,
        VRNA__Address_1__c,
        VRNA__Address_2__c,
        VRNA__City__c,
        VRNA__State_txt__c,
        VRNA__Postal_Code__c,
        VRNA__Issuing_Carrier__r.Name,
        VRNA__Account__c,
        VRNA__Account__r.Name,
        VRNA__Account__r.ShippingStreet,
        VRNA__Account__r.ShippingCity,
        VRNA__Account__r.ShippingState,
        VRNA__Account__r.ShippingPostalCode
 FROM VRNA__Policy__c
 WHERE Id = :policy.Id];
		Map<Id, String> requestBodies = RI_CoverageGapScheduler.getCoverageDetailsByPolicies(policies);
		Test.stopTest();

		// Verify request body contains homeowners-specific data
		String requestBody = requestBodies.get(policy.Id);
		Map<String, Object> parsedBody = (Map<String, Object>) JSON.deserializeUntyped(requestBody);
		
		System.assertEquals('Homeowners', parsedBody.get('policyType'), 'Should be homeowners policy');
		System.assert(parsedBody.containsKey('propertyDetails'), 'Should contain property details');
		
		// Verify coverages contain homeowners fields
		Map<String, Object> coverages = (Map<String, Object>) parsedBody.get('coverages');
		System.assert(coverages.containsKey('dwelling'), 'Should contain dwelling coverage');
		System.assert(coverages.containsKey('lossOfUse'), 'Should contain loss of use coverage');
		System.assert(coverages.containsKey('medicalExpenses'), 'Should contain medical expenses');
		
		// Verify deductibles contain homeowners fields
		Map<String, Object> deductibles = (Map<String, Object>) parsedBody.get('deductibles');
		System.assert(deductibles.containsKey('baseDeductible'), 'Should contain base deductible');
		System.assert(deductibles.containsKey('hurricaneDeductible'), 'Should contain hurricane deductible');
	}

	@IsTest
	static void testFullResponseStructure() {
		// Create minimal test data
		Account account = RI_TestUtility.createAccount('Test Account Full Response ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__Policy_Number__c = 'FULL-' + System.currentTimeMillis();
		insert policy;

		
		VRNA__PL_Schedule__c schedule = RI_TestUtility.createPLDriverSchedule(policy.Id, null);
		schedule.RecordTypeId = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
			.get('PL Drivers')
			.getRecordTypeId();
		insert schedule;

		

		RI_Kaleidoscope_Creds__c setting = new RI_Kaleidoscope_Creds__c(
			url__c = 'https://qa-api.example.com/',
			username__c = 'user',
			password__c = 'user'
		);
		insert setting;

		Test.setMock(HttpCalloutMock.class, new CoverageGapCalloutMock(policy.Id));

		Test.startTest();
		Set<Id> policyIds = new Set<Id>{ policy.Id };
		RI_CoverageGapScheduler scheduler = new RI_CoverageGapScheduler(policyIds);
		Database.executeBatch(scheduler, 1);
		Test.stopTest();

		// Verify the complete response structure
		VRNA__Policy__c updatedPolicy = [SELECT Coverage_Gap_Analysis_Response__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
		System.assertNotEquals(null, updatedPolicy.Coverage_Gap_Analysis_Response__c, 'Response should not be null');
		
		// Parse the JSON to verify structure (response contains only the data portion)
		Map<String, Object> responseData = (Map<String, Object>) JSON.deserializeUntyped(updatedPolicy.Coverage_Gap_Analysis_Response__c);
		System.assertEquals(policy.Id, responseData.get('policy_id'), 'Should contain policy ID');
		System.assertEquals('Non-Compliant', responseData.get('compliance_status'), 'Should have compliance status');
		System.assertNotEquals(null, responseData.get('violations'), 'Should have violations array');
		System.assertNotEquals(null, responseData.get('coverage_flags'), 'Should have coverage flags array');
		System.assertNotEquals(null, responseData.get('analysis_summary'), 'Should have analysis summary');
	}

	@IsTest
	static void testMultipleVehiclesWithDifferentCoverages() {
		// Create test data with multiple vehicles
		Account account = RI_TestUtility.createAccount('Test Account Multiple Vehicles ' + System.currentTimeMillis());
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Policy_Type__c = 'Personal Auto';
		policy.VRNA__Policy_Number__c = 'MULTI-' + System.currentTimeMillis();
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
		List<VRNA__Policy__c> policies = [SELECT Id,
        VRNA__Policy_Type__c,
        VRNA__Policy_Number__c,
        VRNA__Effective_Date__c,
        VRNA__Expiration_Date__c,
        VRNA__Annualized_Premium__c,
        VRNA__Address_1__c,
        VRNA__Address_2__c,
        VRNA__City__c,
        VRNA__State_txt__c,
        VRNA__Postal_Code__c,
        VRNA__Issuing_Carrier__r.Name,
        VRNA__Account__c,
        VRNA__Account__r.Name,
        VRNA__Account__r.ShippingStreet,
        VRNA__Account__r.ShippingCity,
        VRNA__Account__r.ShippingState,
        VRNA__Account__r.ShippingPostalCode
 FROM VRNA__Policy__c
 WHERE Id = :policy.Id];
		Map<Id, String> requestBodies = RI_CoverageGapScheduler.getCoverageDetailsByPolicies(policies);
		Test.stopTest();

		// Verify request body contains both vehicles with different deductibles
		String requestBody = requestBodies.get(policy.Id);
		Map<String, Object> parsedBody = (Map<String, Object>) JSON.deserializeUntyped(requestBody);
		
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
