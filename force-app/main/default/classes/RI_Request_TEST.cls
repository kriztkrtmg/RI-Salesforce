@IsTest
public class RI_Request_TEST {
	@testSetup
	static void setup() {
		User adminUser = RI_TestUtility.createAdminUser();
	}

	@IsTest
	static void testAfterInsertTrigger() {
		// Start test context
		Test.startTest();

		// Create Request records
		Request__c req1 = RI_TestUtility.createRequest('001', 'Individual Code', 'CA');
		Request__c req2 = RI_TestUtility.createRequest('002', 'Individual Code', 'TX');

		insert new List<Request__c>{ req1, req2 };

		// Assert that corresponding Appointment__c records were created
		List<Appointment__c> appointments = [
			SELECT Code__c, Code_Type__c, State__c, Carrier__c, Carrier_Appointment_Status__c, Agent__c, Request__c
			FROM Appointment__c
			WHERE Request__c IN :new Set<Id>{ req1.Id, req2.Id }
		];

		System.assertEquals(2, appointments.size(), 'Two Appointment records should be created.');
		System.assertEquals('001', appointments[0].Code__c);
		System.assertEquals('002', appointments[1].Code__c);

		Test.stopTest();
	}

	@IsTest
	static void testAfterUpdateTrigger() {
		// Start test context
		Test.startTest();

		Id adminUserId = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1].Id;
		// Insert initial Request record
		Request__c req1 = RI_TestUtility.createRequest('003', 'Individual Code', 'NY');
		insert req1;

		// Fetch corresponding Appointment__c record
		Appointment__c appointment = [
			SELECT
				Id,
				OwnerId,
				Code__c,
				Code_Type__c,
				State__c,
				Carrier__c,
				Carrier_Appointment_Status__c,
				Carrier_Appointment_Status_Date__c,
				Agent__c
			FROM Appointment__c
			WHERE Request__c = :req1.Id
			LIMIT 1
		];

		// Update Request record
		req1.OwnerId = adminUserId;
		req1.Code__c = '004';
		req1.State_Applied_For__c = 'NJ';
		req1.Carrier_Appointment_Status__c = 'Initiated';
		req1.Carrier_Appointment_Status_Date__c = Date.today();
		update req1;

		// Assert that the corresponding Appointment__c record was updated
		Appointment__c updatedAppointment = [
			SELECT
				OwnerId,
				Code__c,
				Code_Type__c,
				State__c,
				Carrier__c,
				Carrier_Appointment_Status__c,
				Carrier_Appointment_Status_Date__c,
				Agent__c
			FROM Appointment__c
			WHERE Request__c = :req1.Id
			LIMIT 1
		];

		System.assertEquals(adminUserId, updatedAppointment.OwnerId, 'Owner should be updated.');
		System.assertEquals('004', updatedAppointment.Code__c, 'Appointment code should be updated.');
		System.assertEquals('NJ', updatedAppointment.State__c, 'Appointment state should be updated.');
		System.assertEquals(
			'Initiated',
			updatedAppointment.Carrier_Appointment_Status__c,
			'Appointment Status should be updated.'
		);
		System.assertEquals(
			Date.today(),
			updatedAppointment.Carrier_Appointment_Status_Date__c,
			'Appointment Status Date should be updated.'
		);

		Test.stopTest();
	}

	@IsTest
	static void testNoAppointmentForNonAppointmentRequest() {
		// Start test context
		Test.startTest();

		// Create a Request__c record that should not trigger an Appointment creation
		Request__c req = new Request__c();
		req.Request_Type__c = 'Carrier Appointment';
		req.Request_Subtype__c = 'Termination';
		insert req;

		// Assert no Appointment__c records are created
		List<Appointment__c> appointments = [SELECT Id FROM Appointment__c WHERE Request__c = :req.Id];
		System.assertEquals(
			0,
			appointments.size(),
			'No Appointment records should be created for a non-appointment request.'
		);

		Test.stopTest();
	}

	@IsTest
	static void testNoDataUpdate() {
		// Start test context
		Test.startTest();

		// Step 1: Insert a Request__c record and create the associated Appointment__c record
		Request__c req = RI_TestUtility.createRequest('008', 'Individual Code', 'CA');
		req.Carrier_Appointment_Status__c = 'Initiated';
		req.Carrier_Appointment_Status_Date__c = Date.today();
		insert req;

		// Step 2: Capture the initial Appointment__c record
		Appointment__c initialAppointment = [
			SELECT
				Code__c,
				Code_Type__c,
				State__c,
				Carrier__c,
				Carrier_Appointment_Status__c,
				Carrier_Appointment_Status_Date__c,
				Agent__c
			FROM Appointment__c
			WHERE Request__c = :req.Id
			LIMIT 1
		];

		// Step 3: Update a non-related field in the Request__c record (this should not affect the Appointment__c)
		req.Why_do_you_need_this_carrier__c = 'Test Reason';
		update req;

		// Step 4: Fetch the Appointment__c record again and compare it with the initial values
		Appointment__c unchangedAppointment = [
			SELECT
				Code__c,
				Code_Type__c,
				State__c,
				Carrier__c,
				Carrier_Appointment_Status__c,
				Carrier_Appointment_Status_Date__c,
				Agent__c
			FROM Appointment__c
			WHERE Request__c = :req.Id
			LIMIT 1
		];

		// Step 5: Assert that the Appointment__c record remains unchanged
		System.assertEquals(
			initialAppointment.Code__c,
			unchangedAppointment.Code__c,
			'Code__c should remain unchanged.'
		);
		System.assertEquals(
			initialAppointment.Code_Type__c,
			unchangedAppointment.Code_Type__c,
			'Code_Type__c should remain unchanged.'
		);
		System.assertEquals(
			initialAppointment.State__c,
			unchangedAppointment.State__c,
			'State__c should remain unchanged.'
		);
		System.assertEquals(
			initialAppointment.Carrier__c,
			unchangedAppointment.Carrier__c,
			'Carrier__c should remain unchanged.'
		);
		System.assertEquals(
			initialAppointment.Carrier_Appointment_Status__c,
			unchangedAppointment.Carrier_Appointment_Status__c,
			'Carrier_Appointment_Status__c should remain unchanged.'
		);
		System.assertEquals(
			initialAppointment.Carrier_Appointment_Status_Date__c,
			unchangedAppointment.Carrier_Appointment_Status_Date__c,
			'Carrier_Appointment_Status_Date__c should remain unchanged.'
		);
		System.assertEquals(
			initialAppointment.Agent__c,
			unchangedAppointment.Agent__c,
			'Agent__c should remain unchanged.'
		);

		Test.stopTest();
	}

	static void testSetShowToastOnCarrierAppointmentStatusChange() {
		Test.startTest();

		// Create Request records
		Request__c newRequest = RI_TestUtility.createRequest('001', 'Individual Code', 'CA');
		newRequest.Carrier_Appointment_Status__c = 'Not Started';
		insert newRequest;

		// Fetch the Request__c record and update the Request
		Request__c request = [
			SELECT Id, Carrier_Appointment_Status__c
			FROM Request__c
			WHERE Id = :newRequest.Id
			LIMIT 1
		];
		request.Carrier_Appointment_Status__c = 'Initiated';
		update request;

		// Fetch the updated record
		Request__c updatedRequest = [
			SELECT Id, Show_Toast_On_Appointment_Update__c
			FROM Request__c
			WHERE Id = :request.Id
			LIMIT 1
		];

		// Assert
		System.assertEquals(
			true,
			updatedRequest.Show_Toast_On_Appointment_Update__c,
			'Show_Toast_On_Appointment_Update__c should be set to true when Carrier_Appointment_Status__c changes'
		);

		Test.stopTest();
	}

	@IsTest
	static void testShowToastNotSetWhenStatusUnchanged() {
		Test.startTest();

		// Create Request records
		Request__c newRequest = RI_TestUtility.createRequest('002', 'Individual Code', 'FL');
		newRequest.Carrier_Appointment_Status__c = 'Initiated';
		insert newRequest;
		// Fetch the Request__c record and update the Request
		Request__c request = [
			SELECT Id, State_Applied_For__c
			FROM Request__c
			WHERE Id = :newRequest.Id
			LIMIT 1
		];
		request.State_Applied_For__c = 'TX';
		update request;

		// Fetch the updated record
		Request__c updatedRequest = [
			SELECT Id, Show_Toast_On_Appointment_Update__c
			FROM Request__c
			WHERE Id = :request.Id
			LIMIT 1
		];

		// Assert
		System.assertEquals(
			false,
			updatedRequest.Show_Toast_On_Appointment_Update__c,
			'Show_Toast_On_Appointment_Update__c should not be set when Carrier_Appointment_Status__c remains unchanged'
		);
		Test.stopTest();
	}
}
