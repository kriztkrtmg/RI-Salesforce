@isTest
private class RI_AgentCarrierCredentialRepo_TEST {
    // Get a profile for user creation
    private static final Id PROFILE_ID = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;

    private static final Id LIMITED_PROFILE_ID = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id;

    @TestSetup
    static void setupTestData() {
        // Create test user (setup object)
        User adminUser = RI_TestUtility.createAdminUser();

        List<User> users = new List<User>();
        User testUser = RI_TestUtility.createUser('Test', 'User', PROFILE_ID);
        testUser.Username = 'test.user' + System.now().millisecond() + '@yopmail.com';
        testUser.Email = 'test.user' + System.now().millisecond() + '@yopmail.com';
        testUser.Id = null;
        users.add(testUser);

        User limitedUser = RI_TestUtility.createUser('Limited', 'User', LIMITED_PROFILE_ID);
        limitedUser.Username = 'limited.user' + System.now().millisecond() + '@yopmail.com';
        limitedUser.Email = 'limited.user' + System.now().millisecond() + '@yopmail.com';
        limitedUser.Id = null;
        users.add(limitedUser);

        insert users;

        // Non-setup DML must be inside runAs
        System.runAs(adminUser) {
            Agent_Carrier_Credential__c testCredential = RI_TestUtility.createAgentCarrierCredential(
                testUser.Id,
                'TESTCARRIER',
                'Test Carrier',
                'GA',
                'Homeowners',
                'TestSubcode'
            );
            insert testCredential;

            // Create additional test credential for comprehensive testing
            Agent_Carrier_Credential__c testCredential2 = RI_TestUtility.createAgentCarrierCredential(
                testUser.Id,
                'TESTCARRIER2',
                'Test Carrier 2',
                'FL',
                'Personal Auto',
                'TestSubcode2'
            );
            insert testCredential2;
        }
    }

    @isTest
    static void testGetCredentialsByAgentId() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        Test.startTest();
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getCredentialsByAgentId(
            testUser.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, credentials, 'Should return credentials list');
        System.assertEquals(2, credentials.size(), 'Should return two credentials');
        System.assert(
            credentials[0].Carrier_Code__c == 'TESTCARRIER' || credentials[0].Carrier_Code__c == 'TESTCARRIER2',
            'First credential should have expected carrier code'
        );
    }

    @isTest
    static void testGetCredentialsByAgentIdWithNoAccess() {
        User limitedUser = [SELECT Id FROM User WHERE FirstName = 'Limited' AND LastName = 'User' LIMIT 1];

        Test.startTest();
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getCredentialsByAgentId(
            limitedUser.Id
        );
        Test.stopTest();

        System.assertEquals(0, credentials.size(), 'Should return no credentials');
    }

    @isTest
    static void testGetCredentialsByAgentAndCarrier() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        Test.startTest();
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getCredentialsByAgentAndCarrier(
            testUser.Id,
            'TESTCARRIER'
        );
        Test.stopTest();

        System.assertNotEquals(null, credentials, 'Should return credentials list');
        System.assertEquals(1, credentials.size(), 'Should return one credential');
        System.assertEquals('TESTCARRIER', credentials[0].Carrier_Code__c, 'Carrier code should match');
        System.assertEquals(testUser.Id, credentials[0].Agent__c, 'Agent ID should match');
        System.assertNotEquals(null, credentials[0].Username__c, 'Username should be populated');
    }

    @isTest
    static void testGetCredentialsByAgentAndCarrierNoAccess() {
        User limitedUser = [SELECT Id FROM User WHERE FirstName = 'Limited' AND LastName = 'User' LIMIT 1];

        Test.startTest();
        try {
            System.runAs(limitedUser) {
                List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getCredentialsByAgentAndCarrier(
                    limitedUser.Id,
                    'TESTCARRIER'
                );
                System.assertEquals(0, credentials.size(), 'Should return no credentials');
            }
        } catch (Exception e) {
            System.assert(!String.isBlank(e.getMessage()), 'Should throw appropriate access exception');
        }
        Test.stopTest();
    }

    @isTest
    static void testGetCredentialsByIds() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        List<Agent_Carrier_Credential__c> existingCreds = [
            SELECT Id
            FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :testUser.Id
        ];

        List<String> recordIds = new List<String>();
        for (Agent_Carrier_Credential__c cred : existingCreds) {
            recordIds.add(cred.Id);
        }

        Test.startTest();
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getCredentialsByIds(recordIds);
        Test.stopTest();

        System.assertNotEquals(null, credentials, 'Should return credentials list');
        System.assertEquals(existingCreds.size(), credentials.size(), 'Should return all requested credentials');
        System.assertEquals(recordIds[0], credentials[0].Id, 'Should return correct credential by ID');
        System.assertNotEquals(null, credentials[0].Username__c, 'Username should be populated');
        System.assertNotEquals(null, credentials[0].Carrier_Code__c, 'Carrier code should be populated');
    }

    @isTest
    static void testGetCredentialsByIdsNoAccess() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        List<Agent_Carrier_Credential__c> existingCreds = [
            SELECT Id
            FROM Agent_Carrier_Credential__c
            WHERE Agent__c = :testUser.Id
            LIMIT 1
        ];

        List<String> recordIds = new List<String>{ existingCreds[0].Id };

        User limitedUser = [SELECT Id FROM User WHERE FirstName = 'Limited' AND LastName = 'User' LIMIT 1];
        Test.startTest();
        try {
            System.runAs(limitedUser) {
                List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getCredentialsByIds(
                    recordIds
                );
                System.assertEquals(0, credentials.size(), 'Should return no credentials');
            }
        } catch (Exception e) {
            System.assert(!String.isBlank(e.getMessage()), 'Should throw appropriate access exception');
        }
        Test.stopTest();
    }

    @isTest
    static void testGetThirdPartyCredentials() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        RI_EnigmaRequestPayload requestPayload = new RI_EnigmaRequestPayload();
        requestPayload.agentId = testUser.Id;
        requestPayload.carrierCodes = new List<String>{ 'TESTCARRIER' };
        requestPayload.states = new List<String>{ 'GA' };
        requestPayload.policyTypes = new List<String>{ 'Homeowners' };

        Test.startTest();
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getThirdPartyCredentials(
            requestPayload
        );
        Test.stopTest();

        System.assertNotEquals(null, credentials, 'Should return credentials list');
        System.assert(credentials.size() >= 1, 'Should return at least one credential');
        for (Agent_Carrier_Credential__c cred : credentials) {
            System.assertEquals(testUser.Id, cred.Agent__c, 'Agent ID should match filter');
            System.assert(
                requestPayload.carrierCodes.contains(cred.Carrier_Code__c),
                'Carrier code should match filter'
            );
        }
    }

    @isTest
    static void testGetThirdPartyCredentialsWithMultipleFilters() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        RI_EnigmaRequestPayload requestPayload = new RI_EnigmaRequestPayload();
        requestPayload.agentId = testUser.Id;
        requestPayload.carrierCodes = new List<String>{ 'TESTCARRIER', 'TESTCARRIER2' };
        requestPayload.states = new List<String>{ 'GA', 'FL' };
        requestPayload.policyTypes = new List<String>{ 'Homeowners', 'Personal Auto' };

        Test.startTest();
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getThirdPartyCredentials(
            requestPayload
        );
        Test.stopTest();

        System.assertNotEquals(null, credentials, 'Should return credentials list');
        System.assertEquals(2, credentials.size(), 'Should return both credentials matching filters');
        System.assertEquals(testUser.Id, credentials[0].Agent__c, 'First credential agent should match');
        System.assertEquals(testUser.Id, credentials[1].Agent__c, 'Second credential agent should match');
    }

    @isTest
    static void testGetCredentialsByAgentIdEmptyResults() {
        // Create a user with no credentials
        User userWithNoCreds = RI_TestUtility.createUser('Empty', 'User', PROFILE_ID);
        userWithNoCreds.Username = 'empty.user' + System.now().millisecond() + '@yopmail.com';
        userWithNoCreds.Email = 'empty.user' + System.now().millisecond() + '@yopmail.com';
        userWithNoCreds.Id = null;
        insert userWithNoCreds;

        Test.startTest();
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getCredentialsByAgentId(
            userWithNoCreds.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, credentials, 'Should return empty list, not null');
        System.assertEquals(0, credentials.size(), 'Should return no credentials for user with none');
    }

    @isTest
    static void testGetThirdPartyCredentialsWithDefaultLogic() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        // Create a default credential for the test user
        Agent_Carrier_Credential__c defaultCredential = RI_TestUtility.createAgentCarrierCredential(
            testUser.Id,
            'DEFAULTCARRIER',
            'Default Carrier',
            'CA',
            'Personal Auto',
            'DefaultSubcode'
        );
        defaultCredential.Is_Default__c = true;
        insert defaultCredential;

        // Test with only carrier codes (should return default credential)
        RI_EnigmaRequestPayload requestPayload = new RI_EnigmaRequestPayload();
        requestPayload.agentId = testUser.Id;
        requestPayload.carrierCodes = new List<String>{ 'DEFAULTCARRIER' };
        // No states or policy types specified

        Test.startTest();
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getThirdPartyCredentials(
            requestPayload
        );
        Test.stopTest();

        System.assertNotEquals(null, credentials, 'Should return credentials list');
        System.assertEquals(1, credentials.size(), 'Should return default credential when no state/product specified');
        System.assertEquals(true, credentials[0].Is_Default__c, 'Returned credential should be default');
        System.assertEquals('DEFAULTCARRIER', credentials[0].Carrier_Code__c, 'Carrier code should match');
    }

    @isTest
    static void testGetThirdPartyCredentialsWithStateProductOrDefault() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        // Create a default credential for the test user
        Agent_Carrier_Credential__c defaultCredential = RI_TestUtility.createAgentCarrierCredential(
            testUser.Id,
            'DEFAULTCARRIER2',
            'Default Carrier 2',
            'NY',
            'Personal Auto',
            'DefaultSubcode2'
        );
        defaultCredential.Is_Default__c = true;
        insert defaultCredential;

        // Create a credential that matches the specific state/product criteria
        Agent_Carrier_Credential__c specificCredential = RI_TestUtility.createAgentCarrierCredential(
            testUser.Id,
            'SPECIFICCARRIER',
            'Specific Carrier',
            'GA',
            'Homeowners',
            'SpecificSubcode'
        );
        insert specificCredential;

        // Test with specific state/product criteria (should return only matching credentials, not defaults)
        RI_EnigmaRequestPayload requestPayload = new RI_EnigmaRequestPayload();
        requestPayload.agentId = testUser.Id;
        requestPayload.carrierCodes = new List<String>{ 'SPECIFICCARRIER', 'DEFAULTCARRIER2' };
        requestPayload.states = new List<String>{ 'GA' };
        requestPayload.policyTypes = new List<String>{ 'Homeowners' };

        Test.startTest();
        List<Agent_Carrier_Credential__c> credentials = RI_AgentCarrierCredentialRepo.getThirdPartyCredentials(
            requestPayload
        );
        Test.stopTest();

        System.assertNotEquals(null, credentials, 'Should return credentials list');
        System.assertEquals(
            1,
            credentials.size(),
            'Should return only the credential matching specific state/product criteria'
        );

        // Should return only the specific match (GA Homeowners), not the default credential
        Agent_Carrier_Credential__c returnedCred = credentials[0];
        System.assertEquals('GA', returnedCred.State__c, 'Should return credential with GA state');
        System.assertEquals(
            'Homeowners',
            returnedCred.Policy_Type__c,
            'Should return credential with Homeowners policy type'
        );
        System.assertEquals(
            'SPECIFICCARRIER',
            returnedCred.Carrier_Code__c,
            'Should return credential with SPECIFICCARRIER carrier code'
        );
        System.assertEquals(
            false,
            returnedCred.Is_Default__c,
            'Should not return default credential when specific criteria provided'
        );
    }
}
