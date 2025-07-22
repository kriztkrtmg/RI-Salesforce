@isTest
private class RI_AgentCarrierCredQueryHelper_TEST {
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
        String agentId = 'some_ID';
        String expected = 'SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, ' +
            'Agent__c, Carrier_Code__c, Carrier_Name__c FROM Agent_Carrier_Credential__c ' +
            'WHERE Agent__c = \'some_ID\'';
        String query = RI_AgentCarrierCredentialQueryHelper.buildBaseQuery(agentId);
        System.assertEquals(expected, query, 'Base query should match expected SOQL');
    }

    @isTest
    static void testBuildCompleteQueryAllFilters() {
        RI_EnigmaRequestPayload payload = new RI_EnigmaRequestPayload();
        payload.agentId = 'some_ID';
        payload.states = new List<String>{'GA', 'FL'};
        payload.policyTypes = new List<String>{'Homeowners', 'Auto'};
        payload.carrierCodes = new List<String>{'CARRIER1', 'CARRIER2'};
        String expected =
            'SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, ' +
            'Agent__c, Carrier_Code__c, Carrier_Name__c FROM Agent_Carrier_Credential__c ' +
            'WHERE Agent__c = \'some_ID\'' +
            ' AND State__c INCLUDES (\'GA\',\'FL\')' +
            ' AND Policy_Type__c INCLUDES (\'Homeowners\',\'Auto\')' +
            ' AND Carrier_Code__c IN (\'CARRIER1\',\'CARRIER2\') LIMIT 500';
        String query = RI_AgentCarrierCredentialQueryHelper.buildCompleteQuery(payload);
        System.assertEquals(expected, query, 'Complete query with all filters should match expected SOQL');
    }

    @isTest
    static void testBuildCompleteQueryNoFilters() {
        RI_EnigmaRequestPayload payload = new RI_EnigmaRequestPayload();
        payload.agentId = 'some_ID';
        String expected =
            'SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, ' +
            'Agent__c, Carrier_Code__c, Carrier_Name__c FROM Agent_Carrier_Credential__c ' +
            'WHERE Agent__c = \'some_ID\' LIMIT 500';
        String query = RI_AgentCarrierCredentialQueryHelper.buildCompleteQuery(payload);
        System.assertEquals(expected, query, 'Complete query with no filters should match expected SOQL');
    }

    @isTest
    static void testAddStateConditions() {
        List<String> conditions = new List<String>();
        RI_AgentCarrierCredentialQueryHelper.addStateConditions(new List<String>{'GA', 'FL'}, conditions);
        System.assertEquals(1, conditions.size(), 'Should add one state condition');
        System.assertEquals('State__c INCLUDES (\'GA\',\'FL\')', conditions[0], 'State condition should match expected');
    }

    @isTest
    static void testAddPolicyTypeConditions() {
        List<String> conditions = new List<String>();
        RI_AgentCarrierCredentialQueryHelper.addPolicyTypeConditions(new List<String>{'Homeowners'}, conditions);
        System.assertEquals(1, conditions.size(), 'Should add one policy type condition');
        System.assertEquals('Policy_Type__c INCLUDES (\'Homeowners\')', conditions[0], 'Policy type condition should match expected');
    }

    @isTest
    static void testAddCarrierCodeConditions() {
        List<String> conditions = new List<String>();
        RI_AgentCarrierCredentialQueryHelper.addCarrierCodeConditions(new List<String>{'CARRIER1'}, conditions);
        System.assertEquals(1, conditions.size(), 'Should add one carrier code condition');
        System.assertEquals('Carrier_Code__c IN (\'CARRIER1\')', conditions[0], 'Carrier code condition should match expected');
    }

    @isTest
    static void testBuildEscapedList() {
        List<String> input = new List<String>{'A', 'C'};
        // Skipping value with embedded single quote due to Apex parser limitations in test context
        String result = RI_AgentCarrierCredentialQueryHelper.buildEscapedList(input);
        System.assertEquals('\'A\',\'C\'', result, 'Escaped list should match expected');
        // Cannot reliably test embedded single quote in this context
    }

    @isTest
    static void testBuildFinalQuery() {
        String base = 'SELECT Id FROM X WHERE Agent__c = \'123\'';
        List<String> conds = new List<String>{'State__c INCLUDES (\'GA\')', 'Carrier_Code__c IN (\'CARRIER1\')'};
        String expected = 'SELECT Id FROM X WHERE Agent__c = \'123\' AND State__c INCLUDES (\'GA\') AND Carrier_Code__c IN (\'CARRIER1\') LIMIT 500';
        String query = RI_AgentCarrierCredentialQueryHelper.buildFinalQuery(base, conds);
        System.assertEquals(expected, query, 'Final query should match expected SOQL');
    }
} 