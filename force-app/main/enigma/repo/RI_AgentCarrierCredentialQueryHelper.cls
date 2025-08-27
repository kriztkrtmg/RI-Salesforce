/**
 * @description       : Helper class for building dynamic SOQL queries for Agent Carrier Credential operations.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 17-07-2025
 **/
public with sharing class RI_AgentCarrierCredentialQueryHelper {
    private static final Set<String> MALICIOUS_PATTERNS = new Set<String>{
        'drop table',
        'delete from',
        'insert into',
        'update ',
        'union select',
        '--',
        ';'
    };

    private static final String BASE_FIELDS =
        'Id, Username__c, Password__c, State__c, Policy_Type__c, Sub_Code__c, ' +
        'Agent__c, Carrier_Code__c, Name_Of_Carrier__c, Is_Default__c';

    private static final String BASE_WHERE = 'Is_Deleted__c = false';

    private static final Integer MAX_QUERY_LIMIT = 500;

    /**
     * @description Validates access to Agent_Carrier_Credential__c object.
     */
    public static void validateAccess() {
        if (!Schema.sObjectType.Agent_Carrier_Credential__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Agent Carrier Credential records.');
        }
    }

    /**
     * @description Validates input for common SQL injection patterns.
     * @param inputValue The input value to validate.
     * @param context Context description for error messages.
     */
    private static void validateInputSecurity(String inputValue, String context) {
        if (!String.isBlank(inputValue)) {
            String lowerInput = inputValue.toLowerCase();
            for (String pattern : MALICIOUS_PATTERNS) {
                if (lowerInput.contains(pattern)) {
                    throw new AuraHandledException('Potentially malicious input detected in ' + context);
                }
            }
        }
    }

    /**
     * @description Validates agent ID format and security.
     * @param agentId The ID of the agent to validate.
     */
    private static void validateAgentId(String agentId) {
        if (String.isBlank(agentId) || !isValidSalesforceId(agentId)) {
            throw new IllegalArgumentException('Invalid Agent ID format');
        }

        validateInputSecurity(agentId, 'Agent ID');
    }

    /**
     * @description Checks if the provided ID is a valid Salesforce ID format.
     * @param id The ID to validate.
     * @return Boolean True if valid, false otherwise.
     */
    private static Boolean isValidSalesforceId(String id) {
        return id.length() == 15 || id.length() == 18;
    }

    /**
     * @description Builds the base SOQL query.
     * @param agentId The ID of the agent to query.
     * @return String The base query string.
     */
    public static String buildBaseQuery(String agentId) {
        validateAgentId(agentId);
        
        return 'SELECT ' + BASE_FIELDS + ' FROM Agent_Carrier_Credential__c WHERE ' + BASE_WHERE + ' AND Agent__c = \'' + String.escapeSingleQuotes(agentId) + '\'';
    }

    /**
     * @description Builds the complete query with all conditions and proper escaping.
     * @param requestPayload The request payload containing filter criteria.
     * @return String The complete query string.
     */
    public static String buildCompleteQuery(RI_EnigmaRequestPayload requestPayload) {
        String query = buildBaseQuery(requestPayload.agentId);
        List<String> conditions = buildFilterConditions(requestPayload);

        return buildFinalQuery(query, conditions);
    }

    /**
     * @description Builds all filter conditions from the request payload.
     * @param requestPayload The request payload containing filter criteria.
     * @return List<String> List of filter conditions.
     */
    private static List<String> buildFilterConditions(RI_EnigmaRequestPayload requestPayload) {
        List<String> conditions = new List<String>();

        addCarrierCodeConditions(requestPayload.carrierCodes, conditions);

        String stateProductCondition = buildStateProductOrDefaultCondition(
            requestPayload.states,
            requestPayload.policyTypes
        );
        if (String.isNotBlank(stateProductCondition)) {
            conditions.add('(' + stateProductCondition + ')');
        }

        return conditions;
    }

    /**
     * @description Adds state filter conditions to the conditions list.
     * @param states List of states to filter by.
     * @param conditions List to add conditions to.
     */
    public static void addStateConditions(List<String> states, List<String> conditions) {
        addListCondition(states, conditions, 'State__c');
    }

    /**
     * @description Adds policy type filter conditions to the conditions list.
     * @param policyTypes List of policy types to filter by.
     * @param conditions List to add conditions to.
     */
    public static void addPolicyTypeConditions(List<String> policyTypes, List<String> conditions) {
        addListCondition(policyTypes, conditions, 'Policy_Type__c');
    }

    /**
     * @description Adds carrier code filter conditions to the conditions list.
     * @param carrierCodes List of carrier codes to filter by.
     * @param conditions List to add conditions to.
     */
    public static void addCarrierCodeConditions(List<String> carrierCodes, List<String> conditions) {
        addListCondition(carrierCodes, conditions, 'Carrier_Code__c');
    }

    /**
     * @description Generic method to add list-based filter conditions.
     * @param values List of values to filter by.
     * @param conditions List to add conditions to.
     * @param fieldName The field name to filter on.
     */
    private static void addListCondition(List<String> values, List<String> conditions, String fieldName) {
        if (!hasValidValues(values)) {
            return;
        }
        
        String escapedValues = buildEscapedList(values);
        if (escapedValues != null) {
            conditions.add(fieldName + ' IN (' + escapedValues + ')');
        }
    }

    /**
     * @description Checks if a list has valid values.
     * @param values List to check.
     * @return Boolean True if list has valid values, false otherwise.
     */
    private static Boolean hasValidValues(List<String> values) {
        return values != null && !values.isEmpty();
    }

    /**
     * @description Builds the OR condition for state/product OR default.
     * @param states List of states to filter by.
     * @param policyTypes List of policy types to filter by.
     * @return String The OR condition string.
     */
    public static String buildStateProductOrDefaultCondition(List<String> states, List<String> policyTypes) {
        if (hasStateAndPolicyTypeValues(states, policyTypes)) {
            return buildCombinedStatePolicyCondition(states, policyTypes);
        }
        
        return 'Is_Default__c = true';
    }

    /**
     * @description Builds a query for default credentials with dynamic agent ID and carrier codes.
     * @param requestPayload The request payload containing filter criteria.
     * @return String The complete default query with agent and carrier filters.
     */
    public static String buildDefaultCredentialsQuery(RI_EnigmaRequestPayload requestPayload) {
        String query = buildBaseQuery(requestPayload.agentId);
        
        if (hasValidValues(requestPayload.carrierCodes)) {
            String escapedCarrierList = buildEscapedList(requestPayload.carrierCodes);
            query += ' AND Carrier_Code__c IN (' + escapedCarrierList + ')';
        }
        query += ' AND Is_Default__c = true';
        query += ' LIMIT ' + MAX_QUERY_LIMIT;
        return query;
    }

    /**
     * @description Checks if both states and policy types have valid values.
     * @param states List of states.
     * @param policyTypes List of policy types.
     * @return Boolean True if both have valid values, false otherwise.
     */
    private static Boolean hasStateAndPolicyTypeValues(List<String> states, List<String> policyTypes) {
        return hasValidValues(states) && hasValidValues(policyTypes);
    }

    /**
     * @description Builds the combined state and policy type condition.
     * @param states List of states.
     * @param policyTypes List of policy types.
     * @return String The combined condition string.
     */
    private static String buildCombinedStatePolicyCondition(List<String> states, List<String> policyTypes) {
        String stateCondition = buildEscapedList(states);
        String policyTypeCondition = buildEscapedList(policyTypes);
        
        if (stateCondition == null || policyTypeCondition == null) {
            return null;
        }
        
        return '(State__c IN (' + stateCondition + ') AND Policy_Type__c IN (' + policyTypeCondition + '))';
    }

    /**
     * @description Builds an escaped comma-separated list of strings.
     * @param values List of strings to escape and join.
     * @return String Comma-separated escaped values.
     */
    public static String buildEscapedList(List<String> values) {
        if (!hasValidValues(values)) {
            return null;
        }

        List<String> escapedValues = buildEscapedValuesList(values);
        return String.join(escapedValues, ',');
    }

    /**
     * @description Builds a list of escaped values.
     * @param values List of strings to escape.
     * @return List<String> List of escaped values.
     */
    private static List<String> buildEscapedValuesList(List<String> values) {
        List<String> escapedValues = new List<String>();
        
        for (String value : values) {
            if (String.isNotBlank(value)) {
                validateInputSecurity(value, 'filter values');
                String escapedValue = String.escapeSingleQuotes(value);
                escapedValues.add('\'' + escapedValue + '\'');
            }
        }
        
        return escapedValues;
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
        
        query += ' LIMIT ' + MAX_QUERY_LIMIT;
        return query;
    }
}
