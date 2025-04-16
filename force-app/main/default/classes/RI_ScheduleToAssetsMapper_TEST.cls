@isTest
private class RI_ScheduleToAssetsMapper_TEST {
	@isTest
	static void testMapToVehicle() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account');
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		insert policy;

		// Mock input
		VRNA__PL_Vehicle__c vrna = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
		vrna.VRNA__Vehicle_ManufacturersName__c = 'Toyota';
		vrna.VRNA__Vehicle_UseCode__c = 'A - Artisan Contractor';
		vrna.VRNA__Vehicle_PurchaseDate__c = '04/2020';

		List<Field_Pairing__mdt> pairingsVehicle = RI_ScheduleHelper.filterPairings(
			RI_FieldPairingSelector.getFieldPairingsForAssetType('Vehicle'),
			'PL_Vehicle'
		);

		Test.startTest();
		Vehicle__c result = RI_ScheduleToAssetsMapper.mapToVehicle(vrna, account.Id, pairingsVehicle);
		Test.stopTest();

		System.assertEquals('Toyota', result.Make__c, 'Make should be Toyota');
		System.assertEquals('ARTISAN', result.Vehicle_Usage_Code__c, 'Vehicle Usage Code should be Artisan Contractor');
		System.assertEquals(Date.newInstance(2020, 4, 1), result.Purchase_Date__c, 'Purchase Date should be 04/2020');
	}

	@isTest
	static void testMapToDriver() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account');
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		insert policy;

		VRNA__PL_Schedule__c schedule = RI_TestUtility.createPLDriverSchedule(policy.Id, null);
		schedule.VRNA__Driver_GenderCode__c = 'F';
		schedule.VRNA__Driver_RelationshipCode__c = 'S - Spouse';
		schedule.VRNA__Marital_Status__c = 'M - Married';
		schedule.VRNA__Driver_GivenName__c = 'Test';

		List<Field_Pairing__mdt> pairingsDriver = RI_ScheduleHelper.filterPairings(
			RI_FieldPairingSelector.getFieldPairingsForAssetType('Driver'),
			'PL_Schedule'
		);

		Test.startTest();
		Driver__c result = RI_ScheduleToAssetsMapper.mapToDriver(schedule, account.Id, pairingsDriver);
		Test.stopTest();

		System.assertEquals('FEMALE', result.Gender__c, 'Gender should be Female');
		System.assertEquals('Spouse', result.Relationship_To__c, 'Relationship should be Spouse');
		System.assertEquals('MARRIED', result.Marital_Status__c, 'Marital Status should be Married');
		System.assertEquals('Test', result.First_Name__c, 'First Name should be Test');
	}

	@isTest
	static void testMapToProperty() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account');
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		insert policy;

		VRNA__PL_Schedule__c schedule = RI_TestUtility.createPLLocationSchedule(policy.Id, null);
		schedule.VRNA__Location_PhysicalAddress_StateOrProvince__c = 'New York';

		List<Field_Pairing__mdt> pairingsProperty = RI_ScheduleHelper.filterPairings(
			RI_FieldPairingSelector.getFieldPairingsForAssetType('Property'),
			'PL_Schedule'
		);

		Test.startTest();
		Property__c result = RI_ScheduleToAssetsMapper.mapToProperty(schedule, account.Id, pairingsProperty);
		Test.stopTest();

		System.assertEquals('New York', result.Property_State__c, 'State should be New York');
	}
}
