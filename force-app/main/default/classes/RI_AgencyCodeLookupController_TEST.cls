/**
 * @description Test class for RI_AgencyCodeLookupController
 * @author Renegade
 * @date 2025-10-14
 */
@isTest
public class RI_AgencyCodeLookupController_TEST {
    
    @TestSetup
    static void setupTestData() {
        // Create test user for Primary Producer
        Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'Producer',
            Email = 'testproducer@example.com',
            Username = 'testproducer@example.com.test',
            Alias = 'tprod',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = producerProfile.Id,
            VRNA__Producer__c = true
        );
        insert testUser;
        
        // Create Employee Account linked to the test user
        Account empAccount = new Account(
            Name = 'Test Producer Account',
            Type = 'Employee',
            VRNA__Producers_User_Record__c = testUser.Id,
            VRNA__Active_Employee__c = true,
            VRNA__Record_Type_Name__c = 'Employee'
        );
        insert empAccount;
        
        // Create test carrier
        Account carrier = new Account(
            Name = 'Test Carrier',
            Type = 'Customer',
            VRNA__Record_Type_Name__c = 'Carrier/Broker/Billing Company'
        );
        insert carrier;
        
        // Create Agency record
        Agency__c agency = new Agency__c(
            Name = 'Test Agency',
            Agency_Type__c = 'Retail'
        );
        insert agency;
        
        // Create Appointment record
        Appointment__c appointment = new Appointment__c(
            Agent__c = empAccount.Id,
            Carrier__c = carrier.Id,
            Code__c = 'TEST001'
        );
        insert appointment;
        
        // Create Carrier Code record
        Carrier_Code__c carrierCode = new Carrier_Code__c(
            Name = 'CARRIER001',
            Agency_code__c = agency.Id,
            Carrier__c = carrier.Id,
            Code_Type__c = 'Independent Code'
        );
        insert carrierCode;
        
        // Create test policy
        VRNA__Policy__c policy = new VRNA__Policy__c(
            VRNA__Primary_Producer__c = testUser.Id,
            VRNA__Issuing_Carrier__c = carrier.Id,
            VRNA__House__c = false,
            VRNA__Agency__c = 'Renegade Insurance',
            VRNA__Branch__c = 'Platform',
            Billed_Via_Broker__c = false
        );
        insert policy;
    }
    
    @isTest
    static void testGetAgencyCodeOptionsFromAppointment() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        
        Test.startTest();
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = 
            RI_AgencyCodeLookupController.getAgencyCodeOptions(policy.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, options, 'Options should not be null');
        System.assertEquals(1, options.size(), 'Should return one option from appointment');
        System.assertEquals('TEST001', options[0].code, 'Should return correct agency code');
        System.assertEquals('Appointment', options[0].source, 'Should be from appointment');
    }
    
    @isTest
    static void testGetAgencyCodeOptionsFromCarrierCode() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        policy.VRNA__House__c = true;
        update policy;
        
        Test.startTest();
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = 
            RI_AgencyCodeLookupController.getAgencyCodeOptions(policy.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, options, 'Options should not be null');
        System.assertEquals(1, options.size(), 'Should return one option from carrier code');
        System.assertEquals('CARRIER001', options[0].code, 'Should return correct agency code');
        System.assertEquals('Carrier Code', options[0].source, 'Should be from carrier code');
    }
    
    @isTest
    static void testGetAgencyCodeOptionsNoPrimaryProducer() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        policy.VRNA__Primary_Producer__c = null;
        policy.VRNA__House__c = false;
        update policy;
        
        Test.startTest();
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = 
            RI_AgencyCodeLookupController.getAgencyCodeOptions(policy.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, options, 'Options should not be null');
        System.assertEquals(0, options.size(), 'Should return no options without primary producer');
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
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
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
    static void testGetAgencyCodeOptionsInvalidPolicyId() {
        Test.startTest();
        try {
            RI_AgencyCodeLookupController.getAgencyCodeOptions('001000000000000');
            System.assert(false, 'Should have thrown exception');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Error fetching agency codes'), 'Should catch the error');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testSaveAgencyCodeInvalidPolicyId() {
        Test.startTest();
        try {
            RI_AgencyCodeLookupController.saveAgencyCode('001000000000000', 'TEST');
            System.assert(false, 'Should have thrown exception');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('Error saving agency code'), 'Should catch the error');
        }
        Test.stopTest();
    }
}
