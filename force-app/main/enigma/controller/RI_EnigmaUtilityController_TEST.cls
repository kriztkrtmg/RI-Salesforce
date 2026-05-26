/**
 * @description       : Test class for RI_EnigmaUtilityController.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 08-20-2025
 **/
@isTest
private class RI_EnigmaUtilityController_TEST {

    // Create User Profile
	private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
    
    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createUser('Test', 'User', profileId);
		testUser.Username = 'test.user003@yopmail.com';
		testUser.Email = 'test.user003@yopmail.com';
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
            
            insert credentials;
        }
    }
    
    @isTest
    static void testGetRaterEnabledCarriers() {
        insertEnigmaSetting();

        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user003@yopmail.com' LIMIT 1].Id; 
        // Test
        Test.startTest();
        List<RI_EnigmaRaterEnabledCarrier> result = RI_EnigmaUtilityController.getRaterEnabledCarriers(agentId);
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
    static void testGetLabels() {
        // Test
        Test.startTest();
        List<RI_EnigmaDynamicLabel> result = RI_EnigmaUtilityController.getLabels('NONEXISTENT_CARRIER');
        Test.stopTest();
        
        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        // Since there's no metadata for 'NONEXISTENT_CARRIER' carrier, the list should be empty
        System.assertEquals(0, result.size(), 'Should return empty list for non-existent carrier');
        // If you want to test for a real carrier, add assertions for label/tooltip fields here
    }
    
    @isTest
    static void testGetLabelsWithEmptyCarrierCode() {
        // Test
        Test.startTest();
        try {
            RI_EnigmaUtilityController.getLabels('');
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Exception should be thrown for empty carrier code');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGetRaterEnabledCarriersWithNoCredentials() {

        insertEnigmaSetting();

        // Create a new user without credentials
        User newTestUser = RI_TestUtility.createUser('Test_No_Credentials', 'User', profileId);
        newTestUser.Username = 'test.userTest_No_Credentials009@yopmail.com';
        newTestUser.Email = 'test.userTest_No_Credentials009@yopmail.com';
        newTestUser.Id = null;
        insert newTestUser;
        
        // Test
        Test.startTest();
        List<RI_EnigmaRaterEnabledCarrier> result = RI_EnigmaUtilityController.getRaterEnabledCarriers(newTestUser.Id);
        Test.stopTest();
        
        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.size()>0, 'Should have at least one carrier');
        System.assertEquals(false, result[0].atLeastOneCredentialRecordSaved, 'Should not have credentials saved');
        System.assertEquals('Test Carrier', result[0].carrierName, 'Carrier name should match');
    }
    
    @isTest
    static void testCredentialExistsForStateAndLob() {
        insertEnigmaSetting();
        
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user003@yopmail.com' LIMIT 1].Id; 
        
        // Create test payload
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = agentId;
        payload.carrierCode = 'STILLWATER';
        payload.states = new List<String>{'GA'};
        payload.policyTypes = new List<String>{'Homeowners'};
        
        // Test
        Test.startTest();
        Boolean result = RI_EnigmaUtilityController.credentialExistsForStateAndLob(payload);
        Test.stopTest();
        
        // Assert
        System.assertEquals(true, result, 'Should return true for existing credential');
    }
    
    @isTest
    static void testCredentialExistsForStateAndLobWithNonExistent() {
        insertEnigmaSetting();
        
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user003@yopmail.com' LIMIT 1].Id;
        
        // Create test payload for non-existent combination
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = agentId;
        payload.carrierCode = 'STILLWATER';
        payload.states = new List<String>{'TX'};
        payload.policyTypes = new List<String>{'Auto'};
        
        // Test
        Test.startTest();
        Boolean result = RI_EnigmaUtilityController.credentialExistsForStateAndLob(payload);
        Test.stopTest();
        
        // Assert
        System.assertEquals(false, result, 'Should return false for non-existent credential');
    }

    static void insertEnigmaSetting(){
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Setup test data
            Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c();
            settings.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
            settings.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
            insert settings;
        }
    }

    @isTest
    static void testHasDefaultCredentialReturnsFalseWithoutDefault() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user003@yopmail.com' LIMIT 1].Id;
        Test.startTest();
        Boolean result = RI_EnigmaUtilityController.hasDefaultCredential(agentId, 'STILLWATER');
        Test.stopTest();
        System.assertEquals(false, result,
            'seeded STILLWATER credential is_default=false → hasDefaultCredential should be false');
    }

    @isTest
    static void testHasDefaultCredentialReturnsTrueWhenFlagged() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user003@yopmail.com' LIMIT 1].Id;
        Agent_Carrier_Credential__c cred = [
            SELECT Id FROM Agent_Carrier_Credential__c WHERE Agent__c = :agentId AND Carrier_Code__c = 'STILLWATER' LIMIT 1
        ];
        cred.Is_Default__c = true;
        update cred;
        Test.startTest();
        Boolean result = RI_EnigmaUtilityController.hasDefaultCredential(agentId, 'STILLWATER');
        Test.stopTest();
        System.assertEquals(true, result);
    }

    @isTest
    static void testHasDefaultCredentialWithUnknownAgent() {
        insertEnigmaSetting();
        Test.startTest();
        Boolean result = RI_EnigmaUtilityController.hasDefaultCredential(
            UserInfo.getUserId(), 'NONEXISTENT_CARRIER'
        );
        Test.stopTest();
        System.assertEquals(false, result);
    }

    @isTest
    static void testCredentialExistsForStateAndLobWithNullPayloadThrows() {
        Test.startTest();
        try {
            RI_EnigmaUtilityController.credentialExistsForStateAndLob(null);
            System.assert(false, 'expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null);
        }
        Test.stopTest();
    }

}
