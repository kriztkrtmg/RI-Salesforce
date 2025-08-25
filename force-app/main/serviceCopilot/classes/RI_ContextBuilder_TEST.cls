/**
 * @description Test class for RI_ContextBuilder
 */
@IsTest
private class RI_ContextBuilder_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.VRNA__Email__c = 'test@example.com';
        testAccount.Phone = '1234567890';
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        testPolicy.VRNA__Policy_Number__c = 'POL-123';
        insert testPolicy;

        // Create test task
        Task testTask = RI_TestUtility.createTask(testPolicy.Id);
        insert testTask;

        // Create call logs
        List<Call_Log__c> callLogs = new List<Call_Log__c>();
        for (Integer i = 0; i < 3; i++) {
            Call_Log__c callLog = RI_TestUtility.createCallLog('CALL-TEST-' + i);
            callLog.Interaction_Creation_Time__c = DateTime.now().addDays(-i);
            callLog.Customer_Number__c = '555-123' + i;
            callLog.Direction__c = 'In Bound';
            callLog.Agent_Notes__c = 'Test call log ' + i;
            callLog.Call_Status__c = 'Completed';
            callLogs.add(callLog);
        }
        insert callLogs;

        // Create call log junctions
        List<Call_Log_Junction__c> callLogJunctions = new List<Call_Log_Junction__c>();
        for (Call_Log__c callLog : callLogs) {
            callLogJunctions.add(
                new Call_Log_Junction__c(
                    Call_Log__c = callLog.Id,
                    Account__c = testAccount.Id,
                    Customer_Number__c = callLog.Customer_Number__c
                )
            );
        }
        insert callLogJunctions;

        // Create email messages
        List<EmailMessage> emails = new List<EmailMessage>();
        for (Integer i = 0; i < 2; i++) {
            emails.add(
                new EmailMessage(
                    Subject = 'Test Email ' + i,
                    TextBody = 'Test email content ' + i,
                    FromAddress = 'test@example.com',
                    ToAddress = 'customer@example.com',
                    RelatedToId = testAccount.Id,
                    CreatedDate = DateTime.now().addDays(-i)
                )
            );
        }
        insert emails;

        // Create SMS events
        List<Event> smsEvents = new List<Event>();
        for (Integer i = 0; i < 2; i++) {
            Event ev = RI_TestUtility.createEvent(testAccount.Id);
            ev.Subject = 'SMS Message ' + i;
            ev.Description = 'Test SMS content ' + i;
            ev.Type = 'SMS';
            ev.ActivityDate = Date.today().addDays(-i);
            ev.StartDateTime = DateTime.now().addDays(-i);
            ev.EndDateTime = DateTime.now().addDays(-i).addMinutes(5);
            smsEvents.add(ev);
        }
        insert smsEvents;

        // Create open tasks
        List<Task> openTasks = new List<Task>();
        for (Integer i = 0; i < 2; i++) {
            Task t = RI_TestUtility.createTask(testAccount.Id);
            t.Subject = 'Open Task ' + i;
            t.Status = 'Open';
            t.ActivityDate = Date.today().addDays(i);
            t.TaskSubtype = 'Task';
            openTasks.add(t);
        }
        insert openTasks;
    }

    @IsTest
    static void testContextBuilderWithAccountRecord() {
        // Given
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(testAccount.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(true, contextBuilder.hasAccountData(), 'Should have account data');
        System.assertEquals(true, contextBuilder.hasPolicyData(), 'Should have policy data');
        System.assertEquals(true, contextBuilder.hasCallLogData(), 'Should have call log data');
        System.assertEquals(true, contextBuilder.hasEmailData(), 'Should have email data');
        System.assertEquals(true, contextBuilder.hasSMSData(), 'Should have SMS data');
        System.assertEquals(true, contextBuilder.hasTaskData(), 'Should have task data');
    }

    @IsTest
    static void testContextBuilderWithPolicyRecord() {
        // Given
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(testPolicy.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(true, contextBuilder.hasAccountData(), 'Should have account data');
        System.assertEquals(true, contextBuilder.hasPolicyData(), 'Should have policy data');
    }

    @IsTest
    static void testContextBuilderWithTaskRecord() {
        // Given
        Task testTask = [SELECT Id FROM Task LIMIT 1];

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(testTask.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(true, contextBuilder.hasAccountData(), 'Should have account data');
        System.assertEquals(true, contextBuilder.hasPolicyData(), 'Should have policy data');
    }

    @IsTest
    static void testContextBuilderWithNullRecordId() {
        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(null);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(false, contextBuilder.hasAccountData(), 'Should not have account data');
        System.assertEquals(false, contextBuilder.hasPolicyData(), 'Should not have policy data');
        System.assertEquals(false, contextBuilder.hasCallLogData(), 'Should not have call log data');
        System.assertEquals(false, contextBuilder.hasEmailData(), 'Should not have email data');
        System.assertEquals(false, contextBuilder.hasSMSData(), 'Should not have SMS data');
        System.assertEquals(false, contextBuilder.hasTaskData(), 'Should not have task data');
    }

    @IsTest
    static void testContextBuilderWithBlankRecordId() {
        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder('');
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(false, contextBuilder.hasAccountData(), 'Should not have account data');
        System.assertEquals(false, contextBuilder.hasPolicyData(), 'Should not have policy data');
        System.assertEquals(false, contextBuilder.hasCallLogData(), 'Should not have call log data');
        System.assertEquals(false, contextBuilder.hasEmailData(), 'Should not have email data');
        System.assertEquals(false, contextBuilder.hasSMSData(), 'Should not have SMS data');
        System.assertEquals(false, contextBuilder.hasTaskData(), 'Should not have task data');
    }

    @IsTest
    static void testContextBuilderWithWhitespaceRecordId() {
        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder('   ');
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(false, contextBuilder.hasAccountData(), 'Should not have account data');
        System.assertEquals(false, contextBuilder.hasPolicyData(), 'Should not have policy data');
        System.assertEquals(false, contextBuilder.hasCallLogData(), 'Should not have call log data');
        System.assertEquals(false, contextBuilder.hasEmailData(), 'Should not have email data');
        System.assertEquals(false, contextBuilder.hasSMSData(), 'Should not have SMS data');
        System.assertEquals(false, contextBuilder.hasTaskData(), 'Should not have task data');
    }

    @IsTest
    static void testContextBuilderWithTaskWithoutWhatId() {
        // Given
        Task taskWithoutWhatId = RI_TestUtility.createTaskWithoutWhatId();
        insert taskWithoutWhatId;

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(taskWithoutWhatId.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(false, contextBuilder.hasAccountData(), 'Should not have account data');
        System.assertEquals(false, contextBuilder.hasPolicyData(), 'Should not have policy data');
    }

    @IsTest
    static void testContextBuilderWithInvalidRecordId() {
        // Given
        String invalidRecordId = RI_TestUtility.getFakeId(Schema.Account.SObjectType); // Invalid ID format

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(invalidRecordId);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(false, contextBuilder.hasAccountData(), 'Should not have account data');
        System.assertEquals(false, contextBuilder.hasPolicyData(), 'Should not have policy data');
    }

    @IsTest
    static void testContextBuilderDataRetrieval() {
        // Given
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(testAccount.Id);
        contextBuilder.buildContext();

        // Test data retrieval methods
        Account accountData = contextBuilder.getAccountData();
        List<VRNA__Policy__c> policyData = contextBuilder.getPolicyData();
        List<Call_Log__c> callLogData = contextBuilder.getCallLogData();
        List<Task> openTasksData = contextBuilder.getOpenTasksData();
        List<EmailMessage> emailData = contextBuilder.getEmailData();
        List<Event> smsData = contextBuilder.getSMSData();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, accountData, 'Account data should not be null');
        System.assertNotEquals(0, policyData.size(), 'Policy data should not be empty');
        System.assertNotEquals(0, callLogData.size(), 'Call log data should not be empty');
        System.assertNotEquals(0, openTasksData.size(), 'Open tasks data should not be empty');
        System.assertNotEquals(0, emailData.size(), 'Email data should not be empty');
        System.assertNotEquals(0, smsData.size(), 'SMS data should not be empty');
    }

    @IsTest
    static void testContextBuilderWithNoData() {
        // Given - Create a new account with no related data
        Account emptyAccount = RI_TestUtility.createAccount('Empty Account');
        emptyAccount.VRNA__Email__c = 'empty@example.com';
        insert emptyAccount;

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(emptyAccount.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(true, contextBuilder.hasAccountData(), 'Should have account data');
        System.assertEquals(false, contextBuilder.hasPolicyData(), 'Should not have policy data');
        System.assertEquals(false, contextBuilder.hasCallLogData(), 'Should not have call log data');
        System.assertEquals(false, contextBuilder.hasEmailData(), 'Should not have email data');
        System.assertEquals(false, contextBuilder.hasSMSData(), 'Should not have SMS data');
        System.assertEquals(false, contextBuilder.hasTaskData(), 'Should not have task data');
    }

    @IsTest
    static void testContextBuilderErrorHandling() {
        // Given - Create a policy without account (should cause error)
        VRNA__Policy__c invalidPolicy = new VRNA__Policy__c(
            VRNA__Policy_Number__c = 'INVALID-POL',
            VRNA__Status__c = 'Active'
        );
        insert invalidPolicy;

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(invalidPolicy.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then - Should handle error gracefully
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        // The context builder should handle the error and not crash
    }

    @IsTest
    static void testContextBuilderWithLargeDataSet() {
        // Given
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Create many records to test limits
        List<Task> manyTasks = new List<Task>();
        for (Integer i = 0; i < 100; i++) {
            Task t = RI_TestUtility.createTask(testAccount.Id);
            t.Subject = 'Bulk Task ' + i;
            t.Status = 'Open';
            t.ActivityDate = Date.today().addDays(i);
            t.TaskSubtype = 'Task';
            manyTasks.add(t);
        }
        insert manyTasks;

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(testAccount.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(true, contextBuilder.hasTaskData(), 'Should have task data');

        // Should respect the limit of 50 records
        List<Task> openTasksData = contextBuilder.getOpenTasksData();
        System.assert(openTasksData.size() <= 50, 'Should respect the limit of 50 records');
    }

    @IsTest
    static void testContextBuilderHasMethods() {
        // Given
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(testAccount.Id);
        contextBuilder.buildContext();

        // Test all has* methods
        Boolean hasAccount = contextBuilder.hasAccountData();
        Boolean hasPolicy = contextBuilder.hasPolicyData();
        Boolean hasCallLog = contextBuilder.hasCallLogData();
        Boolean hasOpenTasks = contextBuilder.hasOpenTasksData();
        Boolean hasTask = contextBuilder.hasTaskData();
        Boolean hasEmail = contextBuilder.hasEmailData();
        Boolean hasSMS = contextBuilder.hasSMSData();
        Test.stopTest();

        // Then
        System.assertEquals(true, hasAccount, 'Should have account data');
        System.assertEquals(true, hasPolicy, 'Should have policy data');
        System.assertEquals(true, hasCallLog, 'Should have call log data');
        System.assertEquals(true, hasOpenTasks, 'Should have open tasks data');
        System.assertEquals(true, hasTask, 'Should have task data');
        System.assertEquals(true, hasEmail, 'Should have email data');
        System.assertEquals(true, hasSMS, 'Should have SMS data');
    }

    @IsTest
    static void testContextBuilderExceptionHandling() {
        // Test exception handling in initializeFromAccount
        // Create an account and then delete it to cause SOQL errors
        Account testAccount = new Account(Name = 'Exception Test Account', VRNA__Email__c = 'exception@example.com');
        insert testAccount;

        // Delete the account to cause SOQL errors when trying to get policies
        delete testAccount;

        // When - This should trigger exception handling in initializeFromAccount
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(testAccount.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then - Should handle exception gracefully
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        // The context builder should handle the exception and not crash
    }

    @IsTest
    static void testContextBuilderWithNonExistentPolicy() {
        // Given - Create a policy ID that doesn't exist
        String nonExistentPolicyId = 'a0DOu0000000000001'; // Non-existent ID format

        // When - This should trigger exception handling in initializeFromPolicy
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(nonExistentPolicyId);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then - Should handle exception gracefully
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        // The context builder should handle the exception and not crash
    }

    @IsTest
    static void testContextBuilderWithNonExistentTask() {
        // Given - Create a task ID that doesn't exist
        String nonExistentTaskId = '00TOu0000000000001'; // Non-existent ID format

        // When - This should trigger exception handling in initializeFromTask
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(nonExistentTaskId);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then - Should handle exception gracefully
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        // The context builder should handle the exception and not crash
    }

    @IsTest
    static void testContextBuilderWithTaskLinkedToAccount() {
        // Given - Create a task linked directly to an account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Task taskLinkedToAccount = RI_TestUtility.createTask(testAccount.Id);
        taskLinkedToAccount.Subject = 'Task linked to account';
        taskLinkedToAccount.Status = 'Open';
        insert taskLinkedToAccount;

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(taskLinkedToAccount.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(true, contextBuilder.hasAccountData(), 'Should have account data');
    }

    @IsTest
    static void testContextBuilderWithTaskLinkedToPolicy() {
        // Given - Create a task linked to a policy
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Task taskLinkedToPolicy = RI_TestUtility.createTask(testPolicy.Id);
        taskLinkedToPolicy.Subject = 'Task linked to policy';
        taskLinkedToPolicy.Status = 'Open';
        insert taskLinkedToPolicy;

        // When
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(taskLinkedToPolicy.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(true, contextBuilder.hasAccountData(), 'Should have account data');
        System.assertEquals(true, contextBuilder.hasPolicyData(), 'Should have policy data');
    }

    @IsTest
    static void testContextBuilderWithUnknownRecordType() {
        // Given - Create a contact (unknown record type for context builder)
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Contact testContact = new Contact(FirstName = 'Test', LastName = 'Contact', AccountId = testAccount.Id);
        insert testContact;

        // When - This should trigger the default case in the switch statement
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(testContact.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then - Should handle unknown record type gracefully
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(false, contextBuilder.hasAccountData(), 'Should not have account data');
        System.assertEquals(false, contextBuilder.hasPolicyData(), 'Should not have policy data');
    }

    @IsTest
    static void testContextBuilderWithInvalidAccountId() {
        // Given - Use an invalid account ID that will cause SOQL exceptions
        String invalidAccountId = RI_TestUtility.getFakeId(Schema.Account.SObjectType); // Invalid ID format

        // When - This should trigger exception handling in initializeFromAccount
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(invalidAccountId);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then - Should handle exception gracefully
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(false, contextBuilder.hasAccountData(), 'Should not have account data');
        System.assertEquals(false, contextBuilder.hasPolicyData(), 'Should not have policy data');
    }

    @IsTest
    static void testContextBuilderWithInvalidPolicyId() {
        // Given - Use an invalid policy ID that will cause SOQL exceptions
        String invalidPolicyId = 'a0DOu0000000000001'; // Invalid ID format

        // When - This should trigger exception handling in initializeFromPolicy
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(invalidPolicyId);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then - Should handle exception gracefully
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(false, contextBuilder.hasAccountData(), 'Should not have account data');
        System.assertEquals(false, contextBuilder.hasPolicyData(), 'Should not have policy data');
    }

    @IsTest
    static void testContextBuilderWithInvalidTaskId() {
        // Given - Use an invalid task ID that will cause SOQL exceptions
        String invalidTaskId = '00TOu0000000000001'; // Invalid ID format

        // When - This should trigger exception handling in initializeFromTask
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(invalidTaskId);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then - Should handle exception gracefully
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        System.assertEquals(false, contextBuilder.hasAccountData(), 'Should not have account data');
        System.assertEquals(false, contextBuilder.hasPolicyData(), 'Should not have policy data');
    }

    @IsTest
    static void testContextBuilderWithPolicyWithoutAccount() {
        // Given - Create a policy without an account (should cause exception)
        VRNA__Policy__c policyWithoutAccount = new VRNA__Policy__c(
            VRNA__Policy_Number__c = 'POL-NO-ACCOUNT',
            VRNA__Status__c = 'Active'
            // Note: No VRNA__Account__c field set
        );
        insert policyWithoutAccount;

        // When - This should trigger exception handling in initializeFromPolicy
        Test.startTest();
        RI_ContextBuilder contextBuilder = new RI_ContextBuilder(policyWithoutAccount.Id);
        contextBuilder.buildContext();
        Test.stopTest();

        // Then - Should handle exception gracefully
        System.assertNotEquals(null, contextBuilder, 'Context builder should not be null');
        // The context builder should handle the exception and not crash
    }
}
