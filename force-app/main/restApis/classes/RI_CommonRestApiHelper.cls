public with sharing class RI_CommonRestApiHelper {
    
    public static final List<String> EMPTY_VALUE_TYPES = new List<String>{'NOT_BLANK', 'NOT_NULL', 'NOT_EMPTY'};

    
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
        if (String.isEmpty(condition.field)) {
            return null; // Skip if field is empty
        }
        
        String fieldName = String.escapeSingleQuotes(condition.field);
        
        // Handle empty value types
        if (!EMPTY_VALUE_TYPES.contains(condition.type?.toUpperCase()) && String.isEmpty(condition.value)) {
            return null; // Skip if the value is empty
        }
        
        String value = !EMPTY_VALUE_TYPES.contains(condition.type?.toUpperCase()) ? String.escapeSingleQuotes(condition.value) : null;
        
        // Use a map to handle condition types
        Map<String, String> conditionMap = new Map<String, String>{
            'LIKE' => fieldName + ' LIKE \'%' + value + '%\'',
            'EQUAL' => (condition.valueType == 'BOOLEAN' || condition.valueType == 'NUMBER') ? 
                        fieldName + ' = ' + value : 
                        fieldName + ' = \'' + value + '\'',
            'GREATER_THAN' => fieldName + ' > ' + value,
            'LESS_THAN' => fieldName + ' < ' + value,
            'GREATER_EQUAL' => fieldName + ' >= ' + value,
            'LESS_EQUAL' => fieldName + ' <= ' + value,
            'NOT_EQUAL' => fieldName + ' != \'' + value + '\'',
            'NOT_EMPTY' => fieldName + ' != \'\'',
            'NOT_NULL' => fieldName + ' != null',
            'NOT_BLANK' => fieldName + ' != \'\' AND ' + fieldName + ' != null'
        };
        
        // Return the condition if it exists in the map, otherwise return a default condition
        return conditionMap.get(condition.type?.toUpperCase()) != null ? conditionMap.get(condition.type?.toUpperCase()) : fieldName + ' = \'' + value + '\'';
    }
    
    public class QueryBuilderException extends Exception {}

}