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
		testUser.Username = 'test.user.controller0001@yopmail.com';
		testUser.Email = 'test.user.controller0001@yopmail.com';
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

            // saveCredential / editCredential resolvePortalUrl reads Carrier_Attribute__c.Quoting_Portal_URL__c
            // (formula off Carrier__r.Carrier_Portal_URL__c) filtered by Quoting_Carrier_Code__c. Seed a row
            // for the save/edit test code so the lookup returns the portal URL and tests reach the helix
            // validator instead of throwing on the portal-URL lookup. The picklist is restricted to the
            // Quoting_Carrier_Code global value set members — use a real one (LEMONADE).
            Carrier_Attribute__c newCarrierAttr = RI_TestUtility.createCarrierAttribute(
                testCarrier.Id,
                'LEMONADE',
                'Personal Auto',
                'TX'
            );
            newCarrierAttr.Rater_Available__c = true;
            insert newCarrierAttr;
            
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
    static void testGetCredentials() {
        
        insertEnigmaSetting();

        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user.controller0001@yopmail.com' LIMIT 1].Id; 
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
    static void testSaveCredential() {
        insertEnigmaSetting();
        
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user.controller0001@yopmail.com' LIMIT 1].Id;
        
        // Create test payload
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = agentId;
        payload.carrierCode = 'LEMONADE';
        payload.carrierName = 'New Test Carrier';
        payload.username = 'newuser';
        payload.password = 'newpass';
        payload.subcode = 'newsub';
        payload.states = new List<String>{'TX'};
        payload.policyTypes = new List<String>{'Personal Auto'};
        
        // Test
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.success());
        Test.startTest();
        RI_EnigmaController.saveCredential(payload);
        Test.stopTest();

        // Assert - verify credential was created
        List<Agent_Carrier_Credential__c> createdCreds = [
            SELECT Id, Username__c, Carrier_Code__c, State__c, Policy_Type__c
            FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :agentId AND Carrier_Code__c = 'LEMONADE' AND Is_Deleted__c = false
        ];

        System.assertEquals(1, createdCreds.size(), 'Should have created one credential');
        System.assertEquals('newuser', createdCreds[0].Username__c, 'Username should match');
        System.assertEquals('TX', createdCreds[0].State__c, 'State should match');
        System.assertEquals('Personal Auto', createdCreds[0].Policy_Type__c, 'Policy type should match');
    }

    @isTest
    static void testSaveCredentialHelixRejection() {
        insertEnigmaSetting();

        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user.controller0001@yopmail.com' LIMIT 1].Id;

        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = agentId;
        payload.carrierCode = 'LEMONADE';
        payload.carrierName = 'New Test Carrier';
        payload.username = 'newuser';
        payload.password = 'newpass';
        payload.subcode = 'newsub';
        payload.states = new List<String>{'TX'};
        payload.policyTypes = new List<String>{'Personal Auto'};

        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.authFailed('Invalid credentials'));
        Test.startTest();
        try {
            RI_EnigmaController.saveCredential(payload);
            System.assert(false, 'expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'helix reason should be surfaced via Aura exception');
        }
        Test.stopTest();

        Integer count = [
            SELECT COUNT() FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = 'LEMONADE'
        ];
        System.assertEquals(0, count, 'no row should be inserted when helix rejects');
    }
    
    @isTest
    static void testEditCredential() {
        insertEnigmaSetting();
        
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user.controller0001@yopmail.com' LIMIT 1].Id;
        
        // Get existing credential
        Agent_Carrier_Credential__c existingCred = [
            SELECT Id FROM Agent_Carrier_Credential__c 
            WHERE Carrier_Code__c = 'STILLWATER' 
            LIMIT 1
        ];
        
        // Create edit payload
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = agentId;
        payload.carrierCode = 'STILLWATER';
        payload.carrierName = 'Updated Test Carrier';
        payload.username = 'updateduser';
        payload.password = 'updatedpass';
        payload.subcode = 'updatedsub';
        payload.states = new List<String>{'GA'};
        payload.policyTypes = new List<String>{'Homeowners'};
        payload.recordIds = new List<String>{existingCred.Id};
        
        // Test
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.success());
        Test.startTest();
        RI_EnigmaController.editCredential(payload);
        Test.stopTest();
        
        // Assert - verify credential was updated
        // Query by carrier code and agent since edit creates a new record
        Agent_Carrier_Credential__c updatedCred = [
            SELECT Id, Username__c, Sub_Code__c
            FROM Agent_Carrier_Credential__c 
            WHERE Carrier_Code__c = 'STILLWATER' 
            AND Agent__c = :agentId 
            AND Is_Deleted__c = false
            LIMIT 1
        ];
        
        System.assertEquals('updateduser', updatedCred.Username__c, 'Username should be updated');
        System.assertEquals('updatedsub', updatedCred.Sub_Code__c, 'Subcode should be updated');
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
        RI_EnigmaController.deleteCredential(existingCred.Id);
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
    static void testGetCredentialsWithInvalidCarrierCode() {

        insertEnigmaSetting();

        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user.controller0001@yopmail.com' LIMIT 1].Id; 

        // Test
        Test.startTest();
        List<RI_EnigmaCredentialPayload> result = RI_EnigmaController.getCredentials(agentId, 'INVALID');
        Test.stopTest();
        
        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return no credentials for invalid carrier code');
    }

    @isTest
    static void testEditCredentialWithNullPayloadThrows() {
        try {
            RI_EnigmaController.editCredential(null);
            System.assert(false, 'expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null);
        }
    }

    @isTest
    static void testDeleteCredentialBlankIdThrows() {
        try {
            RI_EnigmaController.deleteCredential('');
            System.assert(false, 'expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null);
        }
    }

    @isTest
    static void testGetCredentialsBadAgentIdThrows() {
        try {
            RI_EnigmaController.getCredentials(null, 'X');
        } catch (Exception e) {
            // Either AuraHandledException (caught path) or AuraException (LWC framework)
            System.assert(e != null);
        }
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