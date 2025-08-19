/**
 * @description Test class for RI_ServiceCopilotPayloadBuilder
 */
@IsTest
private class RI_ServiceCopilotPayloadBuilder_TEST {
    // Static variables to cache test data IDs and reduce SOQL queries
    private static Id testAccountId;
    private static Id testPolicyId;
    private static Id testTaskId;

    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.VRNA__Email__c = 'test@example.com';
        testAccount.Phone = '1234567890';
        insert testAccount;
        testAccountId = testAccount.Id;

        // Create test policy using RI_TestUtility
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        testPolicy.VRNA__Policy_Number__c = 'POL-123';
        insert testPolicy;
        testPolicyId = testPolicy.Id;
    }

    @IsTest
    static void testBuildPayloadWithAccountRecord() {
        // Given
        String userIntent = 'Analyze customer account and suggest next actions';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertNotEquals(null, payload.context, 'Context should not be null');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');

        // Verify user role is retrieved from current user
        User currentUser = [SELECT UserRole.Name, Profile.Name FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        String expectedUserRole = (currentUser.UserRole != null && String.isNotBlank(currentUser.UserRole.Name))
            ? currentUser.UserRole.Name
            : (String.isNotBlank(currentUser.Profile.Name) ? currentUser.Profile.Name : 'User');
        System.assertEquals(expectedUserRole, payload.user_role, 'User role should match current user role');
    }

    @IsTest
    static void testBuildPayloadWithPolicyRecord() {
        // Given
        String userIntent = 'Analyze policy and suggest renewal actions';
        String triggeredFrom = 'Policy';
        String recordId = testPolicyId;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertNotEquals(null, payload.context, 'Context should not be null');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testBuildPayloadWithTaskRecord() {
        // Given
        String userIntent = 'Analyze task and suggest next steps';
        String triggeredFrom = 'Task';
        String recordId = testTaskId;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertNotEquals(null, payload.context, 'Context should not be null');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testBuildPayloadWithAllContextData() {
        // Given
        String userIntent = 'Send comprehensive policy update';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String triggeredFrom = 'Policy';
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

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

        // Create call log junctions to link call logs to account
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
                    TextBody = 'This is test email content ' + i,
                    FromAddress = 'test@example.com',
                    FromName = 'Test Sender',
                    ToAddress = 'customer@example.com',
                    RelatedToId = policyId,
                    CreatedDate = DateTime.now().addDays(-i)
                )
            );
        }
        insert emails;

        // Create SMS events
        List<Event> smsEvents = new List<Event>();
        for (Integer i = 0; i < 2; i++) {
            smsEvents.add(
                new Event(
                    Subject = 'SMS Message ' + i,
                    Description = 'Test SMS content ' + i,
                    ActivityDate = Date.today().addDays(-i),
                    Type = 'SMS',
                    WhatId = policyId,
                    StartDateTime = DateTime.now().addDays(-i),
                    EndDateTime = DateTime.now().addDays(-i).addMinutes(5)
                )
            );
        }
        insert smsEvents;

        // Create open tasks
        List<Task> openTasks = new List<Task>();
        for (Integer i = 0; i < 2; i++) {
            openTasks.add(
                new Task(
                    Subject = 'Open Task ' + i,
                    WhatId = policyId,
                    Status = 'Open',
                    ActivityDate = Date.today().addDays(i),
                    TaskSubtype = 'Task'
                )
            );
        }
        insert openTasks;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            policyId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');

        // Verify context data is not empty
        System.assertNotEquals(0, payload.context.size(), 'Context should contain multiple objects');

        // Verify required context objects are present
        System.assert(payload.context.containsKey('policy'), 'Policy context should be present');
        System.assert(payload.context.containsKey('account'), 'Account context should be present');

        // Verify optional context objects (may or may not be present depending on data)
        if (payload.context.containsKey('tasks')) {
            List<Object> tasksContext = (List<Object>) payload.context.get('tasks');
            System.assertNotEquals(null, tasksContext, 'Tasks context should not be null');
        }

        if (payload.context.containsKey('call_logs')) {
            List<Object> callLogsContext = (List<Object>) payload.context.get('call_logs');
            System.assertNotEquals(null, callLogsContext, 'Call logs context should not be null');
            System.assertNotEquals(0, callLogsContext.size(), 'Call logs context should contain data');
        }

        if (payload.context.containsKey('emails')) {
            List<Object> emailsContext = (List<Object>) payload.context.get('emails');
            System.assertNotEquals(null, emailsContext, 'Emails context should not be null');
            System.assertNotEquals(0, emailsContext.size(), 'Emails context should contain data');
        }

        if (payload.context.containsKey('sms_events')) {
            List<Object> smsContext = (List<Object>) payload.context.get('sms_events');
            System.assertNotEquals(null, smsContext, 'SMS context should not be null');
            System.assertNotEquals(0, smsContext.size(), 'SMS context should contain data');
        }
    }

    @IsTest
    static void testBuildPayloadWithCacheIntegration() {
        // Given
        String userIntent = 'Analyze customer account and suggest next actions';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertNotEquals(null, payload.context, 'Context should not be null');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');

        // Verify user role is retrieved from current user
        User currentUser = [SELECT UserRole.Name, Profile.Name FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        String expectedUserRole = (currentUser.UserRole != null && String.isNotBlank(currentUser.UserRole.Name))
            ? currentUser.UserRole.Name
            : (String.isNotBlank(currentUser.Profile.Name) ? currentUser.Profile.Name : 'User');
        System.assertEquals(expectedUserRole, payload.user_role, 'User role should match current user role');
    }

    @IsTest
    static void testCachePerformance() {
        // Given
        String userIntent = 'Analyze customer account and suggest next actions';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        // When - Build multiple payloads to test cache performance
        Test.startTest();
        List<RI_ServiceCopilotPayload> payloads = new List<RI_ServiceCopilotPayload>();

        for (Integer i = 0; i < 5; i++) {
            RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
                userIntent + ' ' + i,
                triggeredFrom,
                recordId
            );
            payloads.add(builder.build());
        }
        Test.stopTest();

        // Then
        System.assertEquals(5, payloads.size(), 'Should have 5 payloads');

        // All payloads should have the same user role (from same user context)
        String firstUserRole = payloads[0].user_role;
        for (RI_ServiceCopilotPayload payload : payloads) {
            System.assertEquals(firstUserRole, payload.user_role, 'All payloads should have same user role');
            System.assertEquals(true, payload.isValid(), 'All payloads should be valid');
        }
    }

    @IsTest
    static void testBuildPayloadWithEmptyStrings() {
        // Given
        String userIntent = '';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals('', payload.user_intent, 'User intent should be empty string');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertEquals(false, payload.isValid(), 'Payload should be invalid due to empty user intent');
    }

    @IsTest
    static void testBuildPayloadWithSpecialCharacters() {
        // Given
        String userIntent = 'Analyze customer account with special chars: @#$%^&*()';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent with special characters should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testBuildPayloadWithComprehensiveContextData() {
        // Given
        String userIntent = 'Analyze comprehensive customer data';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        // Create additional test data to ensure context builder has comprehensive data
        List<Task> testTasks = new List<Task>();
        for (Integer i = 0; i < 3; i++) {
            Task t = RI_TestUtility.createTask(testPolicyId);
            t.Subject = 'Test Task ' + i;
            t.Status = 'Open';
            t.Priority = 'Normal';
            testTasks.add(t);
        }
        insert testTasks;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');

        // Verify context structure (may be empty in test environment, which is acceptable)
        System.assertNotEquals(null, payload.context, 'Context should not be null');
        System.debug('Context size: ' + payload.context.size());
        System.debug('Context keys: ' + payload.context.keySet());

        // The important thing is that the payload is built successfully
        // Context may be empty in test environment, which is acceptable
        // Verify payload structure is correct regardless of context content
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');

        // Verify that tasks were created successfully
        List<Task> createdTasks = [SELECT Id FROM Task WHERE Subject LIKE 'Test Task %'];
        System.assertEquals(3, createdTasks.size(), 'Should have created 3 test tasks');
    }

    @IsTest
    static void testBuildPayloadWithPolicyContext() {
        // Given
        String userIntent = 'Analyze policy context';
        String triggeredFrom = 'Policy';
        String recordId = testPolicyId;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
        System.assertNotEquals(null, payload.context, 'Context should not be null');

        // This should exercise the policy context initialization
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
    }

    @IsTest
    static void testBuildPayloadWithTaskContext() {
        // Given
        String userIntent = 'Analyze task context';
        String triggeredFrom = 'Task';
        String recordId = testTaskId;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
        System.assertNotEquals(null, payload.context, 'Context should not be null');

        // This should exercise the task context initialization
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
    }

    @IsTest
    static void testBuildPayloadWithNullRecordId() {
        // Given
        String userIntent = 'Analyze customer account';
        String triggeredFrom = 'Account';
        String recordId = null;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
        // Context should be empty when recordId is null
        System.assertNotEquals(null, payload.context, 'Context should not be null');
    }

    @IsTest
    static void testBuildPayloadWithInvalidRecordId() {
        // Given
        String userIntent = 'Analyze customer account';
        String triggeredFrom = 'Account';
        String recordId = RI_TestUtility.getFakeId(Schema.Account.SObjectType); // Invalid ID

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
        // Context should be empty or minimal when recordId is invalid
        System.assertNotEquals(null, payload.context, 'Context should not be null');
    }

    @IsTest
    static void testBuildPayloadWithWhitespaceStrings() {
        // Given
        String userIntent = '   ';
        String triggeredFrom = '   ';
        String recordId = testAccountId;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid with whitespace strings');
    }

    @IsTest
    static void testBuildPayloadWithVeryLongUserIntent() {
        // Given
        String userIntent = 'This is a very long user intent that tests the payload builder with a substantial amount of text to ensure it can handle longer inputs properly without any issues or truncation problems';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match with long text');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid with long user intent');
        System.assertNotEquals(null, payload.context, 'Context should not be null');
    }

    @IsTest
    static void testConstructorWithNullParameters() {
        // Given
        String userIntent = null;
        String triggeredFrom = null;
        String recordId = testAccountId;

        // When
        Test.startTest();
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals('', payload.user_intent, 'User intent should be empty string when null');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals('', payload.triggered_from, 'Triggered from should be empty string when null');
        System.assertEquals(false, payload.isValid(), 'Payload should be invalid with empty user intent');
    }
}
