@isTest
private class RI_LoggingBuilder_TEST {
    @isTest
    static void testLoggingBuilder() {
        // Arrange: Create test user
        User testUser = [SELECT Id FROM User LIMIT 1];

        // Act: Use RI_LoggingBuilder to build a log record
        RI_Log__c logEntry = new RI_LoggingBuilder('Created', 'Account')
            .setApiPath('/api/v1/test')
            .setSatus('Success')  // Note: There's a typo in the original class (should be setStatus)
            .setDescription('Test log entry for Apex test class')
            .setNumberOfRecords(5)
            .setOwnerId(testUser.Id)
            .setRecordId('001FakeRecordId')
            .setSObjectType('Account')
            .build();
        insert logEntry;

        // Assert: Verify log fields
        System.assertNotEquals(null, logEntry, 'Log entry should not be null');
        System.assertEquals('Created', logEntry.Action__c, 'Action should match');
        System.assertEquals('/api/v1/test', logEntry.API_Path__c, 'API path should match');
        System.assertEquals('Success', logEntry.Status__c, 'Status should match');
        System.assertEquals('Test log entry for Apex test class', logEntry.Description__c, 'Description should match');
        System.assertEquals(5, logEntry.Number_of_Records__c, 'Number of records should match');
        System.assertEquals(testUser.Id, logEntry.OwnerId, 'OwnerId should match');
        System.assertEquals('001FakeRecordId', logEntry.Record_ID__c, 'Record ID should match');
        System.assertEquals('Account', logEntry.SObject_Type__c, 'SObject type should match');
        System.assertEquals(UserInfo.getUserId(), logEntry.User__c, 'User ID should match current user');
        // Verify it exists in the database
        RI_Log__c savedLog = [SELECT Id FROM RI_Log__c WHERE Id = :logEntry.Id];
        System.assertNotEquals(null, savedLog, 'Log entry should exist in the database');
    }

    @isTest
    static void testMinimalLoggingBuilder() {
        // Act: Create log with only required fields
        RI_Log__c logEntry = new RI_LoggingBuilder('Updated', 'Contact').build();

        // Assert: Verify minimal log fields
        System.assertNotEquals(null, logEntry, 'Log entry should not be null');
        System.assertEquals('Updated', logEntry.Action__c, 'Action should match');
        System.assertEquals('Contact', logEntry.SObject_Type__c, 'SObject type should match');
        System.assertEquals(UserInfo.getUserId(), logEntry.User__c, 'User ID should match current user');
    }
}
