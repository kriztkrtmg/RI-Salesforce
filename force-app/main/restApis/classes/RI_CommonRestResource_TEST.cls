@SuppressWarnings('PMD.MethodNamingConventions')
@isTest
private class RI_CommonRestResource_TEST {

    @isTest
    static void testGetRecordDetails_Successful() {
        // Create test data
        Account testAccount = new Account(
            Name = 'Test Account',
            Phone = '1234567890'
        );
        insert testAccount;

        // Prepare query DTO
        RI_CommonRestResource.QueryDto queryDto = new RI_CommonRestResource.QueryDto();
        queryDto.sobjectName = 'Account';
        queryDto.returnFields = new List<String>{'Id', 'Name', 'Phone'};
        
        // Create conditions
        List<RI_CommonRestResource.ConditionDto> conditions = new List<RI_CommonRestResource.ConditionDto>();
        conditions.add(new RI_CommonRestResource.ConditionDto(
            'Name', 
            'Test Account', 
            'STRING', 
            'EQUAL'
        ));
        queryDto.conditions = conditions;
        queryDto.limits = 10;

        // Prepare REST context
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(queryDto));
        RestContext.request = req;
        RestContext.response = new RestResponse();

        // Execute the method
        Test.startTest();
        RI_CommonRestResource.getRecordDetails();
        Test.stopTest();

        // Assertions
        System.assertEquals(200, RestContext.response.statusCode, 'Response status code should be 200');
        System.assertNotEquals(null, RestContext.response.responseBody, 'Response body should not be null');
        
        // Get response body as string
        String responseBody = RestContext.response.responseBody.toString();
        
        // Parse response manually
        Map<String, Object> responseMap = (Map<String, Object>)JSON.deserializeUntyped(responseBody);
        
        // Verify response structure
        System.assertEquals(true, responseMap.get('success'), 'Query should be successful');
        
        // Check data
        List<Object> dataList = (List<Object>)responseMap.get('data');
        System.assertNotEquals(null, dataList, 'Data should not be null');
        System.assertEquals(1, dataList.size(), 'Should return one record');
        
        // Convert data to map for verification
        Map<String, Object> accountMap = (Map<String, Object>)dataList[0];
        System.assertEquals(testAccount.Name, accountMap.get('Name'), 'Account name should match');
    }

    @isTest
    static void testQueryDto_Constructors() {
        // Test default constructor
        RI_CommonRestResource.QueryDto defaultDto = new RI_CommonRestResource.QueryDto();
        System.assertNotEquals(null, defaultDto.conditions, 'Conditions should be initialized');
        System.assertNotEquals(null, defaultDto.returnFields, 'Return fields should be initialized');

        // Test parameterized constructor
        List<RI_CommonRestResource.ConditionDto> testConditions = new List<RI_CommonRestResource.ConditionDto>{
            new RI_CommonRestResource.ConditionDto('TestField', 'TestValue', null, 'EQUAL')
        };
        List<String> testFields = new List<String>{'Id', 'Name'};
        
        RI_CommonRestResource.QueryDto paramDto = new RI_CommonRestResource.QueryDto(
            'Account', testConditions, testFields, 50
        );
        
        System.assertEquals('Account', paramDto.sobjectName, 'SObject name should match');
        System.assertEquals(testConditions, paramDto.conditions, 'Conditions should match');
        System.assertEquals(testFields, paramDto.returnFields, 'Return fields should match');
        System.assertEquals(50, paramDto.limits, 'Limits should match');
    }
    
    @isTest
    static void testGetRecordDetails_NoResults() {
        // Prepare query DTO with conditions that won't match any records
        RI_CommonRestResource.QueryDto queryDto = new RI_CommonRestResource.QueryDto();
        queryDto.sobjectName = 'Account';
        queryDto.returnFields = new List<String>{'Id', 'Name', 'Phone'};
        
        // Create conditions
        List<RI_CommonRestResource.ConditionDto> conditions = new List<RI_CommonRestResource.ConditionDto>();
        conditions.add(new RI_CommonRestResource.ConditionDto(
            'Name', 
            'Non-Existent Account', 
            'STRING', 
            'EQUAL'
        ));
        queryDto.conditions = conditions;
        queryDto.limits = 10;

        // Prepare REST context
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(queryDto));
        RestContext.request = req;
        RestContext.response = new RestResponse();

        // Execute the method
        Test.startTest();
        RI_CommonRestResource.getRecordDetails();
        Test.stopTest();

        // Get response body as string
        String responseBody = RestContext.response.responseBody.toString();
        
        // Parse response manually
        Map<String, Object> responseMap = (Map<String, Object>)JSON.deserializeUntyped(responseBody);
        
        // Verify response structure
        System.assertEquals(true, responseMap.get('success'), 'Query should be successful');
        
        // Check data is null
        System.assertEquals(null, responseMap.get('data'), 'No data should be returned');
    }

    @isTest
    static void testGetRecordDetails_InvalidSObject() {
        // Prepare query DTO with invalid SObject
        RI_CommonRestResource.QueryDto queryDto = new RI_CommonRestResource.QueryDto();
        queryDto.sobjectName = 'InvalidSObject';
        queryDto.returnFields = new List<String>{'Id', 'Name'};

        // Prepare REST context
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(queryDto));
        RestContext.request = req;
        RestContext.response = new RestResponse();

        // Execute the method
        Test.startTest();
        RI_CommonRestResource.getRecordDetails();
        Test.stopTest();

        // Get response body as string
        String responseBody = RestContext.response.responseBody.toString();
        
        // Parse response manually
        Map<String, Object> responseMap = (Map<String, Object>)JSON.deserializeUntyped(responseBody);
        
        // Verify response structure
        System.assertEquals(false, responseMap.get('success'), 'Query should fail');
        
        // Check data is null
        System.assertEquals(null, responseMap.get('data'), 'No data should be returned');
    }

    @isTest
    static void testConditionDto_Constructors() {
        // Test default constructor
        RI_CommonRestResource.ConditionDto defaultDto = new RI_CommonRestResource.ConditionDto();
        System.assertEquals(null, defaultDto.field, 'Field should be null');
        System.assertEquals(null, defaultDto.value, 'Value should be null');

        // Test parameterized constructor
        RI_CommonRestResource.ConditionDto paramDto = new RI_CommonRestResource.ConditionDto(
            'Status', 'Completed', 'BOOLEAN', 'EQUAL'
        );
        
        System.assertEquals('Status', paramDto.field, 'Field should match');
        System.assertEquals('Completed', paramDto.value, 'Value should match');
        System.assertEquals('BOOLEAN', paramDto.valueType, 'Value type should match');
        System.assertEquals('EQUAL', paramDto.type, 'Condition type should match');
    }
}