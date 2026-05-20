/**
 * Coverage-focused additions for RI_EnigmaServiceImpl methods not exercised by the existing
 * test class (getLabels match path, deleteCredential edge cases, getThirdPartyCredentials,
 * hasDefaultCredential).
 */
@IsTest
private class RI_EnigmaServiceImpl_Extra_TEST {

    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;

    @TestSetup
    static void seed() {
        User testUser = RI_TestUtility.createUser('Extra', 'User', profileId);
        testUser.Username = 'extra.user_eis@yopmail.com';
        testUser.Email = 'extra.user_eis@yopmail.com';
        testUser.Id = null;
        insert testUser;

        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            Renegade_Org_Settings__c s = new Renegade_Org_Settings__c();
            s.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
            s.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
            insert s;

            // Default credential for hasDefaultCredential + delete-default branch.
            Agent_Carrier_Credential__c def = RI_TestUtility.createAgentCarrierCredential(
                testUser.Id, 'ALLSTATE', 'Allstate', null, null, 'sub'
            );
            def.Id = null;
            def.Is_Default__c = true;
            insert def;

            // State-scoped credential for getThirdPartyCredentials.
            Agent_Carrier_Credential__c scoped = RI_TestUtility.createAgentCarrierCredential(
                testUser.Id, 'ALLSTATE', 'Allstate', 'GA', 'Homeowners', 'sub'
            );
            scoped.Id = null;
            scoped.Is_Default__c = false;
            insert scoped;
        }
    }

    @IsTest
    static void getLabelsForCarrierWithMdtData() {
        RI_EnigmaServiceImpl svc = new RI_EnigmaServiceImpl();
        Test.startTest();
        // 'ALLSTATE' exists in Carrier_Credential_Management__mdt in this org, so the
        // loop body executes and populates labels with state/policyType split.
        List<RI_EnigmaDynamicLabel> result = svc.getLabels('ALLSTATE');
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void deleteCredentialBlankRecordIdThrows() {
        RI_EnigmaServiceImpl svc = new RI_EnigmaServiceImpl();
        Test.startTest();
        try {
            svc.deleteCredential('');
            System.assert(false, 'expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null);
        }
        Test.stopTest();
    }

    @IsTest
    static void deleteCredentialDefaultRowThrows() {
        Id agentId = [SELECT Id FROM User WHERE Email = 'extra.user_eis@yopmail.com' LIMIT 1].Id;
        Agent_Carrier_Credential__c def = [
            SELECT Id FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :agentId AND Carrier_Code__c = 'ALLSTATE' AND Is_Default__c = true LIMIT 1
        ];

        RI_EnigmaServiceImpl svc = new RI_EnigmaServiceImpl();
        Test.startTest();
        try {
            svc.deleteCredential(def.Id);
            System.assert(false, 'expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null);
        }
        Test.stopTest();
    }

    @IsTest
    static void getThirdPartyCredentialsReturnsResults() {
        Id agentId = [SELECT Id FROM User WHERE Email = 'extra.user_eis@yopmail.com' LIMIT 1].Id;
        RI_EnigmaRequestPayload req = new RI_EnigmaRequestPayload();
        req.agentId = agentId;
        req.carrierCodes = new List<String>{ 'ALLSTATE' };
        req.states = new List<String>{ 'GA' };
        req.policyTypes = new List<String>{ 'Homeowners' };

        RI_EnigmaServiceImpl svc = new RI_EnigmaServiceImpl();
        Test.startTest();
        RI_EnigmaResponsePayload res = svc.getThirdPartyCredentials(req);
        Test.stopTest();

        System.assertNotEquals(null, res);
        System.assertNotEquals(null, res.credentials);
    }

    @IsTest
    static void hasDefaultCredentialReturnsTrueWhenDefaultExists() {
        Id agentId = [SELECT Id FROM User WHERE Email = 'extra.user_eis@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl svc = new RI_EnigmaServiceImpl();
        Test.startTest();
        Boolean hasDefault = svc.hasDefaultCredential(agentId, 'ALLSTATE');
        Test.stopTest();
        System.assertEquals(true, hasDefault);
    }

    @IsTest
    static void deleteCredentialsByPayloadRemovesMatching() {
        Id agentId = [SELECT Id FROM User WHERE Email = 'extra.user_eis@yopmail.com' LIMIT 1].Id;
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = agentId;
        payload.carrierCode = 'ALLSTATE';
        payload.username = 'whatever';
        payload.password = 'whatever';
        payload.subcode = 'sub';
        payload.isDefault = false;
        payload.states.add('GA');
        payload.policyTypes.add('Homeowners');

        RI_EnigmaServiceImpl svc = new RI_EnigmaServiceImpl();
        Test.startTest();
        svc.deleteCredentials(payload);
        Test.stopTest();

        Integer remaining = [
            SELECT COUNT() FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :agentId AND Carrier_Code__c = 'ALLSTATE' AND State__c = 'GA' AND Is_Deleted__c = false
        ];
        System.assertEquals(0, remaining, 'scoped row should be soft-deleted');
    }
}
