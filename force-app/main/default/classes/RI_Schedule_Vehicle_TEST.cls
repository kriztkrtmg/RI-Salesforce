@IsTest
public class RI_Schedule_Vehicle_TEST {
	@IsTest
	static void testvehicleScheduleInsert() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account');
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		insert policy;

		VRNA__PL_Vehicle__c vrnaVehicle;
		VRNA__PL_Vehicle__c vrnaLocation;

		Test.startTest();
		vrnaVehicle = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
		insert vrnaVehicle;

		Test.stopTest();

		// Assert the results or query the database to verify the changes
		VRNA__PL_Vehicle__c createdVehicleSchedules = [
			SELECT Id, PL_Vehicle_Assets__c
			FROM VRNA__PL_Vehicle__c
			WHERE Id = :vrnaVehicle.Id
			LIMIT 1
		];

		System.assertNotEquals(
			null,
			createdVehicleSchedules.PL_Vehicle_Assets__c,
			'Vehicle__c should be created in VRNA__PL_Vehicle__c'
		);
	}

	@IsTest
	static void testVehicleScheduleUpdate() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account');
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		insert policy;

		VRNA__PL_Vehicle__c vrnaVehicle;

		Test.startTest();
		vrnaVehicle = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
		insert vrnaVehicle;

		VRNA__PL_Vehicle__c createdVehicleSchedules = [
			SELECT Id, PL_Vehicle_Assets__c, VRNA__Vehicle_ManufacturersName__c
			FROM VRNA__PL_Vehicle__c
			WHERE Id = :vrnaVehicle.Id
			LIMIT 1
		];

		createdVehicleSchedules.VRNA__Vehicle_ManufacturersName__c = 'SUZUKI';
		update createdVehicleSchedules;
		Test.stopTest();

		// Assert the results or query the database to verify the changes
		Vehicle__c updatedVehicle = [
			SELECT Id, Make__c
			FROM Vehicle__c
			WHERE Id = :createdVehicleSchedules.PL_Vehicle_Assets__c
			LIMIT 1
		];

		System.assertNotEquals(null, updatedVehicle, 'Vehicle__c should be created in VRNA__PL_Vehicle__c');
		System.assertEquals('SUZUKI', updatedVehicle.Make__c, 'Vehicle__c model year should be updated');
	}
}
