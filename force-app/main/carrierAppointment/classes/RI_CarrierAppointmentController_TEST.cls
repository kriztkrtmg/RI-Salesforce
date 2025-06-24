@isTest
private class RI_CarrierAppointmentController_TEST {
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
    static void testGetAppointmentsWithAllFilters() {
        Test.startTest();
        List<Appointment__c> results = RI_CarrierAppointmentController.getAppointments(
            'GA', // state
            'Test Carrier', // carrier
            '12345', // carrierCode
            'Test User', // agent
            'Producer' // userRole
        );
        Test.stopTest();

        System.assertNotEquals(0, results.size(), 'Should return appointments when all filters match');
    }

    @isTest
    static void testGetAppointmentsNoFilters() {
        Test.startTest();
        List<Appointment__c> results = RI_CarrierAppointmentController.getAppointments(null, null, null, null, null);
        Test.stopTest();

        System.assertNotEquals(0, results.size(), 'Should return appointments without filters');
    }

    @isTest
    static void testGetAppointmentsWithUserRoleAccountManager() {
        Test.startTest();
        List<Appointment__c> results = RI_CarrierAppointmentController.getAppointments(
            null,
            null,
            null,
            null,
            'Account Manager'
        );
        Test.stopTest();

        System.assert(results.size() > 0, 'Should return appointments for Account Manager role');
    }

    @isTest
    static void testGetAppointmentsWithCarrierOnly() {
        Test.startTest();
        List<Appointment__c> results = RI_CarrierAppointmentController.getAppointments(
            null,
            'Test Carrier',
            null,
            null,
            null
        );
        Test.stopTest();

        System.assert(results.size() > 0, 'Should return appointments filtered by carrier name');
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
