/**
 * @description Test class for RI_ServiceCopilotPayloadBuilder
 */
@IsTest
private class RI_ServiceCopilotPayloadBuilder_TEST {
    // Test data constants
    private static final String TEST_USER_INTENT = 'Analyze customer account and suggest next actions';
    private static final String ACCOUNT_TRIGGER = 'Account';
    private static final String POLICY_TRIGGER = 'Policy';
    private static final String TASK_TRIGGER = 'Task';

    @TestSetup
    static void setupTestData() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.VRNA__Email__c = 'test@example.com';
        testAccount.Phone = '1234567890';
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        testPolicy.VRNA__Policy_Number__c = 'POL-123';
        insert testPolicy;
    }

    private static String getPolicyId() {
        return [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
    }

    private static String getAccountId() {
        return [SELECT Id FROM Account LIMIT 1].Id;
    }

    private static RI_ServiceCopilotPayload buildPayload(String userIntent, String triggeredFrom, String recordId) {
        RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
            userIntent,
            triggeredFrom,
            recordId
        );
        RI_ServiceCopilotPayload payload = builder.build();
        return payload;
    }

    private static void assertBasicPayloadProperties(
        RI_ServiceCopilotPayload payload,
        String expectedUserIntent,
        String expectedTriggeredFrom,
        String recordId
    ) {
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(expectedUserIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        String expectedTriggeredFromWithId = recordId != null
            ? expectedTriggeredFrom + '-' + recordId
            : expectedTriggeredFrom + '-null';
        System.assertEquals(
            expectedTriggeredFromWithId,
            payload.triggered_from,
            'Triggered from should match with record ID'
        );
        System.assertNotEquals(null, payload.context, 'Context should not be null');
    }

    @IsTest
    static void testBuildPayloadWithAccountRecord() {
        // Given
        String recordId = getAccountId();

        // When
        RI_ServiceCopilotPayload payload = buildPayload(TEST_USER_INTENT, ACCOUNT_TRIGGER, recordId);

        // Then
        assertBasicPayloadProperties(payload, TEST_USER_INTENT, ACCOUNT_TRIGGER, recordId);
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testBuildPayloadWithPolicyRecord() {
        // Given
        String recordId = getPolicyId();

        // When
        RI_ServiceCopilotPayload payload = buildPayload(
            'Analyze policy and suggest renewal actions',
            POLICY_TRIGGER,
            recordId
        );

        // Then
        assertBasicPayloadProperties(payload, 'Analyze policy and suggest renewal actions', POLICY_TRIGGER, recordId);
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testBuildPayloadWithTaskRecord() {
        // Given
        String recordId = getPolicyId(); // Using policy ID since task ID is not available in setup

        // When
        RI_ServiceCopilotPayload payload = buildPayload('Analyze task and suggest next steps', TASK_TRIGGER, recordId);

        // Then
        assertBasicPayloadProperties(payload, 'Analyze task and suggest next steps', TASK_TRIGGER, recordId);
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testBuildPayloadWithAllContextData() {
        // Given
        String policyId = getPolicyId();
        String accountId = getAccountId();
        createAllContextData(policyId, accountId);

        // When
        RI_ServiceCopilotPayload payload = buildPayload('Send comprehensive policy update', POLICY_TRIGGER, policyId);

        // Then
        assertBasicPayloadProperties(payload, 'Send comprehensive policy update', POLICY_TRIGGER, policyId);
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
        System.assertNotEquals(0, payload.context.size(), 'Context should contain multiple objects');
    }

    private static void createAllContextData(String policyId, String accountId) {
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
                    Account__c = accountId,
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
    }

    @IsTest
    static void testCachePerformance() {
        // Given
        String recordId = getAccountId();

        // When - Build multiple payloads to test cache performance
        Test.startTest();
        List<RI_ServiceCopilotPayload> payloads = new List<RI_ServiceCopilotPayload>();

        for (Integer i = 0; i < 5; i++) {
            RI_ServiceCopilotPayloadBuilder builder = new RI_ServiceCopilotPayloadBuilder(
                TEST_USER_INTENT + ' ' + i,
                ACCOUNT_TRIGGER,
                recordId
            );
            payloads.add(builder.build());
        }
        Test.stopTest();

        // Then
        System.assertEquals(5, payloads.size(), 'Should have 5 payloads');
        String firstUserRole = payloads[0].user_role;
        for (RI_ServiceCopilotPayload payload : payloads) {
            System.assertEquals(firstUserRole, payload.user_role, 'All payloads should have same user role');
            System.assertEquals(true, payload.isValid(), 'All payloads should be valid');
        }
    }

    @IsTest
    static void testBuildPayloadWithEdgeCases() {
        // Test empty strings
        String accountId = getAccountId();
        RI_ServiceCopilotPayload emptyPayload = buildPayload('', ACCOUNT_TRIGGER, accountId);
        assertBasicPayloadProperties(emptyPayload, '', ACCOUNT_TRIGGER, accountId);
        System.assertEquals(false, emptyPayload.isValid(), 'Payload should be invalid due to empty user intent');

        // Test special characters
        String specialIntent = 'Analyze customer account with special chars: @#$%^&*()';
        RI_ServiceCopilotPayload specialPayload = buildPayload(specialIntent, ACCOUNT_TRIGGER, accountId);
        assertBasicPayloadProperties(specialPayload, specialIntent, ACCOUNT_TRIGGER, accountId);
        System.assertEquals(true, specialPayload.isValid(), 'Payload should be valid');

        // Test very long user intent
        String longIntent = 'This is a very long user intent that tests the payload builder with a substantial amount of text to ensure it can handle longer inputs properly without any issues or truncation problems';
        RI_ServiceCopilotPayload longPayload = buildPayload(longIntent, ACCOUNT_TRIGGER, accountId);
        assertBasicPayloadProperties(longPayload, longIntent, ACCOUNT_TRIGGER, accountId);
        System.assertEquals(true, longPayload.isValid(), 'Payload should be valid with long user intent');

        // Test whitespace strings
        RI_ServiceCopilotPayload whitespacePayload = buildPayload('   ', '   ', accountId);
        assertBasicPayloadProperties(whitespacePayload, '   ', '   ', accountId);
        System.assertEquals(false, whitespacePayload.isValid(), 'Payload should not be valid with whitespace strings');
    }

    @IsTest
    static void testBuildPayloadWithInvalidInputs() {
        // Test null record ID
        RI_ServiceCopilotPayload nullPayload = buildPayload(TEST_USER_INTENT, ACCOUNT_TRIGGER, null);
        assertBasicPayloadProperties(nullPayload, TEST_USER_INTENT, ACCOUNT_TRIGGER, null);
        System.assertEquals(true, nullPayload.isValid(), 'Payload should be valid');

        // Test invalid record ID
        String invalidId = RI_TestUtility.getFakeId(Schema.Account.SObjectType);
        RI_ServiceCopilotPayload invalidPayload = buildPayload(TEST_USER_INTENT, ACCOUNT_TRIGGER, invalidId);
        assertBasicPayloadProperties(invalidPayload, TEST_USER_INTENT, ACCOUNT_TRIGGER, invalidId);
        System.assertEquals(true, invalidPayload.isValid(), 'Payload should be valid');

        // Test null parameters
        String accountId = getAccountId();
        RI_ServiceCopilotPayload nullParamsPayload = buildPayload(null, null, accountId);
        System.assertNotEquals(null, nullParamsPayload, 'Payload should not be null');
        System.assertEquals(null, nullParamsPayload.user_intent, 'User intent should be null when null');
        System.assertNotEquals(null, nullParamsPayload.user_role, 'User role should not be null');
        System.assertEquals(null, nullParamsPayload.triggered_from, 'Triggered from should be null when null');
        System.assertEquals(false, nullParamsPayload.isValid(), 'Payload should be invalid with null user intent');
    }
}
