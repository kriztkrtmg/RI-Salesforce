@isTest
private class RI_CarrierAppointmentControllerTest {
	private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

	@testSetup
	static void setupData() {
		// Create Agent Account with role fields
		User userTest = RI_TestUtility.createUser('Test', 'User', profileId);
		userTest.Email = 'am@example.com';
		userTest.VRNA__Account_Manager__c = true;
		userTest.VRNA__Producer__c = true;
		userTest.Id = null;
		insert userTest;

		Account accountEmployee = RI_TestUtility.createEmployeeAccount('Employee Account', userTest.Id);
		accountEmployee.Type = 'Employee';
		insert accountEmployee;

		// Create Appointment record
		Appointment__c appointment = RI_TestUtility.createAppointment('12345', 'Independent Code', 'GA');
		appointment.Agent__c = accountEmployee.Id;
		insert appointment;
	}

	@isTest
	static void testGetAppointmentsWithFilters() {
		RI_CarrierAppointmentController.AppointmentFilter filter = new RI_CarrierAppointmentController.AppointmentFilter();
		filter.state = 'GA';
		filter.carrier = 'Test Carrier';
		filter.agent = 'Test User';
		filter.carrierCode = '12345';
		filter.userRole = 'Producer';

		Test.startTest();
		List<Appointment__c> results = RI_CarrierAppointmentController.getAppointments(filter);
		Test.stopTest();

		System.assertNotEquals(0, results.size(), 'Should return at least one appointment');
	}

	@isTest
	static void testGetAppointmentsNoFilters() {
		RI_CarrierAppointmentController.AppointmentFilter filter = new RI_CarrierAppointmentController.AppointmentFilter();

		Test.startTest();
		List<Appointment__c> results = RI_CarrierAppointmentController.getAppointments(filter);
		Test.stopTest();

		System.assertNotEquals(0, results.size(), 'Should return at least one appointment without filters');
	}

	@isTest
	static void testGetAppointmentsWithUserRoleAccountManager() {
		RI_CarrierAppointmentController.AppointmentFilter filter = new RI_CarrierAppointmentController.AppointmentFilter();
		filter.userRole = 'Account Manager';

		Test.startTest();
		List<Appointment__c> results = RI_CarrierAppointmentController.getAppointments(filter);
		Test.stopTest();

		System.assert(results.size() > 0, 'Should return appointments for Account Manager role');
	}

	@isTest
	static void testGetStatePicklistValues() {
		Test.startTest();
		List<String> states = RI_CarrierAppointmentController.getStatePicklistValues();
		Test.stopTest();

		System.assert(states != null, 'States list should not be null');
		System.assert(states.contains('CA'), 'Picklist values should contain CA');
	}
}
