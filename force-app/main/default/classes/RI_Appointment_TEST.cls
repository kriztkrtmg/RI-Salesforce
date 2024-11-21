@IsTest
public class RI_Appointment_TEST {
	@IsTest
	static void testSetShowToastOnCarrierAppointmentStatusChange() {
		Test.startTest();

		// Initialize
		Appointment__c newAppointment = RI_TestUtility.createAppointment('TEST1', 'Independent Code', 'GA');
		insert newAppointment;

		// Fetch the Appointment__c record and update the Appointment
		Appointment__c appointment = [
			SELECT Id, State__c, Carrier_Appointment_Status__c, Show_Toast__c
			FROM Appointment__c
			WHERE Id = :newAppointment.Id
			LIMIT 1
		];
		appointment.Carrier_Appointment_Status__c = 'Initiated';
		update appointment;

		// Fetch the updated record
		Appointment__c updatedAppointment = [
			SELECT Id, Show_Toast__c
			FROM Appointment__c
			WHERE Id = :appointment.Id
			LIMIT 1
		];

		// Assert
		System.assertEquals(
			true,
			updatedAppointment.Show_Toast__c,
			'Show_Toast__c should be set to true when Carrier_Appointment_Status__c changes'
		);
		Test.stopTest();
	}

	@IsTest
	static void testShowToastNotSetWhenStatusUnchanged() {
		Test.startTest();

		// Initialize
		Appointment__c newAppointment = RI_TestUtility.createAppointment('TEST2', 'Independent Code', 'FL');
		insert newAppointment;

		// Fetch the Appointment__c record and update the Appointment
		Appointment__c appointment = [
			SELECT Id, State__c, Carrier_Appointment_Status__c, Show_Toast__c
			FROM Appointment__c
			WHERE Id = :newAppointment.Id
			LIMIT 1
		];
		appointment.State__c = 'TX';
		update appointment;

		// Fetch the updated record
		Appointment__c updatedAppointment = [
			SELECT Id, Show_Toast__c
			FROM Appointment__c
			WHERE Id = :appointment.Id
			LIMIT 1
		];

		// Assert
		System.assertEquals(
			false,
			updatedAppointment.Show_Toast__c,
			'Show_Toast__c should not be set when Carrier_Appointment_Status__c remains unchanged'
		);

		Test.stopTest();
	}
}
