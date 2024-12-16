@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ExcessivePublicCount')
@RestResource(urlMapping='/api/v1/query/records/*')
global with sharing class RI_CommonRestResource {
    
    @HttpPost
    global static void getRecordDetails(){
        RestRequest req = RestContext.request;
        String requestBody = req.requestBody.toString();
        
        // Deserialize the request body into QueryDto
        QueryDto queryDto = (QueryDto)JSON.deserialize(requestBody, QueryDto.class);

        QueryResponseDTO result = RI_CommonRestApiHelper.executeQuery(queryDto);
        
		RestContext.response.responseBody = Blob.valueOf(JSON.serialize(result));
        RestContext.response.headers.put('Content-Type', 'application/json');
		RestContext.response.statusCode = 200;
    }
    
    /**
    * Represents a Data Transfer Object (DTO) for querying records in Salesforce.
    */
	global class QueryDto {
        /**
         * The name of the Salesforce object to query.
         * Example: "Task"
         */
        public String sobjectName { get; set; }

        /**
         * The list of conditions to apply in the WHERE clause of the SOQL query.
         * Each condition is represented by a ConditionDto object.
         * Example:
         * [
         *     {
         *         "field": "Policy__r.VRNA__Account__c",
         *         "value": "exampleId",
         *         "type": "EQUAL"
         *     },
         *     {
         *         "field": "RecordType.DeveloperName",
         *         "value": "Service_Request_Task",
         *         "type": "EQUAL"
         *     },
         *     {
         *         "field": "Customer_Initiated__c",
         *         "value": "true",
         *         "type": "EQUAL",
         *         "valueType": "BOOLEAN"
         *     }
         * ]
         */
        public List<ConditionDto> conditions { get; set; }

        /**
         * The list of fields to return in the query response.
         * Example:
         * [
         *     "Id",
         *     "Service_Request_Type__c",
         *     "Status",
         *     "Description",
         *     "ActivityDate",
         *     "Response_to_Insured__c",
         *     "WhatId"
         * ]
         */
        public List<String> returnFields { get; set; }

        /**
         * The maximum number of records to return.
         */
        public Integer limits { get; set; }
        
        // Default constructor
        public QueryDto() {
            this.conditions = new List<ConditionDto>();
            this.returnFields = new List<String>();
        }
        // Parameterized constructor
        public QueryDto(String sobjectName, List<ConditionDto> conditions, List<String> returnFields, Integer limits) {
            this.sobjectName = sobjectName;
            this.conditions = conditions != null ? conditions : new List<ConditionDto>();
            this.returnFields = returnFields != null ? returnFields : new List<String>();
            this.limits = limits;
        }
	}
    

    /**
     * Represents a condition for building SOQL queries.
     */
    global class ConditionDto{
        /**
         * The field to apply the condition on.
         */
        public String field { get; set; }

        /**
         * The value to compare against the field.
         */
        public String value { get; set; }

        /**
         * The data type of the value being compared in the condition.
         * Possible values:
         * - 'BOOLEAN': Indicates that the value is a boolean.
         * - 'NUMBER': Indicates that the value is a number.
         * - Any other string value: Treated as a string for comparison.
         */
        public String valueType { get; set; }

        /**
        * The type of comparison to be made in the WHERE clause.
        * Possible values:
        * - 'LIKE': Used for pattern matching. The value is wrapped with '%' for wildcard matching.
        * - 'EQUAL': Checks for equality. If the valueType is 'BOOLEAN' or 'NUMBER', the value is used directly; otherwise, it is wrapped in quotes.
        * - 'GREATER_THAN': Checks if the field is greater than the value.
        * - 'LESS_THAN': Checks if the field is less than the value.
        * - 'GREATER_EQUAL': Checks if the field is greater than or equal to the value.
        * - 'LESS_EQUAL': Checks if the field is less than or equal to the value.
        * - 'NOT_EQUAL': Checks if the field is not equal to the value, with the value wrapped in quotes.
        * - 'NOT_EMPTY': Checks if the field is not an empty string (i.e., field != '').
        * - 'NOT_NULL': Checks if the field is not null (i.e., field != null).
        * - 'NOT_BLANK': Checks if the field is neither an empty string nor null (i.e., field != '' AND field != null).
        * 
        * Note: The behavior of these comparisons may depend on the implementation of the 
        * RI_CommonRestApiHelper class. Ensure that the conditions are compatible with the 
        * query execution logic defined in that helper. Additionally, conditions with empty values 
        * for types other than 'NOT_BLANK', 'NOT_NULL', and 'NOT_EMPTY' will be skipped during 
        * query construction.
        */
        public String type { get; set; }

        // Default constructor
        public ConditionDto() {
            this.field = null;
            this.value = null;
            this.valueType = null;
            this.type = null;
        }
        
        // Parameterized constructor
        public ConditionDto(String field, String value, String valueType, String type) {
            this.field = field;
            this.value = value;
            this.valueType = valueType;
            this.type = type;
        }
    }

	global class QueryResponseDTO {
        public String message { get; set; }
        public Boolean success { get; set; }
        public Object data { get; set; }
        
        global QueryResponseDTO(String message, Boolean success, Object data) {
            this.message = message;
            this.success = success;
            this.data = data;
        }
	}

}