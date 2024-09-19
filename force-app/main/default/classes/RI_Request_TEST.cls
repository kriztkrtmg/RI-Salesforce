@IsTest
public class RI_Request_TEST {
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

		// Insert initial Request record
		Request__c req1 = RI_TestUtility.createRequest('003', 'Individual Code', 'NY');
		insert req1;

		// Fetch corresponding Appointment__c record
		Appointment__c appointment = [
			SELECT Id, Code__c, Code_Type__c, State__c, Carrier__c, Carrier_Appointment_Status__c, Agent__c
			FROM Appointment__c
			WHERE Request__c = :req1.Id
			LIMIT 1
		];

		// Update Request record
		req1.Code__c = '004';
		req1.State_Applied_For__c = 'NJ';
		update req1;

		// Assert that the corresponding Appointment__c record was updated
		Appointment__c updatedAppointment = [
			SELECT Code__c, Code_Type__c, State__c, Carrier__c, Carrier_Appointment_Status__c, Agent__c
			FROM Appointment__c
			WHERE Request__c = :req1.Id
			LIMIT 1
		];

		System.assertEquals('004', updatedAppointment.Code__c, 'Appointment code should be updated.');
		System.assertEquals('NJ', updatedAppointment.State__c, 'Appointment state should be updated.');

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
}
