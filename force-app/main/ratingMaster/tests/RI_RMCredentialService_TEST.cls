@IsTest
private class RI_RMCredentialService_TEST {
    private static final String CARRIER_CODE = RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS;
    private static final String STATE = RI_RMTestDataFactory.DEFAULT_STATE;
    private static final String POLICY_TYPE = RI_RMTestDataFactory.POLICY_TYPE_HOME;

    @TestSetup
    static void seed() {
        // Encryption requires Renegade_Org_Settings__c populated with AES key/IV.
        RI_RMTestDataFactory.upsertOrgSettingsWithEnigmaKeys();
    }

    private static RI_RMCredentialPayload basePayload() {
        RI_RMCredentialPayload p = new RI_RMCredentialPayload();
        p.carrierCode = CARRIER_CODE;
        p.carrierName = 'Travelers';
        p.state = STATE;
        p.policyType = POLICY_TYPE;
        p.username = 'tester';
        p.password = 'secretpass';
        p.subcode = '12345';
        p.subcodeLabel = 'Agent ID';
        return p;
    }

    @IsTest
    static void getContextReturnslabelsandnullexistingWhennocredential() {
        Test.startTest();
        RI_RatingMasterDTO.CredentialContext ctx = RI_RMCredentialService.getContext(
            CARRIER_CODE, 'Travelers', STATE, POLICY_TYPE
        );
        Test.stopTest();
        System.assertNotEquals(null, ctx);
        System.assertNotEquals(null, ctx.labels);
        System.assertEquals(null, ctx.existing);
    }

    @IsTest
    static void saveInsertsagentcarriercredential() {
        Test.startTest();
        RI_RMCredentialService.save(basePayload());
        Test.stopTest();
        Id agentId = UserInfo.getUserId();
        String code = CARRIER_CODE;
        List<Agent_Carrier_Credential__c> rows = [
            SELECT Id, Agent__c, Carrier_Code__c, Username__c, State__c, Policy_Type__c
            FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :agentId AND Carrier_Code__c = :code
        ];
        System.assertEquals(1, rows.size());
        System.assertEquals(STATE, rows[0].State__c);
        System.assertEquals(POLICY_TYPE, rows[0].Policy_Type__c);
        System.assertEquals('tester', rows[0].Username__c);
    }

    @IsTest
    static void updateCredentialChangesexistingrow() {
        RI_RMCredentialService.save(basePayload());
        String code = CARRIER_CODE;
        Agent_Carrier_Credential__c row = [
            SELECT Id FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = :code LIMIT 1
        ];

        RI_RMCredentialPayload p = basePayload();
        p.recordId = String.valueOf(row.Id);
        p.username = 'updated';
        p.password = 'newpass';

        Test.startTest();
        RI_RMCredentialService.updateCredential(p);
        Test.stopTest();

        Agent_Carrier_Credential__c reloaded = [
            SELECT Username__c FROM Agent_Carrier_Credential__c WHERE Id = :row.Id
        ];
        System.assertEquals('updated', reloaded.Username__c);
    }

    @IsTest
    static void updateCredentialBlankrecordidThrows() {
        RI_RMCredentialPayload p = basePayload();
        p.recordId = null;
        try {
            RI_RMCredentialService.updateCredential(p);
            System.assert(false, 'expected throw');
        } catch (RI_RMCredentialHelper.CredentialValidationException e) {
            System.assert(e.getMessage().contains('record id'));
        }
    }

    @IsTest
    static void saveInvalidpayloadThrowsvalidation() {
        try {
            RI_RMCredentialService.save(null);
            System.assert(false, 'expected throw');
        } catch (RI_RMCredentialHelper.CredentialValidationException e) {
            System.assert(true);
        }
    }
}
