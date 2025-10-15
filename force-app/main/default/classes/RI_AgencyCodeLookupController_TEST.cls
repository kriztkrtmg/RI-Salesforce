/**
 * @description Test class for RI_AgencyCodeLookupController
 * @author Renegade
 * @date 2025-10-14
 */
@isTest
private class RI_AgencyCodeLookupController_TEST {
    
    @TestSetup
    static void setupTestData() {
        // Create admin user for test setup
        User adminUser = RI_TestUtility.createAdminUser();
        
        System.runAs(adminUser) {
            // Create Producer User
            Id profileId = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1].Id;
            User producerUser = RI_TestUtility.createUser('Test', 'Producer', profileId, false);
            producerUser.Username = 'producer' + DateTime.now().getTime() + '@test.com';
            producerUser.Email = 'producer@test.com';
            insert producerUser;
            
            // Create Employee Account linked to Producer User
            Account employeeAccount = RI_TestUtility.createEmployeeAccount('Test Employee', producerUser.Id);
            insert employeeAccount;
            
            // Create Carrier Account
            Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');
            insert carrierAccount;
            
            // Create Agency for Appointment
            Agency__c agency1 = RI_TestUtility.createAgency('Test Agency');
            agency1.Id = null;
            insert agency1;
            
            // Create Agency for House Policy
            Agency__c agency2 = RI_TestUtility.createAgency('Platform');
            agency2.Id = null;
            insert agency2;
            
            // Create Carrier Code for Appointment
            Carrier_Code__c carrierCode1 = new Carrier_Code__c(
                Name = 'TEST001',
                Carrier__c = carrierAccount.Id,
                Agency_code__c = agency1.Id,
                State__c = 'GA',
                Code_Type__c = 'Master/Parent Code'
            );
            insert carrierCode1;
            
            // Create Carrier Code for House Policy
            Carrier_Code__c carrierCode2 = new Carrier_Code__c(
                Name = 'PLATFORM001',
                Carrier__c = carrierAccount.Id,
                Agency_code__c = agency2.Id,
                State__c = 'GA',
                Code_Type__c = 'Master/Parent Code'
            );
            insert carrierCode2;
            
            // Create Appointment with Carrier Code
            Appointment__c appointment = new Appointment__c(
                Agent__c = employeeAccount.Id,
                Carrier__c = carrierAccount.Id,
                Carrier_Code__c = carrierCode1.Id,
                State__c = 'GA',
                Carrier_Appointment_Status__c = 'Active'
            );
            insert appointment;
            
            // Create Account for Policy
            Account policyAccount = RI_TestUtility.createAccount('Test Policy Account');
            insert policyAccount;
            
            // Create Policy (Non-House)
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(policyAccount.Id, 'New', false);
            policy.VRNA__Primary_Producer__c = producerUser.Id;
            policy.VRNA__Issuing_Carrier__c = carrierAccount.Id;
            policy.VRNA__House__c = false;
            policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            policy.Billed_Via_Broker__c = false;
            insert policy;
            
            // Create House Policy
            VRNA__Policy__c housePolicy = RI_TestUtility.createPolicy(policyAccount.Id, 'New', false);
            housePolicy.VRNA__Issuing_Carrier__c = carrierAccount.Id;
            housePolicy.VRNA__House__c = true;
            housePolicy.VRNA__Branch__c = 'Platform';
            housePolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
            housePolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            housePolicy.Billed_Via_Broker__c = false;
            insert housePolicy;
        }
    }
    
    @isTest
    static void testGetAgencyCodeOptionsFromAppointment() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = false LIMIT 1];
        
        Test.startTest();
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = 
            RI_AgencyCodeLookupController.getAgencyCodeOptions(policy.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, options, 'Options should not be null');
        System.assert(options.size() > 0, 'Should return at least one option from appointment');
        System.assertEquals('Appointment', options[0].source, 'Should be from appointment');
    }
    
    @isTest
    static void testGetAgencyCodeOptionsFromCarrierCode() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = true LIMIT 1];
        
        Test.startTest();
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = 
            RI_AgencyCodeLookupController.getAgencyCodeOptions(policy.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, options, 'Options should not be null');
        System.assert(options.size() > 0, 'Should return at least one option from carrier code');
        System.assertEquals('Carrier Code', options[0].source, 'Should be from carrier code');
    }
    
    @isTest
    static void testGetAgencyCodeOptionsNoPrimaryProducer() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = false LIMIT 1];
        policy.VRNA__Primary_Producer__c = null;
        update policy;
        
        Test.startTest();
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = 
            RI_AgencyCodeLookupController.getAgencyCodeOptions(policy.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, options, 'Options should not be null');
        System.assertEquals(0, options.size(), 'Should return no options without primary producer');
    }
    
    @isTest
    static void testGetAgencyCodeOptionsNoCarrier() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = false LIMIT 1];
        policy.VRNA__Issuing_Carrier__c = null;
        update policy;
        
        Test.startTest();
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = 
            RI_AgencyCodeLookupController.getAgencyCodeOptions(policy.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, options, 'Options should not be null');
        System.assertEquals(0, options.size(), 'Should return no options without carrier');
    }
    
    @isTest
    static void testSaveAgencyCode() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        String testCode = 'TESTCODE123';
        
        Test.startTest();
        RI_AgencyCodeLookupController.saveAgencyCode(policy.Id, testCode);
        Test.stopTest();
        
        VRNA__Policy__c updatedPolicy = [SELECT VRNA__Agency_Code__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(testCode, updatedPolicy.VRNA__Agency_Code__c, 'Agency code should be saved');
    }
    
    @isTest
    static void testGetPolicyDetails() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = false LIMIT 1];
        policy.VRNA__Agency_Code__c = 'EXISTING123';
        policy.Billed_Via_Broker__c = false;
        update policy;
        
        Test.startTest();
        Map<String, Object> details = RI_AgencyCodeLookupController.getPolicyDetails(policy.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, details, 'Details should not be null');
        System.assertEquals('EXISTING123', details.get('agencyCode'), 'Should return existing agency code');
        System.assertEquals(false, details.get('billedViaBroker'), 'Should return billed via broker status');
        System.assertEquals(true, details.get('isRequired'), 'Should be required when not billed via broker');
        System.assertEquals(true, details.get('hasCarrier'), 'Should have carrier');
        System.assertEquals(true, details.get('hasProducer'), 'Should have producer');
        System.assertEquals(false, details.get('isHouse'), 'Should not be house policy');
    }
    
    @isTest
    static void testGetPolicyDetailsBilledViaBroker() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        policy.Billed_Via_Broker__c = true;
        update policy;
        
        Test.startTest();
        Map<String, Object> details = RI_AgencyCodeLookupController.getPolicyDetails(policy.Id);
        Test.stopTest();
        
        System.assertEquals(false, details.get('isRequired'), 'Should not be required when billed via broker');
    }
    
    @isTest
    static void testGetPolicyDetailsHousePolicy() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__House__c = true LIMIT 1];
        
        Test.startTest();
        Map<String, Object> details = RI_AgencyCodeLookupController.getPolicyDetails(policy.Id);
        Test.stopTest();
        
        System.assertEquals(true, details.get('isHouse'), 'Should be house policy');
    }
    
    @isTest
    static void testGetAgencyCodeOptionsInvalidPolicyId() {
        // Generate a fake ID that doesn't exist
        Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        
        Test.startTest();
        try {
            RI_AgencyCodeLookupController.getAgencyCodeOptions(fakeId);
            System.assert(false, 'Should have thrown exception');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Error fetching agency codes'), 'Should catch the error');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testSaveAgencyCodeInvalidPolicyId() {
        // Generate a fake ID that doesn't exist
        Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        
        Test.startTest();
        try {
            RI_AgencyCodeLookupController.saveAgencyCode(fakeId, 'TEST');
            System.assert(false, 'Should have thrown exception');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Error saving agency code'), 'Should catch the error');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGetPolicyDetailsInvalidPolicyId() {
        // Generate a fake ID that doesn't exist
        Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        
        Test.startTest();
        try {
            RI_AgencyCodeLookupController.getPolicyDetails(fakeId);
            System.assert(false, 'Should have thrown exception');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Error fetching policy details'), 'Should catch the error');
        }
        Test.stopTest();
    }
}
