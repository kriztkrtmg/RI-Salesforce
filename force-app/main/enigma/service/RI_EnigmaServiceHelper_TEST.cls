@isTest
private class RI_EnigmaServiceHelper_TEST {
    
    @testSetup
    static void setupTestData() {
        // Create test user and agent
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;
        User testUser = RI_TestUtility.createUser('Test', 'User', profileId);
        testUser.Username = 'test.user' + System.now().millisecond() + '@yopmail.com';
        testUser.Email = 'test.user' + System.now().millisecond() + '@yopmail.com';
        testUser.Id = null;
        insert testUser;
    }

    @isTest 
    static void testGroupCredentialsShouldGroupByKey() {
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
            // Note: Since we have 3 credentials with same username|password|subcode, they should be grouped together
            System.assert(payload.recordIds.size() >= 3, 'Should have at least 3 record IDs');
        }
    }

    @isTest 
    static void testBuildGroupKeyShouldReturnCorrectKey() {
        Agent_Carrier_Credential__c cred = new Agent_Carrier_Credential__c(
            Username__c = 'u', 
            Password__c = 'p', 
            Sub_Code__c = 's'
        );
        
        String key = RI_EnigmaServiceHelper.buildGroupKey(cred);
        System.assertEquals('u|p|s', key, 'Group key should be u|p|s');
    }

    @isTest 
    static void testBuildCredentialPayloadShouldMapFields() {
        Agent_Carrier_Credential__c cred = new Agent_Carrier_Credential__c(
            Username__c = 'u', 
            Password__c = 'p', 
            Sub_Code__c = 's', 
            Agent__c = 'A', 
            Carrier_Code__c = 'C', 
            Name_Of_Carrier__c = 'N',
            State__c = 'GA', 
            Policy_Type__c = 'Home', 
            Is_Default__c = false
        );
        
        RI_EnigmaCredentialPayload payload = RI_EnigmaServiceHelper.buildCredentialPayload(cred);
        
        System.assertEquals('u', payload.username, 'Username should be u');
        System.assertEquals('p', payload.password, 'Password should be p');
        System.assertEquals('s', payload.subcode, 'Subcode should be s');
        System.assertEquals('A', payload.agentId, 'AgentId should be A');
        System.assertEquals('C', payload.carrierCode, 'CarrierCode should be C');
        System.assertEquals('N', payload.carrierName, 'CarrierName should be N');
        System.assertEquals(false, payload.isDefault, 'IsDefault should be false');
        System.assertNotEquals(null, payload.states, 'States should not be null');
        System.assertNotEquals(null, payload.policyTypes, 'PolicyTypes should not be null');
        System.assertNotEquals(null, payload.recordIds, 'RecordIds should not be null');
        System.assertEquals(1, payload.states.size(), 'Should have one state');
        System.assertEquals(1, payload.policyTypes.size(), 'Should have one policy type');
        System.assertEquals('GA', payload.states[0], 'State should be GA');
        System.assertEquals('Home', payload.policyTypes[0], 'Policy type should be Home');
        System.assertEquals(1, payload.recordIds.size(), 'Should have one record ID');
    }

    @isTest 
    static void testBuildCredentialPayloadShouldHandleDefaultCredential() {
        Agent_Carrier_Credential__c cred = new Agent_Carrier_Credential__c(
            Username__c = 'u', 
            Password__c = 'p', 
            Sub_Code__c = 's', 
            Agent__c = 'A', 
            Carrier_Code__c = 'C', 
            Name_Of_Carrier__c = 'N',
            State__c = 'GA', 
            Policy_Type__c = 'Home', 
            Is_Default__c = true
        );
        
        RI_EnigmaCredentialPayload payload = RI_EnigmaServiceHelper.buildCredentialPayload(cred);
        
        System.assertEquals(true, payload.isDefault, 'IsDefault should be true');
        System.assertEquals(1, payload.states.size(), 'Should have one state');
        System.assertEquals(1, payload.policyTypes.size(), 'Should have one policy type');
        System.assertEquals('All', payload.states[0], 'State should be All for default');
        System.assertEquals('All', payload.policyTypes[0], 'Policy type should be All for default');
    }

    @isTest 
    static void testValidateCredentialPayloadShouldThrowOnNullPayload() {
        Boolean thrown = false;
        try {
            RI_EnigmaServiceHelper.validateCredentialPayload(null);
        } catch (Exception e) {
            thrown = true;
            // The method should throw an exception for null payload
            System.assert(e instanceof AuraHandledException || e.getMessage().contains('Payload or required fields cannot be null or empty'), 
                'Should throw appropriate exception for null payload');
        }
        System.assert(thrown, 'Should throw on null payload');
    }

    @isTest 
    static void testValidateCredentialPayloadShouldThrowOnMissingRequiredFields() {
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = 'A';
        payload.carrierCode = 'C';
        payload.username = 'u';
        payload.password = 'p';
        // Missing states and policy types for non-default credential
        payload.isDefault = false;
        
        Boolean thrown = false;
        try {
            RI_EnigmaServiceHelper.validateCredentialPayload(payload);
        } catch (Exception e) {
            thrown = true;
            // The method should throw an exception for missing required fields
            System.assert(e instanceof AuraHandledException || e.getMessage().contains('Payload or required fields cannot be null or empty'), 
                'Should throw appropriate exception for missing required fields');
        }
        System.assert(thrown, 'Should throw on missing states/policy types for non-default credential');
    }

    @isTest 
    static void testValidateCredentialPayloadShouldPassOnValidPayload() {
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = 'A';
        payload.carrierCode = 'C';
        payload.username = 'u';
        payload.password = 'p';
        payload.states = new List<String>{'GA'};
        payload.policyTypes = new List<String>{'Home'};
        payload.isDefault = false;
        
        Boolean thrown = false;
        try {
            RI_EnigmaServiceHelper.validateCredentialPayload(payload);
            thrown = false;
        } catch (Exception e) {
            thrown = true;
        }
        System.assert(!thrown, 'Should not throw on valid payload');
    }

    @isTest 
    static void testValidateCredentialPayloadShouldPassOnValidDefaultPayload() {
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = 'A';
        payload.carrierCode = 'C';
        payload.username = 'u';
        payload.password = 'p';
        payload.isDefault = true;
        // Default credentials don't need states/policy types
        
        Boolean thrown = false;
        try {
            RI_EnigmaServiceHelper.validateCredentialPayload(payload);
            thrown = false;
        } catch (Exception e) {
            thrown = true;
        }
        System.assert(!thrown, 'Should not throw on valid default payload');
    }

    @isTest 
    static void testValidateCredentialPayloadShouldThrowOnMissingAgentId() {
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.carrierCode = 'C';
        payload.username = 'u';
        payload.password = 'p';
        payload.isDefault = false;
        
        Boolean thrown = false;
        try {
            RI_EnigmaServiceHelper.validateCredentialPayload(payload);
        } catch (AuraHandledException e) {
            thrown = true;
        }
        System.assert(thrown, 'Should throw on missing agent ID');
    }

    @isTest 
    static void testValidateCredentialPayloadShouldThrowOnMissingCarrierCode() {
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = 'A';
        payload.username = 'u';
        payload.password = 'p';
        payload.isDefault = false;
        
        Boolean thrown = false;
        try {
            RI_EnigmaServiceHelper.validateCredentialPayload(payload);
        } catch (AuraHandledException e) {
            thrown = true;
        }
        System.assert(thrown, 'Should throw on missing carrier code');
    }

    @isTest 
    static void testValidateCredentialPayloadShouldThrowOnMissingUsername() {
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = 'A';
        payload.carrierCode = 'C';
        payload.password = 'p';
        payload.isDefault = false;
        
        Boolean thrown = false;
        try {
            RI_EnigmaServiceHelper.validateCredentialPayload(payload);
        } catch (AuraHandledException e) {
            thrown = true;
        }
        System.assert(thrown, 'Should throw on missing username');
    }

    @isTest 
    static void testValidateCredentialPayloadShouldThrowOnMissingPassword() {
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = 'A';
        payload.carrierCode = 'C';
        payload.username = 'u';
        payload.isDefault = false;
        
        Boolean thrown = false;
        try {
            RI_EnigmaServiceHelper.validateCredentialPayload(payload);
        } catch (AuraHandledException e) {
            thrown = true;
        }
        System.assert(thrown, 'Should throw on missing password');
    }


}
