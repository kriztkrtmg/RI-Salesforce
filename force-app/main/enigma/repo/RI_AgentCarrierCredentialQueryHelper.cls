/**
 * @description       : Helper class for building dynamic SOQL queries for Agent Carrier Credential operations.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 17-07-2025
 **/
public with sharing class RI_AgentCarrierCredentialQueryHelper {

    /**
     * @description Validates access to Agent_Carrier_Credential__c object.
     */
    public static void validateAccess() {
        if (!Agent_Carrier_Credential__c.SObjectType.getDescribe().isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
    }

    /**
     * @description Builds the base SOQL query.
     * @return String The base query string.
     */
    public static String buildBaseQuery(String agentId) {
        return 'SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, ' +
               'Agent__c, Carrier_Code__c, Name_Of_Carrier__c ' +
               'FROM Agent_Carrier_Credential__c ' +
               'WHERE Is_Deleted__c = false AND Agent__c = \'' + String.escapeSingleQuotes(agentId) + '\'';
    }

    /**
     * @description Builds the complete query with all conditions and proper escaping.
     * @param requestPayload The request payload containing filter criteria.
     * @return String The complete query string.
     */
    public static String buildCompleteQuery(RI_EnigmaRequestPayload requestPayload) {
        String query = buildBaseQuery(requestPayload.agentId);
        
        List<String> conditions = new List<String>();
        
        addStateConditions(requestPayload.states, conditions);
        addPolicyTypeConditions(requestPayload.policyTypes, conditions);
        addCarrierCodeConditions(requestPayload.carrierCodes, conditions);
        
        return buildFinalQuery(query, conditions);
    }

    /**
     * @description Adds state filter conditions to the conditions list.
     * @param states List of states to filter by.
     * @param conditions List to add conditions to.
     */
    public static void addStateConditions(List<String> states, List<String> conditions) {
        if (states != null && !states.isEmpty()) {
            String escapedStates = buildEscapedList(states);
            conditions.add('State__c IN (' + escapedStates + ')');
        }
    }

    /**
     * @description Adds policy type filter conditions to the conditions list.
     * @param policyTypes List of policy types to filter by.
     * @param conditions List to add conditions to.
     */
    public static void addPolicyTypeConditions(List<String> policyTypes, List<String> conditions) {
        if (policyTypes != null && !policyTypes.isEmpty()) {
            String escapedPolicyTypes = buildEscapedList(policyTypes);
            conditions.add('Policy_Type__c IN (' + escapedPolicyTypes + ')');
        }
    }

    /**
     * @description Adds carrier code filter conditions to the conditions list.
     * @param carrierCodes List of carrier codes to filter by.
     * @param conditions List to add conditions to.
     */
    public static void addCarrierCodeConditions(List<String> carrierCodes, List<String> conditions) {
        if (carrierCodes != null && !carrierCodes.isEmpty()) {
            String escapedCarrierCodes = buildEscapedList(carrierCodes);
            conditions.add('Carrier_Code__c IN (' + escapedCarrierCodes + ')');
        }
    }

    /**
     * @description Builds an escaped comma-separated list of strings.
     * @param values List of strings to escape and join.
     * @return String Comma-separated escaped values.
     */
    public static String buildEscapedList(List<String> values) {
        List<String> escapedValues = new List<String>();
        for (String value : values) {
            escapedValues.add('\'' + String.escapeSingleQuotes(value) + '\'');
        }
        return String.join(escapedValues, ',');
    }

    /**
     * @description Builds the final query with conditions and limit.
     * @param baseQuery The base query string.
     * @param conditions List of filter conditions.
     * @return String The final query string.
     */
    public static String buildFinalQuery(String baseQuery, List<String> conditions) {
        String query = baseQuery;
        if (!conditions.isEmpty()) {
            query += ' AND ' + String.join(conditions, ' AND ');
        }
        query += ' LIMIT 500';
        return query;
    }
} 