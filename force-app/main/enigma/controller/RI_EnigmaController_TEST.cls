/**
 * @description       : Test class for RI_EnigmaController.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 25-07-2025
 **/
@isTest
private class RI_EnigmaController_TEST {

    // Create User Profile
	private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
    
    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createUser('Test', 'User', profileId);
		testUser.Username = 'test.user' + System.now().millisecond() + '@yopmail.com';
		testUser.Email = 'test.user' + System.now().millisecond() + '@yopmail.com';
		testUser.Id = null;
        insert testUser;

        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Create test account (carrier) using utility method
            Account testCarrier = RI_TestUtility.createCarrierAccount('Test Carrier');
            testCarrier.VRNA__Company_Logo_URL__c = 'https://example.com/logo.png';
            testCarrier.Carrier_Portal_URL__c = 'https://example.com/portal';
            insert testCarrier;
            
            // Create carrier attribute using utility method
            Carrier_Attribute__c carrierAttr = RI_TestUtility.createCarrierAttribute(
                testCarrier.Id,
                'STILLWATER',
                'Homeowners',
                'GA'
            );
            carrierAttr.Rater_Available__c = true;
            insert carrierAttr;
            
            // Create a second carrier attribute for the same carrier to test aggregation
            Carrier_Attribute__c carrierAttr2 = RI_TestUtility.createCarrierAttribute(
                testCarrier.Id,
                'STILLWATER',
                'Personal Auto',
                'FL'
            );
            carrierAttr2.Rater_Available__c = true;
            insert carrierAttr2;
            
            // Create agent carrier credential
            List<Agent_Carrier_Credential__c> credentials = new List<Agent_Carrier_Credential__c>();
            
            Agent_Carrier_Credential__c credential1 = RI_TestUtility.createAgentCarrierCredential(
                testUser.Id,
                'STILLWATER',
                'Test Carrier',
                'GA',
                'Homeowners',
                'Test Subcode'
            );
            credential1.Id = null;
            credentials.add(credential1);
            
            Agent_Carrier_Credential__c credentialToDelete = RI_TestUtility.createAgentCarrierCredential(
                testUser.Id,
                'TODELETE',
                'TO_DELETE',
                'GA',
                'Homeowners',
                'Test Subcode'
            );
            credentialToDelete.Id = null;
            credentials.add(credentialToDelete);
            insert credentials;
        }
    }
    
    @isTest
    static void testGetRaterEnabledCarriers() {
        insertEnigmaSetting();

        Id agentId = [SELECT Id FROM User WHERE FirstName = 'Test'].Id; 
        // Test
        Test.startTest();
        List<RI_EnigmaRaterEnabledCarrier> result = RI_EnigmaController.getRaterEnabledCarriers(agentId);
        Test.stopTest();
        
        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should return one carrier');
        System.assertEquals('STILLWATER', result[0].carrierCode, 'Carrier code should match');
        System.assertEquals('Test Carrier', result[0].carrierName, 'Carrier name should match');
        System.assertEquals('https://example.com/logo.png', result[0].carrierLogoUrl, 'Carrier logo URL should match');
        System.assertEquals('https://example.com/portal', result[0].carrierLoginUrl, 'Carrier login URL should match');
        System.assertEquals(true, result[0].atLeastOneCredentialRecordSaved, 'Should have credentials saved');
        System.assertEquals(2, result[0].policyTypes.size(), 'Should have 2 policy types');
        System.assertEquals(2, result[0].states.size(), 'Should have 2 states');
        System.assertNotEquals(null, result[0].id, 'Carrier id should not be null');
        // Verify state to policy types mapping
        System.assertNotEquals(null, result[0].stateToPolicyTypes, 'State to policy types mapping should not be null');
        System.assertEquals(2, result[0].stateToPolicyTypes.size(), 'Should have 2 states in mapping');
        System.assert(result[0].stateToPolicyTypes.containsKey('GA'), 'Should contain GA state');
        System.assert(result[0].stateToPolicyTypes.containsKey('FL'), 'Should contain FL state');
    }
    
    @isTest
    static void testGetCredentials() {
        
        insertEnigmaSetting();

        Id agentId = [SELECT Id FROM User WHERE FirstName = 'Test'].Id; 
        // Test
        Test.startTest();
        List<RI_EnigmaCredentialPayload> result = RI_EnigmaController.getCredentials(agentId, 'STILLWATER');
        Test.stopTest();
        
        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should return one credential');
        System.assertEquals('testuser', result[0].username, 'Username should match');
        System.assertEquals('testpass', result[0].password, 'Password should match test data');
        System.assertEquals('STILLWATER', result[0].carrierCode, 'Carrier code should match');
        System.assertEquals(1, result[0].states.size(), 'Should have one state');
        System.assertEquals(1, result[0].policyTypes.size(), 'Should have one policy type');
        System.assertEquals('GA', result[0].states[0], 'State should be GA');
        System.assertEquals('Homeowners', result[0].policyTypes[0], 'Policy type should be Homeowners');
    }
    
    @isTest
    static void testGetLabels() {
        // Test
        Test.startTest();
        List<RI_EnigmaDynamicLabel> result = RI_EnigmaController.getLabels('STILLWATER');
        Test.stopTest();
        
        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        // Since there's no metadata for 'TEST' carrier, the list should be empty
        System.assertEquals(0, result.size(), 'Should return empty list for non-existent carrier');
        // If you want to test for a real carrier, add assertions for label/tooltip fields here
    }
    
    @isTest
    static void testGetLabelsWithEmptyCarrierCode() {
        // Test
        Test.startTest();
        try {
            RI_EnigmaController.getLabels('');
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Exception should be thrown for empty carrier code');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testSaveCredential() {
        
        insertEnigmaSetting();

        Id agentId = [SELECT Id FROM User WHERE FirstName = 'Test'].Id; 
        // Prepare test data
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.username = 'newuser';
        payload.password = 'newpass';
        payload.subcode = 'newsubcode';
        payload.agentId = agentId;
        payload.carrierCode = 'NEW';
        payload.carrierName = 'NEW Carrier';
        payload.states.add('GA');
        payload.policyTypes.add('Homeowners');
        
        // Test
        Test.startTest();
        RI_EnigmaController.saveCredential(payload);
        Test.stopTest();
        
        // Assert
        List<Agent_Carrier_Credential__c> savedCreds = [
            SELECT Id, Username__c, Carrier_Code__c, State__c, Policy_Type__c, Name_Of_Carrier__c
            FROM Agent_Carrier_Credential__c 
            WHERE Carrier_Code__c = 'NEW'
        ];
        System.assertEquals(1, savedCreds.size(), 'Should have saved one credential');
        System.assertEquals('newuser', savedCreds[0].Username__c, 'Username should match');
        System.assertEquals('GA', savedCreds[0].State__c, 'State should match');
        System.assertEquals('Homeowners', savedCreds[0].Policy_Type__c, 'Policy type should match');
        System.assertEquals('NEW Carrier', savedCreds[0].Name_Of_Carrier__c, 'Carrier name should match');
    }
    
    @isTest
    static void testEditCredential() {

        insertEnigmaSetting();

        // Get existing credential
        Agent_Carrier_Credential__c existingCred = [
            SELECT Id FROM Agent_Carrier_Credential__c 
            WHERE Carrier_Code__c = 'STILLWATER' 
            LIMIT 1
        ];
        Id agentId = [SELECT Id FROM User WHERE FirstName = 'Test'].Id; 

        // Prepare test data
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.recordIds.add(existingCred.Id);
        payload.username = 'updateduser';
        payload.password = 'updatedpass';
        payload.subcode = 'updatedsubcode';
        payload.agentId = agentId;
        payload.carrierCode = 'STILLWATER';
        payload.carrierName = 'Test Carrier';
        payload.states.add('FL');
        payload.policyTypes.add('Personal Auto');
        
        
        // Test
        Test.startTest();
        RI_EnigmaController.editCredential(payload);
        Test.stopTest();
        
        // Assert
        Agent_Carrier_Credential__c oldCred = [
            SELECT Id, Is_Deleted__c
            FROM Agent_Carrier_Credential__c 
            WHERE Id = :existingCred.Id
        ];
        System.assertEquals(true, oldCred.Is_Deleted__c, 'Original credential should be soft deleted');

        // Assert the new credential exists with the updated values
        Agent_Carrier_Credential__c newCred = [
            SELECT Username__c, State__c, Policy_Type__c, Name_Of_Carrier__c, Password__c, Is_Deleted__c FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :agentId AND Carrier_Code__c = 'STILLWATER' AND State__c = 'FL' AND Policy_Type__c = 'Personal Auto' AND Is_Deleted__c = false
            LIMIT 1
        ];
        System.assertEquals('updateduser', newCred.Username__c, 'Username should be updated');
        System.assertEquals('FL', newCred.State__c, 'State should be updated');
        System.assertEquals('Personal Auto', newCred.Policy_Type__c, 'Policy type should be updated');
        System.assertEquals('Test Carrier', newCred.Name_Of_Carrier__c, 'Carrier name should be updated');
        System.assertEquals(RI_QuotingCredsHelper.encryptAndEncodePassword('updatedpass'), newCred.Password__c, 'Password should be updated');
    }
    
    @isTest
    static void testDeleteCredential() {

        insertEnigmaSetting();

        // Get existing credential
        Agent_Carrier_Credential__c existingCred = [
            SELECT Id FROM Agent_Carrier_Credential__c 
            WHERE Carrier_Code__c = 'TODELETE' 
            LIMIT 1
        ];
        
        // Test
        Test.startTest();
        RI_EnigmaController.deleteCredentials(new List<String>{existingCred.Id});
        Test.stopTest();
        
        // Assert
        List<Agent_Carrier_Credential__c> remainingCreds = [
            SELECT Id, Is_Deleted__c FROM Agent_Carrier_Credential__c 
            WHERE Id = :existingCred.Id
        ];
        System.assertEquals(1, remainingCreds.size(), 'Credential record should still exist (soft delete)');
        System.assertEquals(true, remainingCreds[0].Is_Deleted__c, 'Credential should be soft deleted (Is_Deleted__c=true)');
    }
    
    @isTest
    static void testGetRaterEnabledCarriersWithNoCredentials() {

        insertEnigmaSetting();

        // Create a new user without credentials
        User newTestUser = RI_TestUtility.createUser('Test_No_Credentials', 'User', profileId);
        newTestUser.Username = 'test.userTest_No_Credentials' + System.now().millisecond() + '@yopmail.com';
        newTestUser.Email = 'Test_No_Credentials' + System.now().millisecond() + '@yopmail.com';
        newTestUser.Id = null;
        insert newTestUser;
        
        // Test
        Test.startTest();
        List<RI_EnigmaRaterEnabledCarrier> result = RI_EnigmaController.getRaterEnabledCarriers(newTestUser.Id);
        Test.stopTest();
        
        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.size()>0, 'Should have at least one carrier');
        System.assertEquals(false, result[0].atLeastOneCredentialRecordSaved, 'Should not have credentials saved');
        System.assertEquals('Test Carrier', result[0].carrierName, 'Carrier name should match');
    }
    
    @isTest
    static void testGetCredentialsWithInvalidCarrierCode() {

        insertEnigmaSetting();

        Id agentId = [SELECT Id FROM User WHERE FirstName = 'Test'].Id; 

        // Test
        Test.startTest();
        List<RI_EnigmaCredentialPayload> result = RI_EnigmaController.getCredentials(agentId, 'INVALID');
        Test.stopTest();
        
        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return no credentials for invalid carrier code');
    }

    static void insertEnigmaSetting(){
        User adminUser = [SELECT Id FROM User WHERE LastName = 'Admin' AND  Alias = 'admin'];
        System.runAs(adminUser) {
            // Setup test data
            Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c();
            settings.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
            settings.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
            insert settings;
        }
    }
} 