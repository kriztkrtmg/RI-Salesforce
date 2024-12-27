@isTest
private class RI_CommonRestApiHelper_TEST {
    
    // Test data setup method
    @testSetup
    static void setupTestData() {
        // Create test Account records
        List<Account> testAccounts = new List<Account>{
            new Account(Name = 'Test Account 1', AnnualRevenue = 1000),
            new Account(Name = 'Test Account 2', AnnualRevenue = 2000),
            new Account(Name = 'Test Account 3', AnnualRevenue = 3000)
        };
        insert testAccounts;
    }
    
    // Test successful query with default return fields
    @isTest
    static void testExecuteQueryWithDefaultFields() {
        // Prepare query DTO
        RI_CommonRestResource.QueryDto queryDto = new RI_CommonRestResource.QueryDto(
            'Account', 
            null, 
            null, 
            10
        );
        
        // Execute the query
        RI_CommonRestResource.QueryResponseDTO response = RI_CommonRestApiHelper.executeQuery(queryDto);
        
        // Assert results
        System.assert(response.success, 'Query should be successful');
        System.assertNotEquals(null, response.data, 'Results should not be null');
        
        List<Object> resultList = (List<Object>)response.data;

        System.assert(resultList.size() > 0, 'Should return some records');
    }
    
    // Test query with specific conditions
    @isTest
    static void testExecuteQueryWithConditions() {
        // Prepare condition
        List<RI_CommonRestResource.ConditionDto> conditions = new List<RI_CommonRestResource.ConditionDto>{
            new RI_CommonRestResource.ConditionDto('Name', 'Test Account', null, 'LIKE')
        };
        
        // Prepare query DTO
        RI_CommonRestResource.QueryDto queryDto = new RI_CommonRestResource.QueryDto(
            'Account', 
            conditions, 
            new List<String>{'Id', 'Name', 'AnnualRevenue'}, 
            5
        );
        
        // Execute the query
        RI_CommonRestResource.QueryResponseDTO response = RI_CommonRestApiHelper.executeQuery(queryDto);
        
        // Assert results
        System.assert(response.success, 'Query should be successful');
        System.assertNotEquals(null, response.data, 'Results should not be null');
        List<Object> resultList = (List<Object>)response.data;
        System.assert(resultList.size() > 0, 'Should return some records');
    }
    
    // Test query with numeric conditions
    @isTest
    static void testExecuteQueryWithNumericConditions() {
        // Prepare conditions
        List<RI_CommonRestResource.ConditionDto> conditions = new List<RI_CommonRestResource.ConditionDto>{
            new RI_CommonRestResource.ConditionDto('AnnualRevenue', '1500', 'NUMBER', 'GREATER_THAN')
        };
        
        // Prepare query DTO
        RI_CommonRestResource.QueryDto queryDto = new RI_CommonRestResource.QueryDto(
            'Account', 
            conditions, 
            new List<String>{'Id', 'Name', 'AnnualRevenue'}, 
            5
        );
        
        // Execute the query
        RI_CommonRestResource.QueryResponseDTO response = RI_CommonRestApiHelper.executeQuery(queryDto);
        
        // Assert results
        System.assert(response.success, 'Query should be successful');
        System.assertNotEquals(null, response.data, 'Results should not be null');
        List<Object> resultList = (List<Object>)response.data;
        System.assertEquals(2, resultList.size(), 'Should return 2 records');
    }
    
    // Test query with empty SObject name
    @isTest
    static void testExecuteQueryWithEmptySObjectName() {
        // Prepare query DTO with empty SObject name
        RI_CommonRestResource.QueryDto queryDto = new RI_CommonRestResource.QueryDto(
            '', 
            null, 
            null, 
            10
        );
        
        // Execute the query
        RI_CommonRestResource.QueryResponseDTO response = RI_CommonRestApiHelper.executeQuery(queryDto);
        
        // Assert results
        System.assert(!response.success, 'Query should fail');
        System.assertEquals(null, response.data, 'Results should be null');
    }
    
    // Test various condition types
    @isTest
    static void testDifferentConditionTypes() {
        // List of condition types to test
        List<String> conditionTypes = new List<String>{
            'EQUAL', 'NOT_EQUAL', 
            'NOT_NULL', 'NOT_EMPTY', 'NOT_BLANK'
        };
        
        for (String conditionType : conditionTypes) {
            // Prepare condition
            List<RI_CommonRestResource.ConditionDto> conditions = new List<RI_CommonRestResource.ConditionDto>{
                new RI_CommonRestResource.ConditionDto('Name', conditionType == 'NOT_NULL' || conditionType == 'NOT_EMPTY' || conditionType == 'NOT_BLANK' ? null : 'Test Account', null, conditionType)
            };
            
            // Prepare query DTO
            RI_CommonRestResource.QueryDto queryDto = new RI_CommonRestResource.QueryDto(
                'Account', 
                conditions, 
                new List<String>{'Id', 'Name'}, 
                5
            );
            
            try {
                // Execute the query
                RI_CommonRestResource.QueryResponseDTO response = RI_CommonRestApiHelper.executeQuery(queryDto);
                
                // Assert that the query was successful
                System.assert(response.success, 'Query should be successful for condition type: ' + conditionType);
            } catch (Exception e) {
                System.assert(false, 'Unexpected exception for condition type ' + conditionType + ': ' + e.getMessage());
            }
        }
}
    

    
    
}