public with sharing class RI_CommonRestApiHelper {
    
    public static final List<String> EMPTY_VALUE_TYPES = new List<String>{'NOT_BLANK', 'NOT_NULL', 'NOT_EMPTY'};

    // Static map for condition templates
    private static final Map<String, String> CONDITION_TEMPLATES = new Map<String, String>();
    
    // Static initialization block
    static {
        CONDITION_TEMPLATES.put('LIKE', '{0} LIKE \'%{1}%\'');
        CONDITION_TEMPLATES.put('EQUAL', '{0} = {1}');
        CONDITION_TEMPLATES.put('GREATER_THAN', '{0} > {1}');
        CONDITION_TEMPLATES.put('LESS_THAN', '{0} < {1}');
        CONDITION_TEMPLATES.put('GREATER_EQUAL', '{0} >= {1}');
        CONDITION_TEMPLATES.put('LESS_EQUAL', '{0} <= {1}');
        CONDITION_TEMPLATES.put('NOT_EQUAL', '{0} != {1}');
        CONDITION_TEMPLATES.put('NOT_EMPTY', '{0} != \'\'');
        CONDITION_TEMPLATES.put('NOT_NULL', '{0} != null');
        CONDITION_TEMPLATES.put('NOT_BLANK', '{0} != \'\' AND {0} != null');
    }
    
    public static RI_CommonRestResource.QueryResponseDTO executeQuery(RI_CommonRestResource.QueryDto queryDto) {
        try {
            String soqlQuery = buildQuery(queryDto);
            List<SObject> results = Database.query(soqlQuery);
            
            return new RI_CommonRestResource.QueryResponseDTO(
                'Query executed successfully', 
                true, 
                !results.isEmpty() ? results : null
            );
        } catch(Exception e) {
            return new RI_CommonRestResource.QueryResponseDTO(
                'Error executing query: ' + e.getMessage(), 
                false, 
                null
            );

        }
    }
    
    private static String buildQuery(RI_CommonRestResource.QueryDto queryDto) {
        if(String.isEmpty(queryDto.sobjectName)) {
            throw new QueryBuilderException('SObject name cannot be empty');
        }
        
        if(queryDto.returnFields == null || queryDto.returnFields.isEmpty()) {
            queryDto.returnFields = new List<String>{'Id', 'Name'};
        }
        
        // Build SELECT clause
        String selectClause = 'SELECT ' + String.join(queryDto.returnFields, ', ');
        
        // Build FROM clause
        String fromClause = ' FROM ' + String.escapeSingleQuotes(queryDto.sobjectName);
        
        // Build WHERE clause
        String whereClause = buildWhereClause(queryDto.conditions);
        
        // Add LIMIT clause if specified
        String limitClause = queryDto.limits != null ? ' LIMIT ' + queryDto.limits : '';
        
        // Combine all clauses
        System.debug('final Query :'+ selectClause + fromClause + whereClause + limitClause);
        return selectClause + fromClause + whereClause + limitClause;
    }
    
    private static String buildWhereClause(List<RI_CommonRestResource.ConditionDto> conditions) {
        if (conditions == null || conditions.isEmpty()) {
            return '';
        }
        
        List<String> whereConditions = new List<String>();
        
        for (RI_CommonRestResource.ConditionDto condition : conditions) {
            String whereCondition = createWhereCondition(condition);
            if (whereCondition != null) {
                whereConditions.add(whereCondition);
            }
        }
        
        return whereConditions.isEmpty() ? '' : ' WHERE ' + String.join(whereConditions, ' AND ');
    }

    private static String createWhereCondition(RI_CommonRestResource.ConditionDto condition) {
        // Early returns for invalid conditions
        if (String.isEmpty(condition.field)) {
            return null; // Skip if field is empty
        }
        
        String fieldName = String.escapeSingleQuotes(condition.field);
        String conditionType = condition.type?.toUpperCase();

        // Handle empty value types
        if (!EMPTY_VALUE_TYPES.contains(conditionType) && String.isEmpty(condition.value)) {
            return null; // Skip if the value is empty
        }
        
        String value = !EMPTY_VALUE_TYPES.contains(condition.type?.toUpperCase()) 
            ? String.escapeSingleQuotes(condition.value) 
            : null;
        
        // Get the template for the condition type
        String template = CONDITION_TEMPLATES.get(conditionType);

        // If no template exists, use default EQUAL condition
        if (template == null) {
            String formattedValue = formatValue(value, condition.valueType);
            return String.format(CONDITION_TEMPLATES.get('EQUAL'), 
                new List<Object>{fieldName, formattedValue});
        }

        // Special handling for conditions that don't need value parameter
        if (EMPTY_VALUE_TYPES.contains(conditionType)) {
            return template.replace('{0}', fieldName);
        }
        
        // Sepecial handling for LIKE
        if ('LIKE' == conditionType) {
            return template
                .replace('{0}', fieldName)
                .replace('{1}', value);
        }

        // Format the condition using the template
        String formattedValue = formatValue(value, condition.valueType);
        return String.format(template, new List<Object>{fieldName, formattedValue});
    }
    
    public static String formatValue(String value, String valueType) {
        if (valueType == 'BOOLEAN' || valueType == 'NUMBER') {
            return value;
        }
        return '\'' + value + '\''; // This handles adding quotes for string values
    }

    public class QueryBuilderException extends Exception {}

}