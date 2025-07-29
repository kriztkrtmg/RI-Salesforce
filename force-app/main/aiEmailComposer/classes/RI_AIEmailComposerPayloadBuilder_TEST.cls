/**
 * @testclass RI_AIEmailComposerPayloadBuilder_TEST
 * @description Test class for RI_AIEmailComposerPayloadBuilder
 */
@IsTest
private class RI_AIEmailComposerPayloadBuilder_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(
            Name = 'Test Account',
            VRNA__Email__c = 'test@example.com',
            Phone = '1234567890'
        );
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
    static void testBuildPayloadWithoutPolicyId() {
        // Given
        String userIntent = 'Send general email';
        String policyId = null;
        String currentEmailDraft = 'Hello,';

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

        // Context should be empty since no policy ID was provided
        System.assertEquals(0, payload.context.size(), 'Context should be empty when no policy ID provided');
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
        RI_AIEmailComposerPayloadBuilder builder = new RI_AIEmailComposerPayloadBuilder(userIntent, policyId);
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
                policyId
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
            testTasks.add(
                new Task(Subject = 'Test Task ' + i, WhatId = policyId, Status = 'Open', Priority = 'Normal')
            );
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
    static void testBuildPayloadWithInvalidPolicyId() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType); // Invalid ID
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
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');

        // Context should be empty since invalid policy ID was provided
        System.assertEquals(0, payload.context.size(), 'Context should be empty when invalid policy ID provided');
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
}
