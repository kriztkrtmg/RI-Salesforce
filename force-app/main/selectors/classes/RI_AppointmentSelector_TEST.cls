/**
 * @description       : Test class for RI_AppointmentSelector class.
 *                      This class tests the functionality of retrieving appointments by agent ID.
 * @author            : Ranjan Koirala
 * @last modified on  : 08-07-2025
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
private class RI_AppointmentSelector_TEST {
    private static User testUser = RI_TestUtility.createAdminUser();

    /**
     * @description Test getAppointmentsByAgent method with valid agent ID
     */
    @IsTest
    static void testGetAppointmentsByAgentValidAgent() {
        // Create test accounts
        Account agentAccount = RI_TestUtility.createEmployeeAccount('Test Agent', testUser.Id);
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');

        System.runAs(testUser) {
            insert new List<Account>{ agentAccount, carrierAccount };

            // Create test appointment
            Appointment__c appointment = RI_TestUtility.createAppointment('CODEX0TEST', 'Independent Code', 'GA');
            appointment.Agent__c = agentAccount.Id;
            appointment.Carrier_Appointment_Status__c = 'Initiated';
            insert appointment;

            Test.startTest();
            List<Appointment__c> appointments = RI_AppointmentSelector.getAppointmentsByAgent(agentAccount.Id);
            Test.stopTest();

            // Verify results
            System.assertEquals(1, appointments.size(), 'Should return 1 appointment for the test agent');

            // Verify appointment details
            Appointment__c resultAppointment = appointments[0];
            System.assertNotEquals(null, resultAppointment.Id, 'Appointment should have an ID');
            System.assertNotEquals(null, resultAppointment.Name, 'Appointment should have a name');
            System.assertNotEquals(
                null,
                resultAppointment.Carrier_Appointment_Status__c,
                'Appointment should have a status'
            );
        }
    }

    /**
     * @description Test getAppointmentsByAgent method with agent that has no appointments
     */
    @IsTest
    static void testGetAppointmentsByAgentNoAppointments() {
        System.runAs(testUser) {
            // Create a new agent account with no appointments
            Account newAgent = RI_TestUtility.createEmployeeAccount('New Agent', UserInfo.getUserId());
            insert newAgent;

            Test.startTest();
            List<Appointment__c> appointments = RI_AppointmentSelector.getAppointmentsByAgent(newAgent.Id);
            Test.stopTest();

            // Verify results
            System.assertEquals(0, appointments.size(), 'Should return 0 appointments for agent with no appointments');
        }
    }

    /**
     * @description Test getAppointmentsByAgent method with null, empty, and invalid agent IDs
     */
    @IsTest
    static void testGetAppointmentsByAgentInvalidInputs() {
        System.runAs(testUser) {
            String invalidAgentId = RI_TestUtility.getFakeId(Account.SObjectType);

            Test.startTest();
            List<Appointment__c> nullResult = RI_AppointmentSelector.getAppointmentsByAgent(null);
            List<Appointment__c> emptyResult = RI_AppointmentSelector.getAppointmentsByAgent('');
            List<Appointment__c> invalidResult = RI_AppointmentSelector.getAppointmentsByAgent(invalidAgentId);
            Test.stopTest();

            // Verify results
            System.assertEquals(0, nullResult.size(), 'Should return 0 appointments for null agent ID');
            System.assertEquals(0, emptyResult.size(), 'Should return 0 appointments for empty agent ID');
            System.assertEquals(0, invalidResult.size(), 'Should return 0 appointments for invalid agent ID');
        }
    }

    /**
     * @description Test getAppointmentsByAgent method with multiple appointments
     */
    @IsTest
    static void testGetAppointmentsByAgentMultipleAppointments() {
        // Create test accounts
        Account agentAccount = RI_TestUtility.createEmployeeAccount('Test Agent', testUser.Id);
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');

        // Insert accounts in System.runAs to separate DML operations
        System.runAs(testUser) {
            insert new List<Account>{ agentAccount, carrierAccount };

            // Create multiple test appointments
            List<Appointment__c> appointments = new List<Appointment__c>();

            Appointment__c appointment1 = RI_TestUtility.createAppointment('CODE001', 'Independent Code', 'GA');
            appointment1.Agent__c = agentAccount.Id;
            appointment1.Carrier_Appointment_Status__c = 'Initiated';
            appointments.add(appointment1);

            Appointment__c appointment2 = RI_TestUtility.createAppointment('CODE002', 'Master/Parent Code', 'TX');
            appointment2.Agent__c = agentAccount.Id;
            appointment2.Carrier_Appointment_Status__c = 'Applied';
            appointments.add(appointment2);

            Appointment__c appointment3 = RI_TestUtility.createAppointment('CODE003', 'Individual Agent Code', 'CA');
            appointment3.Agent__c = agentAccount.Id;
            appointment3.Carrier_Appointment_Status__c = 'Followed Up';
            appointments.add(appointment3);

            insert appointments;

            Test.startTest();
            List<Appointment__c> results = RI_AppointmentSelector.getAppointmentsByAgent(agentAccount.Id);
            Test.stopTest();

            // Verify results
            System.assertEquals(3, results.size(), 'Should return 3 appointments for the test agent');
        }
    }

    /**
     * @description Test getAppointmentsByAgent method with different agents
     */
    @IsTest
    static void testGetAppointmentsByAgentDifferentAgents() {
        // Create test accounts
        Account agentAccount1 = RI_TestUtility.createEmployeeAccount('Test Agent 1', testUser.Id);
        Account agentAccount2 = RI_TestUtility.createEmployeeAccount('Test Agent 2', testUser.Id);
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');

        // Insert accounts in System.runAs to separate DML operations
        System.runAs(testUser) {
            insert new List<Account>{ agentAccount1, agentAccount2, carrierAccount };

            // Create appointments for different agents
            List<Appointment__c> appointments = new List<Appointment__c>();

            Appointment__c appointment1 = RI_TestUtility.createAppointment('CODE001', 'Independent Code', 'GA');
            appointment1.Agent__c = agentAccount1.Id;
            appointment1.Carrier_Appointment_Status__c = 'Initiated';
            appointments.add(appointment1);

            Appointment__c appointment2 = RI_TestUtility.createAppointment('CODE002', 'Master/Parent Code', 'TX');
            appointment2.Agent__c = agentAccount2.Id;
            appointment2.Carrier_Appointment_Status__c = 'Applied';
            appointments.add(appointment2);

            insert appointments;

            Test.startTest();
            List<Appointment__c> results1 = RI_AppointmentSelector.getAppointmentsByAgent(agentAccount1.Id);
            List<Appointment__c> results2 = RI_AppointmentSelector.getAppointmentsByAgent(agentAccount2.Id);
            Test.stopTest();

            // Verify results
            System.assertEquals(1, results1.size(), 'Should return 1 appointment for agent 1');
            System.assertEquals(1, results2.size(), 'Should return 1 appointment for agent 2');
        }
    }
}
