@isTest
private class RI_EnigmaServiceHelper_TEST {
    @testSetup
    static void setupTestData() {

        User adminUser = RI_TestUtility.createAdminUser();   

        // Create a test user and agent
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;
        User testUser = RI_TestUtility.createUser('Test', 'User', profileId);
        testUser.Username = 'test.user' + System.now().millisecond() + '@yopmail.com';
        testUser.Email = 'test.user' + System.now().millisecond() + '@yopmail.com';
        testUser.Id = null;
        insert testUser;
    }

    @isTest static void groupCredentialsShouldGroupByKey() {
        insertEnigmaSetting();
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        List<Agent_Carrier_Credential__c> creds = new List<Agent_Carrier_Credential__c>{
            RI_TestUtility.createAgentCarrierCredential(testUser.Id, 'C1', 'Carrier1', 'GA', 'Home', 'SC1'),
            RI_TestUtility.createAgentCarrierCredential(testUser.Id, 'C1', 'Carrier1', 'FL', 'Auto', 'SC1'),
            RI_TestUtility.createAgentCarrierCredential(testUser.Id, 'C1', 'Carrier1', 'GA', 'Home', 'SC1')
        };
        Map<String, RI_EnigmaCredentialPayload> grouped = RI_EnigmaServiceHelper.groupCredentials(creds);
        System.assertEquals(1, grouped.size(), 'Should group by username|password|subcode');
        for (RI_EnigmaCredentialPayload payload : grouped.values()) {
            System.assert(payload.states.contains('GA'), 'Should contain GA');
            System.assert(payload.states.contains('FL'), 'Should contain FL');
            System.assert(payload.policyTypes.contains('Home'), 'Should contain Home');
            System.assert(payload.policyTypes.contains('Auto'), 'Should contain Auto');
            System.assertEquals('SC1', payload.subcode, 'Subcode should be SC1');
        }
    }

    @isTest static void buildGroupKeyShouldReturnCorrectKey() {
        insertEnigmaSetting();
        Agent_Carrier_Credential__c cred = new Agent_Carrier_Credential__c(Username__c='u', Password__c='p', Sub_Code__c='s');
        String key = RI_EnigmaServiceHelper.buildGroupKey(cred);
        System.assertEquals('u|p|s', key, 'Group key should be u|p|s');
    }

    @isTest static void buildStateProductKeyShouldReturnCorrectKey() {
        String key = RI_EnigmaServiceHelper.buildStateProductKey('GA', 'Home');
        System.assertEquals('GA|Home', key, 'StateProduct key should be GA|Home');
    }

    @isTest static void buildComboSetShouldReturnAllCombos() {
        List<String> states = new List<String>{'GA', 'FL'};
        List<String> products = new List<String>{'Home', 'Auto'};
        Set<String> combos = RI_EnigmaServiceHelper.buildComboSet(states, products);
        System.assertEquals(4, combos.size(), 'Should return all state|product combos');
        System.assert(combos.contains('GA|Home'), 'Should contain GA|Home');
        System.assert(combos.contains('GA|Auto'), 'Should contain GA|Auto');
        System.assert(combos.contains('FL|Home'), 'Should contain FL|Home');
        System.assert(combos.contains('FL|Auto'), 'Should contain FL|Auto');
    }

    @isTest static void buildCredentialPayloadShouldMapFields() {
        Agent_Carrier_Credential__c cred = new Agent_Carrier_Credential__c(
            Username__c='u', Password__c='p', Sub_Code__c='s', Agent__c='A', Carrier_Code__c='C', Name_Of_Carrier__c='N'
        );
        RI_EnigmaCredentialPayload payload = RI_EnigmaServiceHelper.buildCredentialPayload(cred);
        System.assertEquals('u', payload.username, 'Username should be u');
        System.assertEquals('s', payload.subcode, 'Subcode should be s');
        System.assertEquals('A', payload.agentId, 'AgentId should be A');
        System.assertEquals('C', payload.carrierCode, 'CarrierCode should be C');
        System.assertEquals('N', payload.carrierName, 'CarrierName should be N');
        System.assertNotEquals(null, payload.states, 'States should not be null');
        System.assertNotEquals(null, payload.policyTypes, 'PolicyTypes should not be null');
        System.assertNotEquals(null, payload.recordIds, 'RecordIds should not be null');
    }

    @isTest static void validateCredentialPayloadShouldThrowOnInvalid() {
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        Boolean thrown = false;
        try {
            RI_EnigmaServiceHelper.validateCredentialPayload(payload);
        } catch (Exception e) {
            thrown = true;
        }
        System.assert(thrown, 'Should throw on invalid payload');
    }

    @isTest static void buildStateProductMapShouldMapCorrectly() {
        List<Agent_Carrier_Credential__c> creds = new List<Agent_Carrier_Credential__c>{
            new Agent_Carrier_Credential__c(State__c='GA', Policy_Type__c='Home'),
            new Agent_Carrier_Credential__c(State__c='FL', Policy_Type__c='Auto')
        };
        Map<String, Agent_Carrier_Credential__c> mapResult = RI_EnigmaServiceHelper.buildStateProductMap(creds);
        System.assertEquals(2, mapResult.size(), 'Should have 2 entries in stateProduct map');
        System.assert(mapResult.containsKey('GA|Home'), 'Should contain GA|Home');
        System.assert(mapResult.containsKey('FL|Auto'), 'Should contain FL|Auto');
    }

    @isTest static void getComboSetFromRecordsShouldReturnCombos() {
        List<Agent_Carrier_Credential__c> creds = new List<Agent_Carrier_Credential__c>{
            new Agent_Carrier_Credential__c(State__c='GA', Policy_Type__c='Home'),
            new Agent_Carrier_Credential__c(State__c='FL', Policy_Type__c='Auto')
        };
        Set<String> combos = RI_EnigmaServiceHelper.getComboSetFromRecords(creds);
        System.assertEquals(2, combos.size(), 'Should have 2 combos');
        System.assert(combos.contains('GA|Home'), 'Should contain GA|Home');
        System.assert(combos.contains('FL|Auto'), 'Should contain FL|Auto');
    }

    @isTest static void getCredentialsToUpdateShouldReturnChanged() {
        insertEnigmaSetting();

        Agent_Carrier_Credential__c rec = new Agent_Carrier_Credential__c(
            Username__c='old', Password__c='old', Sub_Code__c='old', State__c='GA', Policy_Type__c='Home'
        );
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.username = 'new';
        payload.password = 'new';
        payload.subcode = 'new';
        payload.states.add('GA');
        payload.policyTypes.add('Home');
        payload.agentId = 'A';
        payload.carrierCode = 'C';
        payload.carrierName = 'N';
        Set<String> combos = new Set<String>{'GA|Home'};
        List<Agent_Carrier_Credential__c> toUpdate = RI_EnigmaServiceHelper.getCredentialsToUpdate(
            new List<Agent_Carrier_Credential__c>{rec}, combos, payload
        );
        System.assertEquals(1, toUpdate.size(), 'Should return record to update');
    }

    @isTest static void getCredentialsToSoftDeleteShouldReturnCorrect() {
        insertEnigmaSetting();

        Agent_Carrier_Credential__c rec = new Agent_Carrier_Credential__c(State__c='GA', Policy_Type__c='Home');
        Set<String> combos = new Set<String>{'FL|Auto'};
        List<Agent_Carrier_Credential__c> toDelete = RI_EnigmaServiceHelper.getCredentialsToSoftDelete(
            new List<Agent_Carrier_Credential__c>{rec}, combos
        );
        System.assertEquals(1, toDelete.size(), 'Should return record to soft delete');
        System.assertEquals(true, toDelete[0].Is_Deleted__c, 'Should set Is_Deleted__c to true');
    }

    @isTest static void getCredentialsToInsertShouldReturnNewRecords() {
        insertEnigmaSetting();

        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.username = 'u';
        payload.password = 'p';
        payload.subcode = 's';
        payload.agentId = 'A';
        payload.carrierCode = 'C';
        payload.carrierName = 'N';
        payload.states.add('GA');
        payload.policyTypes.add('Home');
        Set<String> newCombos = new Set<String>{'GA|Home', 'FL|Auto'};
        Set<String> existingCombos = new Set<String>{'GA|Home'};
        List<Agent_Carrier_Credential__c> toInsert = RI_EnigmaServiceHelper.getCredentialsToInsert(newCombos, existingCombos, payload);
        System.assertEquals(1, toInsert.size(), 'Should return only new combo');
        System.assertEquals('FL', toInsert[0].State__c, 'State should be FL');
        System.assertEquals('Auto', toInsert[0].Policy_Type__c, 'PolicyType should be Auto');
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
