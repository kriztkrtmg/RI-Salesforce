@IsTest
public class RI_Schedule_TEST {
	private static final Id DRIVER_RECORDTYPE_ID = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
		.get('PL Drivers')
		.getRecordTypeId();
	private static final Id LOCATION_RECORDTYPE_ID = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
		.get('Locations')
		.getRecordTypeId();

	@IsTest
	static void testScheduleInsert() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account');
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		insert policy;

		VRNA__PL_Schedule__c vrnaDriver;
		VRNA__PL_Schedule__c vrnaLocation;

		// Enqueue the queueable for execution
		Test.startTest();
		vrnaDriver = RI_TestUtility.createPLDriverSchedule(policy.Id, null);
		vrnaDriver.RecordTypeId = DRIVER_RECORDTYPE_ID;
		insert vrnaDriver;
		vrnaLocation = RI_TestUtility.createPLLocationSchedule(policy.Id, null);
		vrnaLocation.RecordTypeId = LOCATION_RECORDTYPE_ID;
		insert vrnaLocation;
		Test.stopTest();

		// Assert the results or query the database to verify the changes
		VRNA__PL_Schedule__c createdDriverSchedules = [
			SELECT Id, PL_Driver_Assets__c
			FROM VRNA__PL_Schedule__c
			WHERE Id = :vrnaDriver.Id
			LIMIT 1
		];
		System.assertNotEquals(
			null,
			createdDriverSchedules.PL_Driver_Assets__c,
			'Driver__c should be created in VRNA__PL_Schedule__c'
		);

		VRNA__PL_Schedule__c createdLocationSchedules = [
			SELECT Id, PL_Property_Assets__c
			FROM VRNA__PL_Schedule__c
			WHERE Id = :vrnaLocation.Id
			LIMIT 1
		];
		System.assertNotEquals(
			null,
			createdLocationSchedules.PL_Property_Assets__c,
			'Location__c should be created in VRNA__PL_Schedule__c'
		);
	}

	@IsTest
	static void testScheduleUpdate() {
		// Create test data
		Account account = RI_TestUtility.createAccount('Test Account');
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		insert policy;

		VRNA__PL_Schedule__c vrnaDriver;
		VRNA__PL_Schedule__c vrnaLocation;

		// Enqueue the queueable for execution
		Test.startTest();
		vrnaDriver = RI_TestUtility.createPLDriverSchedule(policy.Id, null);
		vrnaDriver.RecordTypeId = DRIVER_RECORDTYPE_ID;
		insert vrnaDriver;

		VRNA__PL_Schedule__c createdDriverSchedules = [
			SELECT Id, PL_Driver_Assets__c, VRNA__Driver_GivenName__c
			FROM VRNA__PL_Schedule__c
			WHERE Id = :vrnaDriver.Id
			LIMIT 1
		];
		createdDriverSchedules.VRNA__Driver_GivenName__c = 'Updated first name';
		update createdDriverSchedules;

		vrnaLocation = RI_TestUtility.createPLLocationSchedule(policy.Id, null);
		vrnaLocation.RecordTypeId = LOCATION_RECORDTYPE_ID;
		insert vrnaLocation;

		VRNA__PL_Schedule__c createdLocationSchedules = [
			SELECT Id, PL_Property_Assets__c
			FROM VRNA__PL_Schedule__c
			WHERE Id = :vrnaLocation.Id
			LIMIT 1
		];
		createdLocationSchedules.VRNA__Location_PhysicalAddress_StateOrProvince__c = 'NH';
		update createdLocationSchedules;
		Test.stopTest();

		// Assert the results or query the database to verify the changes
		Driver__c updatedDriver = [
			SELECT Id, First_Name__c
			FROM Driver__c
			WHERE Id = :createdDriverSchedules.PL_Driver_Assets__c
			LIMIT 1
		];
		System.assertNotEquals(null, updatedDriver, 'Driver__c should be created in VRNA__PL_Schedule__c');
		System.assertEquals(
			'Updated first name',
			updatedDriver.First_Name__c,
			'Driver__c first name should be updated'
		);

		Property__c updatedProperty = [
			SELECT Id, Property_State__c
			FROM Property__c
			WHERE Id = :createdLocationSchedules.PL_Property_Assets__c
			LIMIT 1
		];
		System.assertEquals('NH', updatedProperty.Property_State__c, 'Location__c state should be updated');
	}
}
