@IsTest
private class RI_EnigmaCredentialPayload_TEST {

    private static RI_EnigmaCredentialPayload buildPayload(Boolean isDefault, String state, String policyType) {
        RI_EnigmaCredentialPayload p = new RI_EnigmaCredentialPayload();
        p.agentId = UserInfo.getUserId();
        p.carrierCode = 'STILLWATER';
        p.carrierName = 'Stillwater';
        p.username = 'user';
        p.password = 'plain-pwd';
        p.subcode = 'sc';
        p.isDefault = isDefault;
        if (state != null) p.states.add(state);
        if (policyType != null) p.policyTypes.add(policyType);
        return p;
    }

    private static void seedOrgSettings() {
        Renegade_Org_Settings__c s = Renegade_Org_Settings__c.getOrgDefaults();
        if (s == null || s.Id == null) {
            s = new Renegade_Org_Settings__c();
            s.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
            s.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
            insert s;
        }
    }

    @IsTest
    static void toAgentCarrierCredentialEncryptedDefault() {
        seedOrgSettings();
        RI_EnigmaCredentialPayload p = buildPayload(true, null, null);
        String enc = RI_QuotingCredsHelper.encryptAndEncodePassword('plain-pwd');

        Test.startTest();
        Agent_Carrier_Credential__c row = RI_EnigmaCredentialPayload.toAgentCarrierCredential(p, enc);
        Test.stopTest();

        System.assertEquals('STILLWATER', row.Carrier_Code__c);
        System.assertEquals(enc, row.Password__c);
        System.assertEquals(true, row.Is_Default__c);
        System.assertEquals(null, row.State__c);
        System.assertEquals(null, row.Policy_Type__c);
    }

    @IsTest
    static void toAgentCarrierCredentialEncryptedStateScoped() {
        seedOrgSettings();
        RI_EnigmaCredentialPayload p = buildPayload(false, 'GA', 'Homeowners');
        String enc = RI_QuotingCredsHelper.encryptAndEncodePassword('plain-pwd');

        Test.startTest();
        Agent_Carrier_Credential__c row = RI_EnigmaCredentialPayload.toAgentCarrierCredential(p, enc);
        Test.stopTest();

        System.assertEquals('GA', row.State__c);
        System.assertEquals('Homeowners', row.Policy_Type__c);
        System.assertEquals(enc, row.Password__c);
        System.assertEquals(false, row.Is_Default__c);
    }

    @IsTest
    static void toAgentCarrierCredentialInferringDefault() {
        seedOrgSettings();
        RI_EnigmaCredentialPayload p = buildPayload(true, null, null);

        Test.startTest();
        Agent_Carrier_Credential__c row = RI_EnigmaCredentialPayload.toAgentCarrierCredential(p);
        Test.stopTest();

        System.assertEquals(true, row.Is_Default__c);
        System.assertEquals(null, row.State__c);
        System.assertEquals(null, row.Policy_Type__c);
        System.assertNotEquals(null, row.Password__c, 'Password should be encrypted');
    }
}
