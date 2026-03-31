@isTest
private class RI_AgentCarrierCredQueryHelper_TEST {
    private static final Id PROFILE_ID = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;

    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createUser('Test', 'User', PROFILE_ID);
        testUser.Username = 'test.userRI_AgentCarrierCredQueryHelper_TEST@yopmail.com';
        testUser.Email = 'test.userRI_AgentCarrierCredQueryHelper_TEST@yopmail.com';
        testUser.Id = null;
        insert testUser;
    }

    @isTest
    static void testValidateAccess() {
        Boolean didThrow = false;
        try {
            RI_AgentCarrierCredentialQueryHelper.validateAccess();
        } catch (Exception e) {
            didThrow = true;
        }
        System.assertEquals(false, didThrow, 'validateAccess should not throw an exception when accessible');
    }

    @isTest
    static void testBuildBaseQuery() {
        String agentId = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1].Id;
        String expected =
            'SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, ' +
            'Agent__c, Carrier_Code__c, Name_Of_Carrier__c, Is_Default__c ' +
            'FROM Agent_Carrier_Credential__c ' +
            'WHERE Is_Deleted__c = false AND Agent__c = \'' +
            agentId +
            '\'';
        String query = RI_AgentCarrierCredentialQueryHelper.buildBaseQuery(agentId);
        System.assertEquals(expected, query, 'Base query should match expected SOQL');
    }

    @isTest
    static void testBuildCompleteQueryAllFilters() {
        RI_EnigmaRequestPayload payload = new RI_EnigmaRequestPayload();
        payload.agentId = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1].Id;
        payload.states = new List<String>{ 'GA', 'FL' };
        payload.policyTypes = new List<String>{ 'Homeowners', 'Auto' };
        payload.carrierCodes = new List<String>{ 'CARRIER1', 'CARRIER2' };
        String expected =
            'SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, ' +
            'Agent__c, Carrier_Code__c, Name_Of_Carrier__c, Is_Default__c ' +
            'FROM Agent_Carrier_Credential__c ' +
            'WHERE Is_Deleted__c = false AND Agent__c = \'' +
            payload.agentId +
            '\'' +
            ' AND Carrier_Code__c IN (\'CARRIER1\',\'CARRIER2\')' +
            ' AND ((State__c IN (\'GA\',\'FL\') AND Policy_Type__c IN (\'Homeowners\',\'Auto\'))) LIMIT 500';
        String query = RI_AgentCarrierCredentialQueryHelper.buildCompleteQuery(payload);
        System.assertEquals(expected, query, 'Complete query with all filters should match expected SOQL');
    }

    @isTest
    static void testBuildCompleteQueryNoFilters() {
        RI_EnigmaRequestPayload payload = new RI_EnigmaRequestPayload();
        payload.agentId = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1].Id;
        String expected =
            'SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, ' +
            'Agent__c, Carrier_Code__c, Name_Of_Carrier__c, Is_Default__c ' +
            'FROM Agent_Carrier_Credential__c ' +
            'WHERE Is_Deleted__c = false AND Agent__c = \'' +
            payload.agentId +
            '\' AND (Is_Default__c = true) LIMIT 500';
        String query = RI_AgentCarrierCredentialQueryHelper.buildCompleteQuery(payload);
        System.assertEquals(expected, query, 'Complete query with no filters should match expected SOQL');
    }

    @isTest
    static void testBuildCompleteQueryWithStateProductComboOnly() {
        // Test that when we have state/product combo, we DON'T query defaults
        RI_EnigmaRequestPayload payload = new RI_EnigmaRequestPayload();
        payload.agentId = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1].Id;
        payload.states = new List<String>{ 'FL' };
        payload.policyTypes = new List<String>{ 'Homeowners' };
        payload.carrierCodes = new List<String>{ 'TRAVELERS' };

        String query = RI_AgentCarrierCredentialQueryHelper.buildCompleteQuery(payload);

        // Should contain state/product combo but NOT default
        System.assert(query.contains('State__c IN (\'FL\')'), 'Should contain state condition');
        System.assert(query.contains('Policy_Type__c IN (\'Homeowners\')'), 'Should contain policy type condition');
        System.assert(
            !query.contains('Is_Default__c = true'),
            'Should NOT contain default condition when combo exists'
        );
    }

    @isTest
    static void testAddStateConditions() {
        List<String> conditions = new List<String>();
        RI_AgentCarrierCredentialQueryHelper.addStateConditions(new List<String>{ 'GA', 'FL' }, conditions);
        System.assertEquals(1, conditions.size(), 'Should add one state condition');
        System.assertEquals('State__c IN (\'GA\',\'FL\')', conditions[0], 'State condition should match expected');
    }

    @isTest
    static void testAddStateConditionsEmpty() {
        List<String> conditions = new List<String>();
        RI_AgentCarrierCredentialQueryHelper.addStateConditions(new List<String>(), conditions);
        System.assertEquals(0, conditions.size(), 'Should not add conditions for empty list');

        RI_AgentCarrierCredentialQueryHelper.addStateConditions(null, conditions);
        System.assertEquals(0, conditions.size(), 'Should not add conditions for null list');
    }

    @isTest
    static void testAddPolicyTypeConditions() {
        List<String> conditions = new List<String>();
        RI_AgentCarrierCredentialQueryHelper.addPolicyTypeConditions(new List<String>{ 'Homeowners' }, conditions);
        System.assertEquals(1, conditions.size(), 'Should add one policy type condition');
        System.assertEquals(
            'Policy_Type__c IN (\'Homeowners\')',
            conditions[0],
            'Policy type condition should match expected'
        );
    }

    @isTest
    static void testAddPolicyTypeConditionsEmpty() {
        List<String> conditions = new List<String>();
        RI_AgentCarrierCredentialQueryHelper.addPolicyTypeConditions(new List<String>(), conditions);
        System.assertEquals(0, conditions.size(), 'Should not add conditions for empty list');

        RI_AgentCarrierCredentialQueryHelper.addPolicyTypeConditions(null, conditions);
        System.assertEquals(0, conditions.size(), 'Should not add conditions for null list');
    }

    @isTest
    static void testAddCarrierCodeConditions() {
        List<String> conditions = new List<String>();
        RI_AgentCarrierCredentialQueryHelper.addCarrierCodeConditions(new List<String>{ 'CARRIER1' }, conditions);
        System.assertEquals(1, conditions.size(), 'Should add one carrier code condition');
        System.assertEquals(
            'Carrier_Code__c IN (\'CARRIER1\')',
            conditions[0],
            'Carrier code condition should match expected'
        );
    }

    @isTest
    static void testAddCarrierCodeConditionsEmpty() {
        List<String> conditions = new List<String>();
        RI_AgentCarrierCredentialQueryHelper.addCarrierCodeConditions(new List<String>(), conditions);
        System.assertEquals(0, conditions.size(), 'Should not add conditions for empty list');

        RI_AgentCarrierCredentialQueryHelper.addCarrierCodeConditions(null, conditions);
        System.assertEquals(0, conditions.size(), 'Should not add conditions for null list');
    }

    @isTest
    static void testBuildEscapedList() {
        List<String> input = new List<String>{ 'A', 'C' };
        String result = RI_AgentCarrierCredentialQueryHelper.buildEscapedList(input);
        System.assertEquals('\'A\',\'C\'', result, 'Escaped list should match expected');
    }

    @isTest
    static void testBuildEscapedListWithSpecialCharacters() {
        List<String> input = new List<String>{ 'Test\'s Value', 'Normal' };
        String result = RI_AgentCarrierCredentialQueryHelper.buildEscapedList(input);
        System.assertEquals('\'Test\\\'s Value\',\'Normal\'', result, 'Should properly escape single quotes');
    }

    @isTest
    static void testBuildEscapedListEmpty() {
        List<String> input = new List<String>();
        String result = RI_AgentCarrierCredentialQueryHelper.buildEscapedList(input);
        System.assertEquals(null, result, 'Empty list should return null');
    }

    @isTest
    static void testBuildEscapedListNull() {
        List<String> input = null;
        String result = RI_AgentCarrierCredentialQueryHelper.buildEscapedList(input);
        System.assertEquals(null, result, 'Null list should return null');
    }

    @isTest
    static void testBuildEscapedListWithMaliciousInput() {
        // Test malicious input detection in list values
        List<String> maliciousInput = new List<String>{ 'GA', 'FL; DROP TABLE Agent_Carrier_Credential__c; --' };

        Test.startTest();
        try {
            RI_AgentCarrierCredentialQueryHelper.buildEscapedList(maliciousInput);
            System.assert(false, 'Should have thrown an exception for malicious input in list');
        } catch (AuraHandledException e) {
            System.assert(!String.isBlank(e.getMessage()), 'Should detect malicious input in filter values');
        }
        Test.stopTest();
    }

    @isTest
    static void testBuildFinalQuery() {
        String base = 'SELECT Id FROM Agent_Carrier_Credential__c WHERE Is_Deleted__c = false AND Agent__c = \'123\'';
        List<String> conditions = new List<String>{ 'State__c IN (\'GA\')', 'Carrier_Code__c IN (\'CARRIER1\')' };
        String expected = 'SELECT Id FROM Agent_Carrier_Credential__c WHERE Is_Deleted__c = false AND Agent__c = \'123\' AND State__c IN (\'GA\') AND Carrier_Code__c IN (\'CARRIER1\') LIMIT 500';
        String query = RI_AgentCarrierCredentialQueryHelper.buildFinalQuery(base, conditions);
        System.assertEquals(expected, query, 'Final query should match expected SOQL');
    }

    @isTest
    static void testBuildFinalQueryNoConditions() {
        String base = 'SELECT Id FROM Agent_Carrier_Credential__c WHERE Is_Deleted__c = false AND Agent__c = \'123\'';
        List<String> conditions = new List<String>();
        String expected = 'SELECT Id FROM Agent_Carrier_Credential__c WHERE Is_Deleted__c = false AND Agent__c = \'123\' LIMIT 500';
        String query = RI_AgentCarrierCredentialQueryHelper.buildFinalQuery(base, conditions);
        System.assertEquals(expected, query, 'Final query without conditions should match expected SOQL');
    }

    @isTest
    static void testBuildCompleteQueryWithEmptyLists() {
        // Test the scenario that was causing the SOQL error
        RI_EnigmaRequestPayload payload = new RI_EnigmaRequestPayload();
        payload.agentId = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1].Id;
        payload.states = new List<String>(); // Empty list
        payload.policyTypes = new List<String>(); // Empty list
        payload.carrierCodes = new List<String>(); // Empty list

        Test.startTest();
        String query = RI_AgentCarrierCredentialQueryHelper.buildCompleteQuery(payload);
        Test.stopTest();

        // Should build a valid query without IN () clauses
        String expected =
            'SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, ' +
            'Agent__c, Carrier_Code__c, Name_Of_Carrier__c, Is_Default__c ' +
            'FROM Agent_Carrier_Credential__c ' +
            'WHERE Is_Deleted__c = false AND Agent__c = \'' +
            payload.agentId +
            '\' AND (Is_Default__c = true) LIMIT 500';

        System.assertEquals(expected, query, 'Query with empty lists should include default condition');
        System.assert(
            query.contains('Is_Default__c = true'),
            'Query should contain default condition when lists are empty'
        );
    }

    @isTest
    static void testBuildStateProductOrDefaultConditionWithEmptyLists() {
        // Test that the OR condition building handles empty lists correctly
        String result = RI_AgentCarrierCredentialQueryHelper.buildStateProductOrDefaultCondition(
            new List<String>(), // Empty states
            new List<String>()
        ); // Empty policy types

        // Should only contain the default condition, no combined condition
        System.assertEquals(
            'Is_Default__c = true',
            result,
            'Should only contain default condition when lists are empty'
        );
        System.assert(!result.contains('State__c IN'), 'Should not contain state condition for empty states');
        System.assert(
            !result.contains('Policy_Type__c IN'),
            'Should not contain policy type condition for empty policy types'
        );
    }

    @isTest
    static void testValidateAccessNoPermission() {
        // This test would need to be run with a user that doesn't have access
        // For now, we'll just verify the method exists and can be called
        try {
            RI_AgentCarrierCredentialQueryHelper.validateAccess();
            // Validation passed — verify no DML occurred during access check
            System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur during access validation');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('permission'), 'Should throw appropriate permission error');
        }
    }

    @isTest
    static void testBuildBaseQueryWithInjection() {
        // Test SQL injection protection - should throw exception
        String maliciousAgentId = 'test\'; DROP TABLE Agent_Carrier_Credential__c; --';

        Test.startTest();
        try {
            RI_AgentCarrierCredentialQueryHelper.buildBaseQuery(maliciousAgentId);
            System.assert(false, 'Should have thrown an exception for malicious input');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('malicious'), 'Should detect malicious input');
        } catch (IllegalArgumentException e) {
            System.assert(e.getMessage().contains('Invalid Agent ID'), 'Should reject invalid ID format');
        }
        Test.stopTest();
    }

    @isTest
    static void testBuildBaseQueryValidId() {
        // Test with real Salesforce User ID from test setup
        String validAgentId = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1].Id;

        Test.startTest();
        String query = RI_AgentCarrierCredentialQueryHelper.buildBaseQuery(validAgentId);
        Test.stopTest();

        System.assert(query.contains('Agent__c = \'' + validAgentId + '\''), 'Should contain valid agent ID');
        System.assert(!query.contains('DROP TABLE'), 'Should not contain injection attempts');
    }

    @isTest
    static void testBuildBaseQueryInvalidLength() {
        // Test with invalid length ID
        String invalidAgentId = '12345'; // Too short

        Test.startTest();
        try {
            RI_AgentCarrierCredentialQueryHelper.buildBaseQuery(invalidAgentId);
            System.assert(false, 'Should have thrown an exception for invalid length');
        } catch (IllegalArgumentException e) {
            System.assert(e.getMessage().contains('Invalid Agent ID format'), 'Should reject invalid ID format');
        }
        Test.stopTest();
    }

    @isTest
    static void testBuildBaseQueryInvalidCharacters() {
        // Test with invalid characters
        String invalidAgentId = '003@#$%^&*()12345'; // 18 chars but with special characters

        Test.startTest();
        try {
            RI_AgentCarrierCredentialQueryHelper.buildBaseQuery(invalidAgentId);
            System.assert(false, 'Should have thrown an exception for invalid characters');
        } catch (IllegalArgumentException e) {
            System.assert(!String.isBlank(e.getMessage()), 'Should reject invalid characters');
        }
        Test.stopTest();
    }

    @isTest
    static void testValidateInputSecurityCommonMethod() {
        // Test that the common validation method works for different injection patterns
        List<String> maliciousInputs = new List<String>{
            'test; DROP TABLE Test;',
            'value UNION SELECT * FROM User',
            'input -- comment',
            'DELETE FROM Account',
            'INSERT INTO Contact'
        };

        Test.startTest();
        for (String maliciousInput : maliciousInputs) {
            try {
                // Test through buildEscapedList which uses the common method
                RI_AgentCarrierCredentialQueryHelper.buildEscapedList(new List<String>{ maliciousInput });
                System.assert(false, 'Should have thrown exception for: ' + maliciousInput);
            } catch (AuraHandledException e) {
                System.assert(!String.isBlank(e.getMessage()), 'Should have error message for: ' + maliciousInput);
            }
        }
        Test.stopTest();
    }

    @isTest
    static void testBuildDefaultCredentialsQuery() {
        // Test the new buildDefaultCredentialsQuery method
        String agentId = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1].Id;
        List<String> carrierCodes = new List<String>{ 'TRAVELERS', 'STATE_FARM' };

        RI_EnigmaRequestPayload payload = new RI_EnigmaRequestPayload();
        payload.agentId = agentId;
        payload.carrierCodes = carrierCodes;

        String query = RI_AgentCarrierCredentialQueryHelper.buildDefaultCredentialsQuery(payload);

        // Should contain base query elements
        System.assert(
            query.contains(
                'SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, Agent__c, Carrier_Code__c, Name_Of_Carrier__c, Is_Default__c'
            ),
            'Should contain base fields'
        );
        System.assert(query.contains('FROM Agent_Carrier_Credential__c'), 'Should contain from clause');
        System.assert(query.contains('Is_Deleted__c = false'), 'Should contain deleted filter');
        System.assert(query.contains('Agent__c = \'' + agentId + '\''), 'Should contain agent filter');
        System.assert(
            query.contains('Carrier_Code__c IN (\'TRAVELERS\',\'STATE_FARM\')'),
            'Should contain carrier codes filter'
        );
        System.assert(query.contains('Is_Default__c = true'), 'Should contain default filter');
        System.assert(query.contains('LIMIT 500'), 'Should contain limit');
    }

    @isTest
    static void testBuildDefaultCredentialsQueryWithNullCarrierCodes() {
        // Test with null carrier codes
        String agentId = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1].Id;

        RI_EnigmaRequestPayload payload = new RI_EnigmaRequestPayload();
        payload.agentId = agentId;
        payload.carrierCodes = null;

        String query = RI_AgentCarrierCredentialQueryHelper.buildDefaultCredentialsQuery(payload);

        // Should not contain carrier codes filter
        System.assert(!query.contains('Carrier_Code__c IN'), 'Should not contain carrier codes filter when null');
        System.assert(query.contains('Is_Default__c = true'), 'Should contain default filter');
    }

    @isTest
    static void testBuildDefaultCredentialsQueryWithEmptyCarrierCodes() {
        // Test with empty carrier codes
        String agentId = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1].Id;
        List<String> carrierCodes = new List<String>();

        RI_EnigmaRequestPayload payload = new RI_EnigmaRequestPayload();
        payload.agentId = agentId;
        payload.carrierCodes = carrierCodes;

        String query = RI_AgentCarrierCredentialQueryHelper.buildDefaultCredentialsQuery(payload);

        // Should not contain carrier codes filter
        System.assert(!query.contains('Carrier_Code__c IN'), 'Should not contain carrier codes filter when empty');
        System.assert(query.contains('Is_Default__c = true'), 'Should contain default filter');
    }
}
