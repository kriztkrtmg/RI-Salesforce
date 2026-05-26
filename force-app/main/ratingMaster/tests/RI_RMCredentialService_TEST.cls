@IsTest
private class RI_RMCredentialService_TEST {
    private static final String CARRIER_CODE = RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS;
    private static final String STATE = RI_RMTestDataFactory.DEFAULT_STATE;
    private static final String POLICY_TYPE = RI_RMTestDataFactory.POLICY_TYPE_HOME;

    @TestSetup
    static void seed() {
        // Encryption requires Renegade_Org_Settings__c populated with AES key/IV.
        RI_RMTestDataFactory.upsertOrgSettingsWithEnigmaKeys();
        // resolvePortalUrl needs a Carrier_Attribute__c row matching (carrier, state, LOB)
        // with a non-null Quoting_Portal_URL__c — otherwise save/update throws before reaching helix.
        RI_RMTestDataFactory.seedCarrierAttributeForCredential(CARRIER_CODE, STATE, POLICY_TYPE);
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
    static void saveInsertsagentcarriercredentialWhenHelixAuthenticates() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.success());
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
    static void saveBlockedWhenHelixReturnsAuthenticatedFalse() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.authFailed('Invalid credentials'));
        String code = CARRIER_CODE;
        Integer before = [
            SELECT COUNT() FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = :code
        ];

        Test.startTest();
        try {
            RI_RMCredentialService.save(basePayload());
            System.assert(false, 'expected helix to reject');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assertEquals('Invalid credentials', e.getMessage());
        }
        Test.stopTest();

        Integer after = [
            SELECT COUNT() FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = :code
        ];
        System.assertEquals(before, after, 'no row should be inserted on helix rejection');
    }

    @IsTest
    static void saveBlockedWhenHelixReturns400() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.badRequest('Password ciphertext is too short'));
        Test.startTest();
        try {
            RI_RMCredentialService.save(basePayload());
            System.assert(false, 'expected throw');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assertEquals('Password ciphertext is too short', e.getMessage());
        }
        Test.stopTest();
        String code = CARRIER_CODE;
        System.assertEquals(0, [
            SELECT COUNT() FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = :code
        ]);
    }

    @IsTest
    static void saveBlockedWhenHelixReturns5xx() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.serverError());
        Test.startTest();
        try {
            RI_RMCredentialService.save(basePayload());
            System.assert(false, 'expected throw');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assert(e.getMessage() != null, 'must surface a message');
        }
        Test.stopTest();
        String code = CARRIER_CODE;
        System.assertEquals(0, [
            SELECT COUNT() FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = :code
        ]);
    }

    @IsTest
    static void saveBlockedWhenCalloutThrows() {
        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.calloutException());
        Test.startTest();
        try {
            RI_RMCredentialService.save(basePayload());
            System.assert(false, 'expected throw');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assert(e.getMessage().contains('Could not reach the credential validator'));
        }
        Test.stopTest();
        String code = CARRIER_CODE;
        System.assertEquals(0, [
            SELECT COUNT() FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = :code
        ]);
    }

    @IsTest
    static void updateCredentialChangesexistingrowWhenHelixAuthenticates() {
        Agent_Carrier_Credential__c row = seedExistingRow('tester');

        RI_RMCredentialPayload p = basePayload();
        p.recordId = String.valueOf(row.Id);
        p.username = 'updated';
        p.password = 'newpass';

        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.success());
        Test.startTest();
        RI_RMCredentialService.updateCredential(p);
        Test.stopTest();

        Agent_Carrier_Credential__c reloaded = [
            SELECT Username__c FROM Agent_Carrier_Credential__c WHERE Id = :row.Id
        ];
        System.assertEquals('updated', reloaded.Username__c);
    }

    @IsTest
    static void updateCredentialBlockedWhenHelixRejects() {
        Agent_Carrier_Credential__c row = seedExistingRow('tester');

        RI_RMCredentialPayload p = basePayload();
        p.recordId = String.valueOf(row.Id);
        p.username = 'attempted-but-blocked';
        p.password = 'wrong';

        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.authFailed('Invalid credentials'));
        Test.startTest();
        try {
            RI_RMCredentialService.updateCredential(p);
            System.assert(false, 'expected helix to reject update');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assertEquals('Invalid credentials', e.getMessage());
        }
        Test.stopTest();

        Agent_Carrier_Credential__c reloaded = [
            SELECT Username__c FROM Agent_Carrier_Credential__c WHERE Id = :row.Id
        ];
        System.assertEquals('tester', reloaded.Username__c,
            'row should be unchanged when helix rejects');
    }

    private static Agent_Carrier_Credential__c seedExistingRow(String username) {
        // Seed via direct DML so the test method does only ONE callout (the update's helix
        // validation). Apex test framework's mock dispatch is unreliable across multiple
        // Http.send() invocations in a single test method on this org.
        Agent_Carrier_Credential__c row = new Agent_Carrier_Credential__c();
        row.Agent__c = UserInfo.getUserId();
        row.Carrier_Code__c = CARRIER_CODE;
        row.Name_Of_Carrier__c = 'Travelers';
        row.State__c = STATE;
        row.Policy_Type__c = POLICY_TYPE;
        row.Username__c = username;
        row.Password__c = RI_QuotingCredsHelper.encryptAndEncodePassword('secret');
        row.Sub_Code__c = '12345';
        row.SubCode_Label__c = 'Agent ID';
        row.Is_Default__c = false;
        row.Is_Deleted__c = false;
        insert row;
        return row;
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
        // Local validation must fail before the helix callout — no mock needed.
        try {
            RI_RMCredentialService.save(null);
            System.assert(false, 'expected throw');
        } catch (RI_RMCredentialHelper.CredentialValidationException e) {
            System.assert(true);
        }
    }
}
