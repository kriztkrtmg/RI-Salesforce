// @isTest
// private class RI_AgentCarrierCredentialRepo_TEST {
//     // Get a profile for user creation
//     private static final Id PROFILE_ID = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;

//     @TestSetup
//     static void setupTestData() {
//         // Create test user (setup object)
//         User adminUser = RI_TestUtility.createAdminUser();

//         User testUser = RI_TestUtility.createUser('Test', 'User', PROFILE_ID);
//         testUser.Username = 'test.user' + System.now().millisecond() + '@yopmail.com';
//         testUser.Email = 'test.user' + System.now().millisecond() + '@yopmail.com';
//         testUser.Id = null;
//         insert testUser;

//         // Non-setup DML must be inside runAs
//         System.runAs(adminUser) {
//             Agent_Carrier_Credential__c testCredential = RI_TestUtility.createAgentCarrierCredential(
//                 testUser.Id,
//                 'TESTCARRIER',
//                 'Test Carrier',
//                 'GA',
//                 'Homeowners',
//                 'TestSubcode'
//             );
//             insert testCredential;
//         }
//     }

//     @isTest
//     static void testCreateCredential() {
//         insertEnigmaSetting();

//         User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User'];
//         RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
//         payload.username = 'newuser';
//         payload.password = 'newpass';
//         payload.subcode = 'newsubcode';
//         payload.agentId = testUser.Id;
//         payload.carrierCode = 'NEWCARRIER';
//         payload.states = new List<String>{'GA'};
//         payload.policyTypes = new List<String>{'Homeowners'};
//         Test.startTest();
//         Agent_Carrier_Credential__c newCred = new Agent_Carrier_Credential__c();
//         Test.stopTest();
//         System.assertNotEquals(null, newCred.Id, 'Credential should be inserted');
//         System.assertEquals('newuser', newCred.Username__c, 'Username should match');
//         System.assertEquals('NEWCARRIER', newCred.Carrier_Code__c, 'Carrier code should match');
//     }

//     @isTest
//     static void testGetCredentialsByAgentId() {
//         User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User'];
//         List<Agent_Carrier_Credential__c> creds = RI_AgentCarrierCredentialRepo.getCredentialsByAgentId(testUser.Id);
//         System.assertNotEquals(null, creds, 'Should return credentials');
//         System.assertEquals(1, creds.size(), 'Should return one credential');
//         System.assertEquals('TESTCARRIER', creds[0].Carrier_Code__c, 'Carrier code should match');
//     }

//     @isTest
//     static void testGetCredentialsByAgentAndCarrier() {
//         User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User'];
//         List<Agent_Carrier_Credential__c> creds = RI_AgentCarrierCredentialRepo.getCredentialsByAgentAndCarrier(testUser.Id, 'TESTCARRIER');
//         System.assertNotEquals(null, creds, 'Should return credentials');
//         System.assertEquals(1, creds.size(), 'Should return one credential');
//         System.assertEquals('TESTCARRIER', creds[0].Carrier_Code__c, 'Carrier code should match');
//     }

//     @isTest
//     static void testUpdateCredential() {
//         insertEnigmaSetting();
//         User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User'];
//         // Create a credential to update
//         RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
//         payload.username = 'updateuser';
//         payload.password = 'updatepass';
//         payload.subcode = 'updatesubcode';
//         payload.agentId = testUser.Id;
//         payload.carrierCode = 'UPDATECARRIER';
//         payload.states = new List<String>{'GA'};
//         payload.policyTypes = new List<String>{'Homeowners'};
//         Agent_Carrier_Credential__c cred = new Agent_Carrier_Credential__c();


//         // Now update
//         payload.recordIds.add(cred.Id);
//         payload.username = 'updateduser';
//         payload.password = 'updatedpass';
//         payload.subcode = 'updatedsubcode';
//         payload.states = new List<String>{'FL'};
//         payload.policyTypes = new List<String>{'Personal Auto', 'Homeowners'};

//         Test.startTest();
//         Agent_Carrier_Credential__c updatedCred = new Agent_Carrier_Credential__c();
//         Test.stopTest();

//         System.assertEquals('updateduser', updatedCred.Username__c, 'Username should be updated');
//         System.assertEquals('updatedsubcode', updatedCred.Sub_Code__c, 'Subcode should be updated');
//         System.assertEquals('FL', updatedCred.State__c, 'State should be updated');
//         System.assertEquals('Personal Auto;Homeowners', updatedCred.Policy_Type__c, 'Policy types should be updated');
//     }

//     @isTest
//     static void testDeleteCredential() {
//         insertEnigmaSetting();
        
//         User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User'];
//         // Create a credential to delete
//         RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
//         payload.username = 'deleteuser';
//         payload.password = 'deletepass';
//         payload.subcode = 'deletesubcode';
//         payload.agentId = testUser.Id;
//         payload.carrierCode = 'DELETECARRIER';
//         payload.states = new List<String>{'GA'};
//         payload.policyTypes = new List<String>{'Homeowners'};
//         Agent_Carrier_Credential__c cred = new Agent_Carrier_Credential__c();

//         Test.startTest();
//         Agent_Carrier_Credential__c deletedCred = new Agent_Carrier_Credential__c();
//         Test.stopTest();

//         System.assertEquals(true, deletedCred.Is_Deleted__c, 'Credential should be deleted');
//     }

//     @isTest
//     static void testGetThirdPartyCredentials() {
//         User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User'];
//         RI_EnigmaRequestPayload reqPayload = new RI_EnigmaRequestPayload();
//         reqPayload.agentId = testUser.Id;
//         reqPayload.carrierCodes = new List<String>{'TESTCARRIER'};
//         reqPayload.states = new List<String>{'GA'};
//         reqPayload.policyTypes = new List<String>{'Homeowners'};
//         Test.startTest();
//         List<Agent_Carrier_Credential__c> creds = RI_AgentCarrierCredentialRepo.getThirdPartyCredentials(reqPayload);
//         Test.stopTest();
//         System.assertNotEquals(null, creds, 'Should return credentials');
//         System.assert(creds.size() >= 1, 'Should return at least one credential');
//     }
    
    
//     static void insertEnigmaSetting(){
//         User adminUser = [SELECT Id FROM User WHERE LastName = 'Admin' AND  Alias = 'admin'];
//         System.runAs(adminUser) {
//             // Setup test data
//             Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c();
//             settings.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
//             settings.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
//             insert settings;
//         }
//     }
// } 