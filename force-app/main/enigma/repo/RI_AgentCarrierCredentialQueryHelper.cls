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
        Schema.DescribeSObjectResult describeResult = Agent_Carrier_Credential__c.SObjectType.getDescribe();
        if (!describeResult.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
    }

    /**
     * @description Validates input for common SQL injection patterns.
     * @param inputValue The input value to validate.
     * @param context Context description for error messages.
     */
    private static void validateInputSecurity(String inputValue, String context) {
        if (String.isBlank(inputValue)) {
            return;
        }
        
        String lowerInput = inputValue.toLowerCase();
        Set<String> maliciousPatterns = new Set<String>{
            'drop table', 'delete from', 'insert into', 'update ', 'union select', '--', ';'
        };
        
        for (String pattern : maliciousPatterns) {
            if (lowerInput.contains(pattern)) {
                throw new AuraHandledException('Potentially malicious input detected in ' + context);
            }
        }
    }

    /**
     * @description Builds the base SOQL query.
     * @return String The base query string.
     */
    public static String buildBaseQuery(String agentId) {
        // Validate agentId to prevent injection
        if (String.isBlank(agentId)) {
            throw new IllegalArgumentException('Agent ID cannot be null or empty');
        }
        
        // Additional validation - ensure it's a valid Salesforce ID format
        // Salesforce IDs are either 15 or 18 characters, alphanumeric
        if (agentId.length() != 15 && agentId.length() != 18) {
            throw new IllegalArgumentException('Invalid Agent ID length - must be 15 or 18 characters');
        }
        
        // Check if it contains only valid Salesforce ID characters (alphanumeric)
        if (!Pattern.matches('^[a-zA-Z0-9]+$', agentId)) {
            throw new IllegalArgumentException('Invalid Agent ID format - contains invalid characters');
        }
        
        // Check for common SQL injection patterns
        validateInputSecurity(agentId, 'Agent ID');
        
        return 'SELECT Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, ' +
               'Agent__c, Carrier_Code__c, Name_Of_Carrier__c, Is_Default__c ' +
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
        
        // Add carrier code conditions (always required)
        addCarrierCodeConditions(requestPayload.carrierCodes, conditions);
        
        // Build the OR condition for state/product OR default
        String orCondition = buildStateProductOrDefaultCondition(requestPayload.states, requestPayload.policyTypes);
        if (String.isNotBlank(orCondition)) {
            conditions.add('(' + orCondition + ')');
        }
        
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
     * @description Builds the OR condition for state/product OR default.
     * @param states List of states to filter by.
     * @param policyTypes List of policy types to filter by.
     * @return String The OR condition string.
     */
    public static String buildStateProductOrDefaultCondition(List<String> states, List<String> policyTypes) {
        List<String> orConditions = new List<String>();
        
        // Add default condition
        orConditions.add('Is_Default__c = true');
        
        // Add state and policy type conditions if provided
        if (states != null && !states.isEmpty() && policyTypes != null && !policyTypes.isEmpty()) {
            String stateCondition = buildEscapedList(states);
            String policyTypeCondition = buildEscapedList(policyTypes);
            
            if (String.isNotBlank(stateCondition) && String.isNotBlank(policyTypeCondition)) {
                orConditions.add('(State__c IN (' + stateCondition + ') AND Policy_Type__c IN (' + policyTypeCondition + '))');
            }
        }
        
        return String.join(orConditions, ' OR ');
    }

    /**
     * @description Builds an escaped comma-separated list of strings.
     * @param values List of strings to escape and join.
     * @return String Comma-separated escaped values.
     */
    public static String buildEscapedList(List<String> values) {
        if (values == null || values.isEmpty()) {
            return '';
        }
        
        List<String> escapedValues = new List<String>();
        for (String value : values) {
            if (String.isNotBlank(value)) {
                // Validate for SQL injection patterns before processing
                validateInputSecurity(value, 'filter values');
                
                // Escape for SOQL safety
                String escapedValue = String.escapeSingleQuotes(value);
                escapedValues.add('\'' + escapedValue + '\'');
            }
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