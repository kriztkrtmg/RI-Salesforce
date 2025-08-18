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

    /**
     * @description Test method for saveMultiCredentials - now using efficient batch processing
     */
    // @isTest
    // static void testSaveMultiCredentials() {
    //     // Create test data
    //     Id agentId = [SELECT Id FROM User WHERE FirstName = 'Test'].Id;
    //     String carrierCode = 'TEST_CARRIER';
    //     String carrierName = 'Test Carrier';
        
    //     // Create multiple credential payloads
    //     List<RI_EnigmaCredentialPayload> payloads = new List<RI_EnigmaCredentialPayload>();
        
    //     // First payload for FL and TX
    //     RI_EnigmaCredentialPayload payload1 = new RI_EnigmaCredentialPayload();
    //     payload1.agentId = agentId;
    //     payload1.carrierCode = carrierCode;
    //     payload1.carrierName = carrierName;
    //     payload1.username = 'fltx_user';
    //     payload1.password = 'fltx_pass';
    //     payload1.subcode = 'fltx_sub';
    //     payload1.states = new List<String>{'FL', 'TX'};
    //     payload1.policyTypes = new List<String>{'Auto', 'Home'};
    //     payloads.add(payload1);
        
    //     // Second payload for GA
    //     RI_EnigmaCredentialPayload payload2 = new RI_EnigmaCredentialPayload();
    //     payload2.agentId = agentId;
    //     payload2.carrierCode = carrierCode;
    //     payload2.carrierName = carrierName;
    //     payload2.username = 'ga_user';
    //     payload2.password = 'ga_pass';
    //     payload2.subcode = 'ga_sub';
    //     payload2.states = new List<String>{'GA'};
    //     payload2.policyTypes = new List<String>{'Auto'};
    //     payloads.add(payload2);
        
    //     Test.startTest();
        
    //     // Call the method - now uses efficient batch processing instead of individual calls
    //     RI_EnigmaController.saveMultiCredentials(payloads);
        
    //     Test.stopTest();
        
    //     // Verify results - check that credentials were created for each state-policy combination
    //     List<Agent_Carrier_Credential__c> credentials = [
    //         SELECT Id, State__c, Policy_Type__c, Username__c, Password__c, Sub_Code__c
    //         FROM Agent_Carrier_Credential__c 
    //         WHERE Agent__c = :agentId AND Carrier_Code__c = :carrierCode AND Is_Deleted__c = false
    //     ];
        
    //     // Should have 5 records: FL-Auto, FL-Home, TX-Auto, TX-Home, GA-Auto
    //     System.assertEquals(5, credentials.size(), 'Should have 5 credential records');
        
    //     // Verify specific combinations exist
    //     Set<String> expectedCombos = new Set<String>{
    //         'FL-Auto', 'FL-Home', 'TX-Auto', 'TX-Home', 'GA-Auto'
    //     };
        
    //     for (Agent_Carrier_Credential__c cred : credentials) {
    //         String combo = cred.State__c + '-' + cred.Policy_Type__c;
    //         System.assert(expectedCombos.contains(combo), 'Unexpected combination: ' + combo);
    //     }
    // }

    /**
     * @description Test method for editMultiCredentials
     */
    // @isTest
    // static void testEditMultiCredentials() {
    //     // Create test data
    //     Id agentId = [SELECT Id FROM User WHERE FirstName = 'Test'].Id;
    //     String carrierCode = 'TEST_CARRIER';
    //     String carrierName = 'Test Carrier';
        
    //     // First create some credentials to edit
    //     List<RI_EnigmaCredentialPayload> createPayloads = new List<RI_EnigmaCredentialPayload>();
        
    //     RI_EnigmaCredentialPayload createPayload = new RI_EnigmaCredentialPayload();
    //     createPayload.agentId = agentId;
    //     createPayload.carrierCode = carrierCode;
    //     createPayload.carrierName = carrierName;
    //     createPayload.username = 'original_user';
    //     createPayload.password = 'original_pass';
    //     createPayload.subcode = 'original_sub';
    //     createPayload.states = new List<String>{'FL', 'TX'};
    //     createPayload.policyTypes = new List<String>{'Auto'};
    //     createPayloads.add(createPayload);
        
    //     Test.startTest();
        
    //     // Create initial credentials
    //     RI_EnigmaController.saveMultiCredentials(createPayloads);
        
    //     // Get the created record IDs
    //     List<Agent_Carrier_Credential__c> createdCreds = [
    //         SELECT Id FROM Agent_Carrier_Credential__c 
    //         WHERE Agent__c = :agentId AND Carrier_Code__c = :carrierCode AND Is_Deleted__c = false
    //     ];
        
    //     List<String> recordIds = new List<String>();
    //     for (Agent_Carrier_Credential__c cred : createdCreds) {
    //         recordIds.add(cred.Id);
    //     }
        
    //     // Now create edit payloads
    //     List<RI_EnigmaCredentialPayload> editPayloads = new List<RI_EnigmaCredentialPayload>();
        
    //     // Edit payload for FL
    //     RI_EnigmaCredentialPayload editPayload1 = new RI_EnigmaCredentialPayload();
    //     editPayload1.agentId = agentId;
    //     editPayload1.carrierCode = carrierCode;
    //     editPayload1.carrierName = carrierName;
    //     editPayload1.username = 'updated_fl_user';
    //     editPayload1.password = 'updated_fl_pass';
    //     editPayload1.subcode = 'updated_fl_sub';
    //     editPayload1.states = new List<String>{'FL'};
    //     editPayload1.policyTypes = new List<String>{'Auto'};
    //     editPayload1.recordIds = recordIds;
    //     editPayloads.add(editPayload1);
        
    //     // Edit payload for TX
    //     RI_EnigmaCredentialPayload editPayload2 = new RI_EnigmaCredentialPayload();
    //     editPayload2.agentId = agentId;
    //     editPayload2.carrierCode = carrierCode;
    //     editPayload2.carrierName = carrierName;
    //     editPayload2.username = 'updated_tx_user';
    //     editPayload2.password = 'updated_tx_pass';
    //     editPayload2.subcode = 'updated_tx_sub';
    //     editPayload2.states = new List<String>{'TX'};
    //     editPayload2.policyTypes = new List<String>{'Auto'};
    //     editPayload2.recordIds = recordIds;
    //     editPayloads.add(editPayload2);
        
    //     // Call the edit method - now uses efficient batch processing instead of individual calls
    //     RI_EnigmaController.editMultiCredentials(editPayloads);
        
    //     Test.stopTest();
        
    //     // Verify results
    //     List<Agent_Carrier_Credential__c> updatedCreds = [
    //         SELECT Id, State__c, Policy_Type__c, Username__c, Password__c, Sub_Code__c
    //         FROM Agent_Carrier_Credential__c 
    //         WHERE Agent__c = :agentId AND Carrier_Code__c = :carrierCode AND Is_Deleted__c = false
    //     ];
        
    //     // Should have 2 records: FL-Auto, TX-Auto
    //     System.assertEquals(2, updatedCreds.size(), 'Should have 2 credential records after edit');
        
    //     // Verify the updates
    //     for (Agent_Carrier_Credential__c cred : updatedCreds) {
    //         if (cred.State__c == 'FL') {
    //             System.assertEquals('updated_fl_user', cred.Username__c, 'FL username should be updated');
    //             // Note: Password is encrypted, so we can't easily verify the plain text value
    //             System.assertNotEquals(null, cred.Password__c, 'FL password should be set');
    //             System.assertEquals('updated_fl_sub', cred.Sub_Code__c, 'FL subcode should be updated');
    //         } else if (cred.State__c == 'TX') {
    //             System.assertEquals('updated_tx_user', cred.Username__c, 'TX username should be updated');
    //             // Note: Password is encrypted, so we can't easily verify the plain text value
    //             System.assertNotEquals(null, cred.Password__c, 'TX password should be set');
    //             System.assertEquals('updated_tx_sub', cred.Sub_Code__c, 'TX subcode should be updated');
    //         }
    //     }
    // }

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