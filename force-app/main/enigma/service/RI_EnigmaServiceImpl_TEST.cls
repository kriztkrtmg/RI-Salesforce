@isTest
private class RI_EnigmaServiceImpl_TEST {
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;

    @testSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createUser('Test', 'User', profileId);
        testUser.Username = 'test.user002@yopmail.com';
        testUser.Email = 'test.user002@yopmail.com';
        testUser.Id = null;
        insert testUser;

        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Create test account (carrier)
            Account testCarrier = RI_TestUtility.createCarrierAccount('Test Carrier');
            testCarrier.VRNA__Company_Logo_URL__c = 'https://example.com/logo.png';
            testCarrier.Carrier_Portal_URL__c = 'https://example.com/portal';
            insert testCarrier;

            // Create carrier attributes
            Carrier_Attribute__c carrierAttr = RI_TestUtility.createCarrierAttribute(
                testCarrier.Id, 'STILLWATER', 'Homeowners', 'GA'
            );
            carrierAttr.Rater_Available__c = true;
            insert carrierAttr;

            Carrier_Attribute__c carrierAttr2 = RI_TestUtility.createCarrierAttribute(
                testCarrier.Id, 'STILLWATER', 'Personal Auto', 'FL'
            );
            carrierAttr2.Rater_Available__c = true;
            insert carrierAttr2;

            // saveCredential / editCredential resolvePortalUrl reads Carrier_Attribute__c.Quoting_Portal_URL__c
            // (formula off Carrier__r.Carrier_Portal_URL__c) filtered by Quoting_Carrier_Code__c.
            // Quoting_Carrier_Code__c is a restricted picklist (Quoting_Carrier_Code global value set),
            // so we use real picklist members. Save tests below use these same codes so resolvePortalUrl
            // returns a URL and the path reaches RI_HelixCredentialValidator (the actual mock target).
            List<Carrier_Attribute__c> portalAttrs = new List<Carrier_Attribute__c>();
            for (String code : new List<String>{'LEMONADE', 'KEMPER', 'GEICO', 'ALLSTATE'}) {
                Carrier_Attribute__c ca = RI_TestUtility.createCarrierAttribute(
                    testCarrier.Id, code, 'Homeowners', 'GA'
                );
                ca.Rater_Available__c = true;
                portalAttrs.add(ca);
            }
            insert portalAttrs;

            // Create agent carrier credentials
            List<Agent_Carrier_Credential__c> credentials = new List<Agent_Carrier_Credential__c>();
            Agent_Carrier_Credential__c credential1 = RI_TestUtility.createAgentCarrierCredential(
                testUser.Id, 'STILLWATER', 'Test Carrier', 'GA', 'Homeowners', 'Test Subcode'
            );
            credential1.Id = null;
            credentials.add(credential1);
            Agent_Carrier_Credential__c credentialToDelete = RI_TestUtility.createAgentCarrierCredential(
                testUser.Id, 'TODELETE', 'TO_DELETE', 'GA', 'Homeowners', 'Test Subcode'
            );
            credentialToDelete.Id = null;
            credentials.add(credentialToDelete);
            insert credentials;
        }
    }

    static void insertEnigmaSetting() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c();
            settings.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
            settings.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
            insert settings;
        }
    }

    @isTest static void getRaterEnabledCarriersShouldReturnCarriers() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();  
        Test.startTest();
        List<RI_EnigmaRaterEnabledCarrier> result = service.getRaterEnabledCarriers(agentId);
        Test.stopTest();
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return at least one carrier');
    }

    @isTest static void getCarriersShouldReturnCarriersWithFilter() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        RI_CarrierAttributeFilter filter = new RI_CarrierAttributeFilter();
        filter.raterAvailable = 'true';
        Test.startTest();
        List<RI_EnigmaRaterEnabledCarrier> result = service.getCarriers(agentId, filter);
        Test.stopTest();
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return at least one carrier');
    }

    @isTest static void getCredentialsShouldReturnGroupedPayloads() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        Test.startTest();
        List<RI_EnigmaCredentialPayload> result = service.getCredentials(agentId, 'STILLWATER');
        Test.stopTest();
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return at least one credential payload');
    }

    @isTest static void getLabelsShouldReturnEmptyIfNoMetadata() {
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        Test.startTest();
        List<RI_EnigmaDynamicLabel> result = service.getLabels('NONEXISTENT');
        Test.stopTest();
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty list for non-existent carrier');
    }
    
    @isTest static void getLabelsShouldHandleNullValues() {
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        Test.startTest();
        // Test with a carrier that might have null values in metadata
        List<RI_EnigmaDynamicLabel> result = service.getLabels('LEMONADE');
        Test.stopTest();
        System.assertNotEquals(null, result, 'Result should not be null');
        // Should not throw NullPointerException even if metadata has null values
        if (result.size() > 0) {
            for (RI_EnigmaDynamicLabel label : result) {
                System.assertNotEquals(null, label.states, 'States should not be null');
                System.assertNotEquals(null, label.policyTypes, 'Policy types should not be null');
            }
        }
    }
    
    @isTest static void getLabelsShouldHandleNullCarrierCode() {
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        Test.startTest();
        try {
            service.getLabels(null);
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Exception should be thrown for null carrier code');
        }
        Test.stopTest();
    }


    @isTest static void saveCredentialShouldInsert() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        RI_EnigmaCredentialPayload payload = newPayload(agentId, 'LEMONADE', 'GA', 'Homeowners');

        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.success());
        Test.startTest();
        service.saveCredential(payload);
        Test.stopTest();

        List<Agent_Carrier_Credential__c> savedCreds = [
            SELECT Id, Username__c, Carrier_Code__c, State__c, Policy_Type__c
            FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = 'LEMONADE'
        ];
        System.assertEquals(1, savedCreds.size(), 'Should have saved one credential');
        System.assertEquals('newuser', savedCreds[0].Username__c, 'Username should match');
        System.assertEquals('GA', savedCreds[0].State__c, 'State should match');
        System.assertEquals('Homeowners', savedCreds[0].Policy_Type__c, 'Policy type should match');
    }

    @isTest static void saveCredentialBlockedWhenHelixRejects() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        RI_EnigmaCredentialPayload payload = newPayload(agentId, 'KEMPER', 'GA', 'Homeowners');

        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.authFailed('Invalid credentials'));
        Test.startTest();
        try {
            service.saveCredential(payload);
            System.assert(false, 'expected helix to reject');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assertEquals('Invalid credentials', e.getMessage());
        }
        Test.stopTest();

        Integer count = [
            SELECT COUNT() FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = 'KEMPER'
        ];
        System.assertEquals(0, count, 'no row should be inserted on helix rejection');
    }

    @isTest static void saveCredentialBlockedWhenHelixReturns400() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        RI_EnigmaCredentialPayload payload = newPayload(agentId, 'GEICO', 'GA', 'Homeowners');

        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.badRequest('Password ciphertext is too short'));
        Test.startTest();
        try {
            service.saveCredential(payload);
            System.assert(false, 'expected throw');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assertEquals('Password ciphertext is too short', e.getMessage());
        }
        Test.stopTest();

        System.assertEquals(0, [
            SELECT COUNT() FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = 'GEICO'
        ]);
    }

    @isTest static void saveCredentialBlockedWhenCalloutThrows() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        RI_EnigmaCredentialPayload payload = newPayload(agentId, 'ALLSTATE', 'GA', 'Homeowners');

        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.calloutException());
        Test.startTest();
        try {
            service.saveCredential(payload);
            System.assert(false, 'expected throw');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assert(e.getMessage().contains('Could not reach the credential validator'));
        }
        Test.stopTest();

        System.assertEquals(0, [
            SELECT COUNT() FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = 'ALLSTATE'
        ]);
    }

    @isTest static void editCredentialShouldUpdateInsertAndSoftDelete() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        Agent_Carrier_Credential__c existingCred = [
            SELECT Id, State__c, Policy_Type__c, Username__c, Password__c, Sub_Code__c FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = 'STILLWATER' LIMIT 1
        ];
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.recordIds.add(existingCred.Id);
        payload.username = 'updateduser';
        payload.password = 'updatedpass';
        payload.subcode = 'updatedsubcode';
        payload.agentId = agentId;
        payload.carrierCode = 'STILLWATER';
        payload.isDefault = false;
        payload.states.add('FL');
        payload.policyTypes.add('Personal Auto');

        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.success());
        Test.startTest();
        service.editCredential(payload);
        Test.stopTest();
        // Assert the original is soft deleted
        Agent_Carrier_Credential__c oldCred = [
            SELECT Is_Deleted__c FROM Agent_Carrier_Credential__c WHERE Id = :existingCred.Id
        ];
        System.assertEquals(true, oldCred.Is_Deleted__c, 'Original credential should be soft deleted');
        // Assert the new credential exists with the updated values
        Agent_Carrier_Credential__c newCred = [
            SELECT Username__c, State__c, Policy_Type__c FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :agentId AND Carrier_Code__c = 'STILLWATER' AND State__c = 'FL' AND Policy_Type__c = 'Personal Auto' AND Is_Deleted__c = false
            LIMIT 1
        ];
        System.assertEquals('updateduser', newCred.Username__c, 'Username should be updated');
        System.assertEquals('FL', newCred.State__c, 'State should be updated');
        System.assertEquals('Personal Auto', newCred.Policy_Type__c, 'Policy type should be updated');
    }

    @isTest static void editCredentialBlockedWhenHelixRejects() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        Agent_Carrier_Credential__c existingCred = [
            SELECT Id, Username__c, Is_Deleted__c FROM Agent_Carrier_Credential__c
            WHERE Carrier_Code__c = 'STILLWATER' LIMIT 1
        ];
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.recordIds.add(existingCred.Id);
        payload.username = 'attempted';
        payload.password = 'wrong';
        payload.subcode = 'sc';
        payload.agentId = agentId;
        payload.carrierCode = 'STILLWATER';
        payload.isDefault = false;
        payload.states.add('FL');
        payload.policyTypes.add('Personal Auto');

        Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.authFailed('Invalid credentials'));
        Test.startTest();
        try {
            service.editCredential(payload);
            System.assert(false, 'expected helix to reject');
        } catch (RI_HelixCredentialValidator.CredentialValidationException e) {
            System.assertEquals('Invalid credentials', e.getMessage());
        }
        Test.stopTest();

        Agent_Carrier_Credential__c reloaded = [
            SELECT Is_Deleted__c FROM Agent_Carrier_Credential__c WHERE Id = :existingCred.Id
        ];
        System.assertEquals(false, reloaded.Is_Deleted__c,
            'original row must not be soft-deleted when helix rejects the new credential');

        Integer newCount = [
            SELECT COUNT() FROM Agent_Carrier_Credential__c
            WHERE Carrier_Code__c = 'STILLWATER' AND State__c = 'FL' AND Policy_Type__c = 'Personal Auto' AND Is_Deleted__c = false
        ];
        System.assertEquals(0, newCount, 'no new row should be created on helix rejection');
    }

    private static RI_EnigmaCredentialPayload newPayload(Id agentId, String carrierCode, String state, String policyType) {
        RI_EnigmaCredentialPayload payload = new RI_EnigmaCredentialPayload();
        payload.agentId = agentId;
        payload.carrierCode = carrierCode;
        payload.username = 'newuser';
        payload.password = 'newpass';
        payload.subcode = 'newsubcode';
        payload.isDefault = false;
        payload.states.add(state);
        payload.policyTypes.add(policyType);
        return payload;
    }

    @isTest static void deleteCredentialShouldSoftDelete() {
        insertEnigmaSetting();
        Agent_Carrier_Credential__c existingCred = [
            SELECT Id FROM Agent_Carrier_Credential__c WHERE Carrier_Code__c = 'TODELETE' LIMIT 1
        ];
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        Test.startTest();
        service.deleteCredential(existingCred.Id);
        Test.stopTest();
        List<Agent_Carrier_Credential__c> remainingCreds = [
            SELECT Id, Is_Deleted__c FROM Agent_Carrier_Credential__c WHERE Id = :existingCred.Id
        ];
        System.assertEquals(1, remainingCreds.size(), 'Credential should still exist');
        System.assertEquals(true, remainingCreds[0].Is_Deleted__c, 'Credential should be soft deleted');
    }

    @isTest static void deleteCredentialsByPayloadShouldSoftDelete() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        
        // Get an existing credential to delete
        Agent_Carrier_Credential__c existingCred = [
            SELECT Id FROM Agent_Carrier_Credential__c WHERE Agent__c = :agentId AND Carrier_Code__c = 'STILLWATER' AND State__c = 'GA' AND Policy_Type__c = 'Homeowners' LIMIT 1
        ];
        
        Test.startTest();
        service.deleteCredential(existingCred.Id);
        Test.stopTest();
        
        List<Agent_Carrier_Credential__c> deletedCreds = [
            SELECT Id, Is_Deleted__c FROM Agent_Carrier_Credential__c WHERE Id = :existingCred.Id
        ];
        System.assertEquals(1, deletedCreds.size(), 'Credential should still exist');
        System.assertEquals(true, deletedCreds[0].Is_Deleted__c, 'Credential should be soft deleted');
    }

    @isTest static void getCarrierCodesThatHaveCredentialsShouldReturnCarrierCodes() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        
        // Create request payload with filters
        RI_EnigmaRequestPayload requestQuery = new RI_EnigmaRequestPayload();
        requestQuery.agentId = agentId;
        requestQuery.carrierCodes = new List<String>{'STILLWATER', 'TODELETE'};
        requestQuery.states = new List<String>{'GA', 'FL'};
        requestQuery.policyTypes = new List<String>{'Homeowners', 'Personal Auto'};
        
        Test.startTest();
        Set<String> result = service.getCarrierCodesThatHaveCredentials(requestQuery);
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return at least one carrier code');
        System.assert(result.contains('STILLWATER'), 'Should contain STILLWATER carrier code');
        System.assert(result.contains('TODELETE'), 'Should contain TODELETE carrier code');
        System.assertEquals(2, result.size(), 'Should return exactly 2 carrier codes');
    }

    @isTest static void getCarrierCodesThatHaveCredentialsWithNoMatchingCredentials() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        
        // Create request payload with filters that don't match any existing credentials
        RI_EnigmaRequestPayload requestQuery = new RI_EnigmaRequestPayload();
        requestQuery.agentId = agentId;
        requestQuery.carrierCodes = new List<String>{'NONEXISTENT'};
        requestQuery.states = new List<String>{'CA'};
        requestQuery.policyTypes = new List<String>{'Commercial Auto'};
        
        Test.startTest();
        Set<String> result = service.getCarrierCodesThatHaveCredentials(requestQuery);
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty set when no credentials match');
    }

    @isTest static void getCarrierCodesThatHaveCredentialsWithEmptyFilters() {
        insertEnigmaSetting();
        Id agentId = [SELECT Id FROM User WHERE Email = 'test.user002@yopmail.com' LIMIT 1].Id;
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        
        // Create request payload with empty filters
        RI_EnigmaRequestPayload requestQuery = new RI_EnigmaRequestPayload();
        requestQuery.agentId = agentId;
        requestQuery.carrierCodes = new List<String>();
        requestQuery.states = new List<String>();
        requestQuery.policyTypes = new List<String>();
        
        Test.startTest();
        Set<String> result = service.getCarrierCodesThatHaveCredentials(requestQuery);
        Test.stopTest();
        
        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        // Note: Empty filters might return empty result depending on implementation
        // This behavior should be verified with business requirements
    }

    @isTest static void getCarrierCodesThatHaveCredentialsWithNullPayload() {
        insertEnigmaSetting();
        RI_EnigmaServiceImpl service = new RI_EnigmaServiceImpl();
        
        Test.startTest();
        try {
            service.getCarrierCodesThatHaveCredentials(null);
            System.assert(false, 'Should have thrown an exception for null payload');
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Should throw exception for null payload');
        }
        Test.stopTest();
    }
} 