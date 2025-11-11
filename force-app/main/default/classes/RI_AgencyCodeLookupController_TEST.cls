/**
 * @description Test class for RI_AgencyCodeLookupController and helper classes
 * @author Renegade
 * @date 2025-10-16
 */
@isTest
private class RI_AgencyCodeLookupController_TEST {
    @TestSetup
    static void setupTestData() {
        // Create admin user for test setup
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            // Create Producer User
            User producerUser = RI_TestUtility.createUser('Test', 'Producer', UserInfo.getProfileId(), false);
            producerUser.Username = 'producer' + DateTime.now().getTime() + '@test.com';
            producerUser.Email = 'producer@test.com';
            insert producerUser;

            // Create Employee Account linked to Producer User
            Account employeeAccount = RI_TestUtility.createEmployeeAccount('Test Employee', producerUser.Id);
            insert employeeAccount;

            // Create Carrier Account
            Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');
            insert carrierAccount;

            // Create additional carrier for negative testing
            Account carrierNoCodes = RI_TestUtility.createCarrierAccount('Test Carrier No Codes');
            insert carrierNoCodes;

            // Create Agency for Appointment
            Agency__c agency1 = RI_TestUtility.createAgency('Test Agency');
            agency1.Id = null;
            insert agency1;

            // Create Agency for House Policy (matches policy agency name for Platform branch logic)
            Agency__c agency2 = RI_TestUtility.createAgency('Renegade Insurance LLC');
            agency2.Id = null;
            insert agency2;

            // Create Carrier Code for Appointment
            Carrier_Code__c carrierCode1 = RI_TestUtility.createCarrierCode(carrierAccount.Id, agency1.Id);
            carrierCode1.Name = 'TEST001';
            carrierCode1.Code_Type__c = 'Master/Parent Code';
            insert carrierCode1;

            // Create Carrier Code for House Policy
            Carrier_Code__c carrierCode2 = RI_TestUtility.createCarrierCode(carrierAccount.Id, agency2.Id);
            carrierCode2.Name = 'PLATFORM001';
            carrierCode2.Code_Type__c = 'Master/Parent Code';
            insert carrierCode2;

            // Create Appointment
            Appointment__c appointment = RI_RNQTestUtility.createCarrierAppointment(
                'GA',
                carrierAccount.Id,
                employeeAccount.Id
            );
            appointment.Carrier_Code__c = carrierCode1.Id;
            appointment.State__c = 'CA;TX;GA';
            appointment.Carrier_Appointment_Status__c = 'Completed; Appointed';
            insert appointment;

            // Create Account for Policy
            Account policyAccount = RI_TestUtility.createAccount('Test Policy Account');
            insert policyAccount;

            // Create Policy (Non-House)
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(policyAccount.Id, null, false);
            policy.VRNA__Primary_Producer__c = producerUser.Id;
            policy.VRNA__Billing_Company__c = carrierAccount.Id;
            policy.VRNA__House__c = false;
            policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            policy.Billed_Via_Broker__c = true;
            policy.VRNA__Agency_Code__c = 'EXISTING123';
            insert policy;

            // Create House Policy
            VRNA__Policy__c housePolicy = RI_TestUtility.createPolicy(policyAccount.Id, null, false);
            housePolicy.VRNA__Billing_Company__c = carrierAccount.Id;
            housePolicy.VRNA__House__c = true;
            housePolicy.VRNA__Branch__c = 'Platform';
            housePolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
            housePolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            housePolicy.Billed_Via_Broker__c = true;
            insert housePolicy;

            // Create additional producer without employee account for negative testing
            User producerNoEmp = RI_TestUtility.createUser('No', 'Employee', UserInfo.getProfileId(), false);
            producerNoEmp.Username = 'noemp' + DateTime.now().getTime() + '@test.com';
            insert producerNoEmp;
        }
    }

    // ==================== MAIN CONTROLLER TESTS ====================

    @isTest
    static void testGetAgencyCodeOptionsNonHousePolicy() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = FALSE LIMIT 1];

        Test.startTest();
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = RI_AgencyCodeLookupController.getAgencyCodeOptions(
            policy.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, options, 'Options should not be null');
        System.assert(options.size() > 0, 'Should return options from appointment');
        System.assertEquals('Appointment', options[0].source, 'Should be from appointment');
    }

    @isTest
    static void testGetAgencyCodeOptionsHousePolicy() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = TRUE LIMIT 1];

        Test.startTest();
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = RI_AgencyCodeLookupController.getAgencyCodeOptions(
            policy.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, options, 'Options should not be null');
        System.assert(options.size() > 0, 'Should return options from carrier code');
        System.assertEquals('Carrier Code', options[0].source, 'Should be from carrier code');
    }

    @isTest
    static void testGetAgencyCodeOptionsEdgeCases() {
        // Test no primary producer
        VRNA__Policy__c policy1 = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = FALSE LIMIT 1];
        policy1.VRNA__Primary_Producer__c = null;
        update policy1;

        // Test no branch/agency for house policy
        VRNA__Policy__c policy2 = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = TRUE LIMIT 1];
        policy2.VRNA__Branch__c = null;
        policy2.VRNA__Agency__c = null;
        update policy2;

        // Test producer with no employee account
        User producerNoEmp = [SELECT Id FROM User WHERE LastName = 'Employee' LIMIT 1];
        VRNA__Policy__c policy3 = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = FALSE LIMIT 1];
        policy3.VRNA__Primary_Producer__c = producerNoEmp.Id;
        update policy3;

        Test.startTest();
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options1 = RI_AgencyCodeLookupController.getAgencyCodeOptions(
            policy1.Id
        );
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options2 = RI_AgencyCodeLookupController.getAgencyCodeOptions(
            policy2.Id
        );
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options3 = RI_AgencyCodeLookupController.getAgencyCodeOptions(
            policy3.Id
        );
        Test.stopTest();

        System.assertEquals(0, options1.size(), 'Should return no options without primary producer');
        System.assertEquals(0, options2.size(), 'Should return empty list when no agency found');
        System.assertEquals(0, options3.size(), 'Should return empty list when producer has no employee account');
    }

    @isTest
    static void testGetAgencyCodeOptionsStateFiltering() {
        // Test state filtering scenarios
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = FALSE LIMIT 1];
        policy.VRNA__Policy_Issuing_State_picklist__c = 'CA';
        update policy;

        VRNA__Policy__c housePolicy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = TRUE LIMIT 1];
        housePolicy.VRNA__Policy_Issuing_State_picklist__c = null;
        update housePolicy;

        Test.startTest();
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options1 = RI_AgencyCodeLookupController.getAgencyCodeOptions(
            policy.Id
        );
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options2 = RI_AgencyCodeLookupController.getAgencyCodeOptions(
            housePolicy.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, options1, 'Options with state filter should not be null');
        System.assertNotEquals(null, options2, 'Options without state filter should not be null');
    }

    @isTest
    static void testSaveAgencyCodeOperations() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        String testCode = 'TESTCODE123';
        Account carrier = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company' AND Name = 'Test Carrier'
            LIMIT 1
        ];

        Test.startTest();
        // Test saving only agency code
        RI_AgencyCodeLookupController.saveAgencyCode(policy.Id, testCode);

        // Test saving billing company and agency code
        RI_AgencyCodeLookupController.saveBillingCompanyAndAgencyCode(policy.Id, carrier.Id, 'TEST_CODE');

        // Test saving only billing company
        RI_BillingCompanyService.saveBillingCompanyAndAgencyCode(policy.Id, carrier.Id, null);
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [
            SELECT VRNA__Agency_Code__c, VRNA__Billing_Company__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals(carrier.Id, updatedPolicy.VRNA__Billing_Company__c, 'Billing company should be saved');
    }

    @isTest
    static void testGetPolicyDetailsAllScenarios() {
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = FALSE LIMIT 2];

        VRNA__Policy__c policy1 = policies[0];
        policy1.VRNA__Agency_Code__c = 'EXISTING123';
        policy1.Billed_Via_Broker__c = false;
        update policy1;

        if (policies.size() > 1) {
            VRNA__Policy__c policy2 = policies[1];
            policy2.VRNA__Agency_Code__c = 'TESTCODE456';
            policy2.Billed_Via_Broker__c = true;
            update policy2;

            Test.startTest();
            Map<String, Object> details1 = RI_AgencyCodeLookupController.getPolicyDetails(policy1.Id);
            Map<String, Object> details2 = RI_AgencyCodeLookupController.getPolicyDetails(policy2.Id);
            Test.stopTest();

            System.assertEquals('EXISTING123', details1.get('agencyCode'), 'Should return existing agency code');
            System.assertEquals(false, details1.get('billedViaBroker'), 'Should return billed via broker status');
            System.assertEquals(true, details1.get('isRequired'), 'Should be required when not billed via broker');

            System.assertEquals('TESTCODE456', details2.get('agencyCode'), 'Should return correct agency code');
            System.assertEquals(true, details2.get('billedViaBroker'), 'Should return billed via broker status');
            System.assertEquals(false, details2.get('isRequired'), 'Should not be required when billed via broker');
        } else {
            // Only one policy available - test that single policy
            Test.startTest();
            Map<String, Object> details1 = RI_AgencyCodeLookupController.getPolicyDetails(policy1.Id);
            Test.stopTest();

            System.assertEquals('EXISTING123', details1.get('agencyCode'), 'Should return existing agency code');
            System.assertEquals(false, details1.get('billedViaBroker'), 'Should return billed via broker status');
            System.assertEquals(true, details1.get('isRequired'), 'Should be required when not billed via broker');
        }
    }

    // ==================== SERVICE CLASS TESTS ====================

    @isTest
    static void testBillingCompanyServiceAllOperations() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Account carrier = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company' AND Name = 'Test Carrier'
            LIMIT 1
        ];
        Account carrierNoCodes = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company' AND Name = 'Test Carrier No Codes'
            LIMIT 1
        ];

        Test.startTest();
        // Test getting available carriers
        List<RI_AgencyCodeLookupController.CarrierOption> carriers = RI_BillingCompanyService.getAvailableCarriers(
            policy.Id
        );

        // Test getting agency codes for carrier
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options1 = RI_BillingCompanyService.getAgencyCodesForCarrier(
            policy.Id,
            carrier.Id
        );

        // Test getting agency codes for carrier with no codes
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options2 = RI_BillingCompanyService.getAgencyCodesForCarrier(
            policy.Id,
            carrierNoCodes.Id
        );

        // Test carrier lookup by producer with state
        User producerUser = [SELECT Id FROM User WHERE LastName = 'Producer' LIMIT 1];
        List<RI_AgencyCodeLookupController.CarrierOption> producerCarriers1 = RI_BillingCompanyService.getCarriersForProducer(
            producerUser.Id,
            'GA'
        );

        // Test carrier lookup by producer without state
        List<RI_AgencyCodeLookupController.CarrierOption> producerCarriers2 = RI_BillingCompanyService.getCarriersForProducer(
            producerUser.Id,
            null
        );

        // Test carrier lookup by producer with no employee account
        User producerNoEmp = [SELECT Id FROM User WHERE LastName = 'Employee' LIMIT 1];
        List<RI_AgencyCodeLookupController.CarrierOption> producerCarriers3 = RI_BillingCompanyService.getCarriersForProducer(
            producerNoEmp.Id,
            'GA'
        );
        Test.stopTest();

        System.assertNotEquals(null, carriers, 'Carriers list should not be null');
        System.assertNotEquals(null, options1, 'Agency codes should not be null');
        System.assertNotEquals(null, options2, 'Should return empty list for carrier with no codes');
        System.assertNotEquals(null, producerCarriers1, 'Producer carriers with state should not be null');
        System.assertNotEquals(null, producerCarriers2, 'Producer carriers without state should not be null');
        System.assertEquals(
            0,
            producerCarriers3.size(),
            'Should return empty list for producer without employee account'
        );
    }

    @isTest
    static void testPolicyServiceAllOperations() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        // Test policy details retrieval
        Map<String, Object> details = RI_PolicyService.getPolicyDetails(policy.Id);

        // Test policy record query
        VRNA__Policy__c queriedPolicy = RI_PolicyService.queryPolicyRecord(policy.Id);

        // Test permission validations
        RI_PolicyService.validateReadPermissions();
        RI_PolicyService.validatePolicyAccessPermission();
        RI_PolicyService.validatePolicyUpdatePermission();
        Test.stopTest();

        System.assertNotEquals(null, details, 'Details should not be null');
        System.assertNotEquals(null, queriedPolicy, 'Policy should be queried successfully');
        System.assertEquals(policy.Id, queriedPolicy.Id, 'Should return correct policy');
    }

    @isTest
    static void testAgencyCodeServicesAllScenarios() {
        VRNA__Policy__c nonHousePolicy = [
            SELECT
                Id,
                VRNA__Primary_Producer__c,
                VRNA__Billing_Company__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__House__c
            FROM VRNA__Policy__c
            WHERE VRNA__House__c = FALSE
            LIMIT 1
        ];

        VRNA__Policy__c housePolicy = [
            SELECT
                Id,
                VRNA__Billing_Company__c,
                VRNA__House__c,
                VRNA__Branch__c,
                VRNA__Agency__c,
                VRNA__Policy_Issuing_State_picklist__c
            FROM VRNA__Policy__c
            WHERE VRNA__House__c = TRUE
            LIMIT 1
        ];

        // Create edge case policies
        VRNA__Policy__c noProducerPolicy = nonHousePolicy.clone(false, true);
        noProducerPolicy.VRNA__Primary_Producer__c = null;

        VRNA__Policy__c noCarrierPolicy = nonHousePolicy.clone(false, true);
        noCarrierPolicy.VRNA__Billing_Company__c = null;

        VRNA__Policy__c noBranchPolicy = housePolicy.clone(false, true);
        noBranchPolicy.VRNA__Branch__c = null;
        noBranchPolicy.VRNA__Agency__c = null;

        Test.startTest();
        // Test appointment service scenarios
        List<RI_AgencyCodeLookupController.AgencyCodeOption> appointmentOptions1 = RI_AgencyCodeAppointmentService.getAppointmentCodeOptions(
            nonHousePolicy
        );
        List<RI_AgencyCodeLookupController.AgencyCodeOption> appointmentOptions2 = RI_AgencyCodeAppointmentService.getAppointmentCodeOptions(
            noProducerPolicy
        );
        List<RI_AgencyCodeLookupController.AgencyCodeOption> appointmentOptions3 = RI_AgencyCodeAppointmentService.getAppointmentCodeOptions(
            noCarrierPolicy
        );

        // Test carrier service scenarios
        List<RI_AgencyCodeLookupController.AgencyCodeOption> carrierOptions1 = RI_AgencyCodeCarrierService.getCarrierCodeOptions(
            housePolicy
        );
        List<RI_AgencyCodeLookupController.AgencyCodeOption> carrierOptions2 = RI_AgencyCodeCarrierService.getCarrierCodeOptions(
            noBranchPolicy
        );

        // Test with state variations
        nonHousePolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        List<RI_AgencyCodeLookupController.AgencyCodeOption> appointmentOptions4 = RI_AgencyCodeAppointmentService.getAppointmentCodeOptions(
            nonHousePolicy
        );

        housePolicy.VRNA__Policy_Issuing_State_picklist__c = null;
        List<RI_AgencyCodeLookupController.AgencyCodeOption> carrierOptions3 = RI_AgencyCodeCarrierService.getCarrierCodeOptions(
            housePolicy
        );
        Test.stopTest();

        System.assertNotEquals(null, appointmentOptions1, 'Appointment options should not be null');
        System.assertEquals(0, appointmentOptions2.size(), 'Should return empty list without producer');
        System.assertEquals(0, appointmentOptions3.size(), 'Should return empty list without carrier');

        System.assertNotEquals(null, carrierOptions1, 'Carrier options should not be null');
        System.assertEquals(0, carrierOptions2.size(), 'Should return empty list without branch/agency');

        System.assertNotEquals(null, appointmentOptions4, 'Options with state should not be null');
        System.assertNotEquals(null, carrierOptions3, 'Options without state should not be null');
    }

    // ==================== EXCEPTION HANDLING TESTS ====================

    @isTest
    static void testServiceExceptionHandlingGracefulDegradation() {
        // Test services with invalid data for graceful exception handling
        VRNA__Policy__c invalidPolicy = new VRNA__Policy__c();
        invalidPolicy.VRNA__Primary_Producer__c = UserInfo.getUserId();
        invalidPolicy.VRNA__Billing_Company__c = [SELECT Id FROM Account LIMIT 1].Id;
        invalidPolicy.VRNA__House__c = false;

        VRNA__Policy__c invalidHousePolicy = new VRNA__Policy__c();
        invalidHousePolicy.VRNA__Billing_Company__c = [SELECT Id FROM Account LIMIT 1].Id;
        invalidHousePolicy.VRNA__House__c = true;
        invalidHousePolicy.VRNA__Branch__c = 'NonExistentBranch';

        Test.startTest();
        try {
            List<RI_AgencyCodeLookupController.AgencyCodeOption> options1 = RI_AgencyCodeAppointmentService.getAppointmentCodeOptions(
                invalidPolicy
            );
            System.assertNotEquals(null, options1, 'Should handle invalid policy gracefully');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('Error fetching appointment codes'),
                'Should throw appropriate error'
            );
        }

        try {
            List<RI_AgencyCodeLookupController.AgencyCodeOption> options2 = RI_AgencyCodeCarrierService.getCarrierCodeOptions(
                invalidHousePolicy
            );
            System.assertNotEquals(null, options2, 'Should handle invalid policy gracefully');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Error fetching carrier codes'), 'Should throw appropriate error');
        }
        Test.stopTest();
    }

    // ==================== COMPREHENSIVE INTEGRATION TEST ====================

    @isTest
    static void testCompleteWorkflowAllControllerMethods() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = FALSE LIMIT 1];
        Account carrier = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company' AND Name = 'Test Carrier'
            LIMIT 1
        ];

        Test.startTest();
        // Complete workflow test covering all controller public methods
        List<RI_AgencyCodeLookupController.CarrierOption> carriers = RI_AgencyCodeLookupController.getAvailableCarriers(
            policy.Id
        );

        List<RI_AgencyCodeLookupController.AgencyCodeOption> agencyCodes = RI_AgencyCodeLookupController.getAgencyCodesForCarrier(
            policy.Id,
            carrier.Id
        );

        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = RI_AgencyCodeLookupController.getAgencyCodeOptions(
            policy.Id
        );

        RI_AgencyCodeLookupController.saveBillingCompanyAndAgencyCode(policy.Id, carrier.Id, 'TEST_CODE');

        Map<String, Object> policyDetails = RI_AgencyCodeLookupController.getPolicyDetails(policy.Id);

        RI_AgencyCodeLookupController.saveAgencyCode(policy.Id, 'MANUAL_CODE');
        Test.stopTest();

        System.assertNotEquals(null, carriers, 'Carriers should not be null');
        System.assertNotEquals(null, agencyCodes, 'Agency codes should not be null');
        System.assertNotEquals(null, options, 'Options should not be null');
        System.assertNotEquals(null, policyDetails, 'Policy details should not be null');
    }
}
