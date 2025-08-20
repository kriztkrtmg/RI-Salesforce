/**
 * @testclass RI_AIEmailComposerPayloadBuilder_TEST
 * @description Test class for RI_AIEmailComposerPayloadBuilder
 */
@IsTest
private class RI_AIEmailComposerPayloadBuilder_TEST {
    // Test data constants
    private static final String TEST_USER_INTENT = 'Send policy renewal reminder';
    private static final String TEST_EMAIL_DRAFT = 'Dear valued customer,';
    private static final String COMPREHENSIVE_USER_INTENT = 'Send comprehensive policy update';
    private static final String COMPREHENSIVE_EMAIL_DRAFT = 'Dear customer, here is your policy update.';

    @TestSetup
    static void setupTestData() {
        createBasicTestData();
    }

    // Helper methods to reduce complexity
    private static void createBasicTestData() {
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

    private static String getExpectedUserRole() {
        User currentUser = [SELECT UserRole.Name, Profile.Name FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        if (currentUser.UserRole != null && String.isNotBlank(currentUser.UserRole.Name)) {
            return currentUser.UserRole.Name;
        }
        if (String.isNotBlank(currentUser.Profile.Name)) {
            return currentUser.Profile.Name;
        }
        return 'User';
    }

    private static RI_AIEmailComposerPayload buildPayload(String userIntent, String policyId, String emailDraft) {
        Test.startTest();
        RI_AIEmailComposerPayloadBuilder builder = new RI_AIEmailComposerPayloadBuilder(
            userIntent,
            policyId,
            emailDraft
        );
        RI_AIEmailComposerPayload payload = builder.build();
        Test.stopTest();
        return payload;
    }

    private static void assertBasicPayloadProperties(
        RI_AIEmailComposerPayload payload,
        String expectedUserIntent,
        String expectedEmailDraft
    ) {
        System.assertNotEquals(null, payload, 'Payload should not be null');
        System.assertEquals(expectedUserIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(expectedEmailDraft, payload.current_email_draft, 'Current email draft should match');
        System.assertNotEquals(null, payload.context, 'Context should not be null');
    }

    private static void assertUserRole(RI_AIEmailComposerPayload payload) {
        String expectedUserRole = getExpectedUserRole();
        System.assertEquals(expectedUserRole, payload.user_role, 'User role should match current user role');
    }

    private static void assertContextObjects(RI_AIEmailComposerPayload payload) {
        System.assertNotEquals(0, payload.context.size(), 'Context should contain objects');
        System.assert(payload.context.containsKey('policy'), 'Policy context should be present');
        System.assert(payload.context.containsKey('account'), 'Account context should be present');
    }

    private static void assertOptionalContextObject(
        RI_AIEmailComposerPayload payload,
        String contextKey,
        String objectName
    ) {
        if (payload.context.containsKey(contextKey)) {
            List<Object> contextData = (List<Object>) payload.context.get(contextKey);
            System.assertNotEquals(null, contextData, objectName + ' context should not be null');
            System.assertNotEquals(0, contextData.size(), objectName + ' context should contain data');
        }
    }

    @IsTest
    static void testBuildPayloadWithCacheIntegration() {
        // Given
        String policyId = getPolicyId();

        // When
        RI_AIEmailComposerPayload payload = buildPayload(TEST_USER_INTENT, policyId, TEST_EMAIL_DRAFT);

        // Then
        assertBasicPayloadProperties(payload, TEST_USER_INTENT, TEST_EMAIL_DRAFT);
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
        assertUserRole(payload);
    }

    @IsTest
    static void testBuildPayloadWithNullEmailDraft() {
        // Given
        String policyId = getPolicyId();

        // When
        RI_AIEmailComposerPayload payload = buildPayload(TEST_USER_INTENT, policyId, null);

        // Then
        assertBasicPayloadProperties(payload, TEST_USER_INTENT, '');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testConstructorWithoutEmailDraft() {
        // Given
        String policyId = getPolicyId();

        // When
        RI_AIEmailComposerPayload payload = buildPayload(TEST_USER_INTENT, policyId, null);

        // Then
        assertBasicPayloadProperties(payload, TEST_USER_INTENT, '');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testCachePerformance() {
        // Given
        String policyId = getPolicyId();

        // When - Build multiple payloads to test cache performance
        Test.startTest();
        List<RI_AIEmailComposerPayload> payloads = new List<RI_AIEmailComposerPayload>();

        for (Integer i = 0; i < 5; i++) {
            RI_AIEmailComposerPayloadBuilder builder = new RI_AIEmailComposerPayloadBuilder(
                TEST_USER_INTENT + ' ' + i,
                policyId,
                null
            );
            payloads.add(builder.build());
        }
        Test.stopTest();

        // Then
        System.assertEquals(5, payloads.size(), 'Should have 5 payloads');
        assertAllPayloadsHaveSameUserRole(payloads);
    }

    private static void assertAllPayloadsHaveSameUserRole(List<RI_AIEmailComposerPayload> payloads) {
        String firstUserRole = payloads[0].user_role;
        for (RI_AIEmailComposerPayload payload : payloads) {
            System.assertEquals(firstUserRole, payload.user_role, 'All payloads should have same user role');
            System.assertEquals(true, payload.isValid(), 'All payloads should be valid');
        }
    }

    @IsTest
    static void testBuildPayloadWithContextObjects() {
        // Given
        String policyId = getPolicyId();
        createTestTasks(policyId);

        // When
        RI_AIEmailComposerPayload payload = buildPayload(TEST_USER_INTENT, policyId, TEST_EMAIL_DRAFT);

        // Then
        assertBasicPayloadProperties(payload, TEST_USER_INTENT, TEST_EMAIL_DRAFT);
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
        assertContextObjects(payload);
    }

    private static void createTestTasks(String policyId) {
        List<Task> testTasks = new List<Task>();
        for (Integer i = 0; i < 3; i++) {
            Task t = RI_TestUtility.createTask(policyId);
            t.Subject = 'Test Task ' + i;
            t.Status = 'Open';
            t.Priority = 'Normal';
            testTasks.add(t);
        }
        insert testTasks;
    }

    @IsTest
    static void testBuildPayloadWithEmptyStrings() {
        // Given
        String policyId = getPolicyId();

        // When
        RI_AIEmailComposerPayload payload = buildPayload('', policyId, '');

        // Then
        assertBasicPayloadProperties(payload, '', '');
        System.assertEquals(false, payload.isValid(), 'Payload should be invalid due to empty user intent');
    }

    @IsTest
    static void testBuildPayloadWithSpecialCharacters() {
        // Given
        String userIntent = 'Send policy renewal reminder with special chars: @#$%^&*()';
        String policyId = getPolicyId();
        String currentEmailDraft = 'Dear customer, please review your policy renewal.';

        // When
        RI_AIEmailComposerPayload payload = buildPayload(userIntent, policyId, currentEmailDraft);

        // Then
        assertBasicPayloadProperties(payload, userIntent, currentEmailDraft);
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testBuildPayloadWithAllContextData() {
        // Given
        String policyId = getPolicyId();
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        createAllContextData(policyId, testAccount.Id);

        // When
        RI_AIEmailComposerPayload payload = buildPayload(
            COMPREHENSIVE_USER_INTENT,
            policyId,
            COMPREHENSIVE_EMAIL_DRAFT
        );

        // Then
        assertBasicPayloadProperties(payload, COMPREHENSIVE_USER_INTENT, COMPREHENSIVE_EMAIL_DRAFT);
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
        assertAllContextData(payload);
    }

    private static void createAllContextData(String policyId, String accountId) {
        createCallLogs(accountId);
        createEmailMessages(policyId);
        createSmsEvents(policyId);
        createOpenTasks(policyId);
    }

    private static void createCallLogs(String accountId) {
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

        createCallLogJunctions(callLogs, accountId);
    }

    private static void createCallLogJunctions(List<Call_Log__c> callLogs, String accountId) {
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
    }

    private static void createEmailMessages(String policyId) {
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
    }

    private static void createSmsEvents(String policyId) {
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
    }

    private static void createOpenTasks(String policyId) {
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
    }

    private static void assertAllContextData(RI_AIEmailComposerPayload payload) {
        System.assertNotEquals(0, payload.context.size(), 'Context should contain multiple objects');
        assertContextObjects(payload);
        assertOptionalContextObject(payload, 'tasks', 'Tasks');
        assertOptionalContextObject(payload, 'call_logs', 'Call logs');
        assertOptionalContextObject(payload, 'emails', 'Emails');
        assertOptionalContextObject(payload, 'sms_events', 'SMS');
    }
}
