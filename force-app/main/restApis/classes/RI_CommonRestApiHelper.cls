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
        if(conditions == null || conditions.isEmpty()) {
            return '';
        }
        
        List<String> whereConditions = new List<String>();
        
        for(RI_CommonRestResource.ConditionDto condition : conditions) {
            
            String fieldName;
            String value;
            
            
            if(String.isEmpty(condition.field)) {
                continue;
            }else{
                fieldName = String.escapeSingleQuotes(condition.field);
            }
            
            if (!EMPTY_VALUE_TYPES.contains(condition.type?.toUpperCase()) && String.isEmpty(condition.value)) {
                continue; // Skip this condition if the value is empty
            } else if (!EMPTY_VALUE_TYPES.contains(condition.type?.toUpperCase())){
                value = String.escapeSingleQuotes(condition.value);
            }
            
            
            String whereCondition;
            switch on condition.type?.toUpperCase() {
                when 'LIKE' {
                    whereCondition = fieldName + ' LIKE \'%' + value + '%\'';
                }
                when 'EQUAL' {
                    if (condition.valueType == 'BOOLEAN' || condition.valueType == 'NUMBER') {
        				whereCondition = fieldName + ' = ' + value;
                    } else {
                        whereCondition = fieldName + ' = \'' + value + '\''; // Quotes for string
                    }
                }
                when 'GREATER_THAN' {
                    whereCondition = fieldName + ' > ' + value;
                }
                when 'LESS_THAN' {
                    whereCondition = fieldName + ' < ' + value;
                }
                when 'GREATER_EQUAL' {
                    whereCondition = fieldName + ' >= ' + value;
                }
                when 'LESS_EQUAL' {
                    whereCondition = fieldName + ' <= ' + value;
                }
                when 'NOT_EQUAL' {
                    whereCondition = fieldName + ' != \'' + value + '\'';
                }
                when 'NOT_EMPTY' {
                    whereCondition = fieldName + ' != \'\''; // Check for not empty string
                }
                when 'NOT_NULL' {
                    whereCondition = fieldName + ' != null'; // Check for not null
                }
                when 'NOT_BLANK' {
                    whereCondition = fieldName + ' != \'\' AND ' + fieldName + ' != null'; // Check for not empty and not null
                }
                when else {
                    whereCondition = fieldName + ' = \'' + value + '\'';
                }
            }
            
            whereConditions.add(whereCondition);
        }
        
        return whereConditions.isEmpty() ? '' : ' WHERE ' + String.join(whereConditions, ' AND ');
    }
    
    public class QueryBuilderException extends Exception {}

}