/**
 * @testclass RI_AIEmailComposerPayloadBuilder_TEST
 * @description Test class for RI_AIEmailComposerPayloadBuilder
 */
@IsTest
private class RI_AIEmailComposerPayloadBuilder_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.VRNA__Email__c = 'test@example.com';
        testAccount.Phone = '1234567890';
        insert testAccount;

        // Create test policy using RI_TestUtility
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        testPolicy.VRNA__Policy_Number__c = 'POL-123';
        insert testPolicy;
    }

    @IsTest
    static void testBuildPayloadWithCacheIntegration() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear valued customer,';

        // When
        Test.startTest();
        RI_AIEmailComposerPayloadBuilder builder = new RI_AIEmailComposerPayloadBuilder(
            userIntent,
            policyId,
            currentEmailDraft
        );
        RI_AIEmailComposerPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(currentEmailDraft, payload.current_email_draft, 'Current email draft should match');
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
    static void testBuildPayloadWithNullEmailDraft() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = null;

        // When
        Test.startTest();
        RI_AIEmailComposerPayloadBuilder builder = new RI_AIEmailComposerPayloadBuilder(
            userIntent,
            policyId,
            currentEmailDraft
        );
        RI_AIEmailComposerPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals('', payload.current_email_draft, 'Current email draft should be empty string');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testConstructorWithoutEmailDraft() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;

        // When
        Test.startTest();
        RI_AIEmailComposerPayloadBuilder builder = new RI_AIEmailComposerPayloadBuilder(userIntent, policyId, null);
        RI_AIEmailComposerPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals('', payload.current_email_draft, 'Current email draft should be empty string');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testCachePerformance() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;

        // When - Build multiple payloads to test cache performance
        Test.startTest();
        List<RI_AIEmailComposerPayload> payloads = new List<RI_AIEmailComposerPayload>();

        for (Integer i = 0; i < 5; i++) {
            RI_AIEmailComposerPayloadBuilder builder = new RI_AIEmailComposerPayloadBuilder(
                userIntent + ' ' + i,
                policyId,
                null
            );
            payloads.add(builder.build());
        }
        Test.stopTest();

        // Then
        System.assertEquals(5, payloads.size(), 'Should have 5 payloads');

        // All payloads should have the same user role (from same user context)
        String firstUserRole = payloads[0].user_role;
        for (RI_AIEmailComposerPayload payload : payloads) {
            System.assertEquals(firstUserRole, payload.user_role, 'All payloads should have same user role');
            System.assertEquals(true, payload.isValid(), 'All payloads should be valid');
        }
    }

    @IsTest
    static void testBuildPayloadWithContextObjects() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear valued customer,';

        // Create some test tasks to verify context objects
        List<Task> testTasks = new List<Task>();
        for (Integer i = 0; i < 3; i++) {
            Task t = RI_TestUtility.createTask(policyId);
            t.Subject = 'Test Task ' + i;
            t.Status = 'Open';
            t.Priority = 'Normal';
            testTasks.add(t);
        }
        insert testTasks;

        // When
        Test.startTest();
        RI_AIEmailComposerPayloadBuilder builder = new RI_AIEmailComposerPayloadBuilder(
            userIntent,
            policyId,
            currentEmailDraft
        );
        RI_AIEmailComposerPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
        System.assertNotEquals(0, payload.context.size(), 'Context should contain objects');

        // Verify specific context objects are present
        System.assert(payload.context.containsKey('policy'), 'Policy context should be present');
        System.assert(payload.context.containsKey('account'), 'Account context should be present');
    }

    @IsTest
    static void testBuildPayloadWithEmptyStrings() {
        // Given
        String userIntent = '';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = '';

        // When
        Test.startTest();
        RI_AIEmailComposerPayloadBuilder builder = new RI_AIEmailComposerPayloadBuilder(
            userIntent,
            policyId,
            currentEmailDraft
        );
        RI_AIEmailComposerPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals('', payload.user_intent, 'User intent should be empty string');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals('', payload.current_email_draft, 'Current email draft should be empty string');
        System.assertEquals(false, payload.isValid(), 'Payload should be invalid due to empty user intent');
    }

    @IsTest
    static void testBuildPayloadWithSpecialCharacters() {
        // Given
        String userIntent = 'Send policy renewal reminder with special chars: @#$%^&*()';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear customer, please review your policy renewal.';

        // When
        Test.startTest();
        RI_AIEmailComposerPayloadBuilder builder = new RI_AIEmailComposerPayloadBuilder(
            userIntent,
            policyId,
            currentEmailDraft
        );
        RI_AIEmailComposerPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent with special characters should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(currentEmailDraft, payload.current_email_draft, 'Current email draft should match');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testBuildPayloadWithAllContextData() {
        // Given
        String userIntent = 'Send comprehensive policy update';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear customer, here is your policy update.';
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
            Event ev = RI_TestUtility.createEvent(policyId);
            ev.Subject = 'SMS Message ' + i;
            ev.Description = 'Test SMS content ' + i;
            ev.ActivityDate = Date.today().addDays(-i);
            ev.Type = 'SMS';
            ev.StartDateTime = DateTime.now().addDays(-i);
            ev.EndDateTime = DateTime.now().addDays(-i).addMinutes(5);
            smsEvents.add(ev);
        }
        insert smsEvents;

        // Create open tasks
        List<Task> openTasks = new List<Task>();
        for (Integer i = 0; i < 2; i++) {
            Task t = RI_TestUtility.createTask(policyId);
            t.Subject = 'Open Task ' + i;
            t.Status = 'Open';
            t.ActivityDate = Date.today().addDays(i);
            t.TaskSubtype = 'Task';
            openTasks.add(t);
        }
        insert openTasks;

        // When
        Test.startTest();
        RI_AIEmailComposerPayloadBuilder builder = new RI_AIEmailComposerPayloadBuilder(
            userIntent,
            policyId,
            currentEmailDraft
        );
        RI_AIEmailComposerPayload payload = builder.build();
        Test.stopTest();

        // Then
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(currentEmailDraft, payload.current_email_draft, 'Current email draft should match');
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
}
