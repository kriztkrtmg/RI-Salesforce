@IsTest
private class RI_AIEmailComposerPayload_TEST {
    @IsTest
    static void testDefaultConstructor() {
        // When
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();

        // Then
        System.assertEquals(null, payload.user_intent, 'User intent should be null');
        System.assertEquals(null, payload.user_role, 'User role should be null');
        System.assertEquals(null, payload.current_email_draft, 'Current email draft should be null');
        System.assertNotEquals(null, payload.context, 'Context should be initialized');
        System.assertEquals(0, payload.context.size(), 'Context should be empty');
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid with null fields');
    }

    @IsTest
    static void testConstructorWithAllFields() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String currentEmailDraft = 'Dear valued customer,';

        // When
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload(userIntent, currentEmailDraft);

        // Then
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should be automatically retrieved');
        System.assertNotEquals('', payload.user_role, 'User role should not be empty');
        System.assertEquals(currentEmailDraft, payload.current_email_draft, 'Current email draft should match');
        System.assertNotEquals(null, payload.context, 'Context should be initialized');
        System.assertEquals(0, payload.context.size(), 'Context should be empty');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid with all required fields');
    }

    @IsTest
    static void testConstructorWithNullEmailDraft() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String currentEmailDraft = null;

        // When
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload(userIntent, currentEmailDraft);

        // Then
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should be automatically retrieved');
        System.assertNotEquals('', payload.user_role, 'User role should not be empty');
        System.assertEquals('', payload.current_email_draft, 'Current email draft should be empty string when null');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid with required fields');
    }

    @IsTest
    static void testAddContextObject() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        String contextKey = 'policy';
        Object contextObject = new Map<String, Object>{ 'policyNumber' => 'POL-123', 'status' => 'Active' };

        // When
        payload.addContextObject(contextKey, contextObject);

        // Then
        System.assertEquals(1, payload.context.size(), 'Context should have one object');
        System.assert(payload.context.containsKey(contextKey), 'Context should contain the key');
        System.assertEquals(contextObject, payload.context.get(contextKey), 'Context object should match');
    }

    @IsTest
    static void testAddContextObjectWithNullKey() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        String contextKey = null;
        Object contextObject = new Map<String, Object>{ 'policyNumber' => 'POL-123' };

        // When
        payload.addContextObject(contextKey, contextObject);

        // Then
        System.assertEquals(0, payload.context.size(), 'Context should remain empty with null key');
    }

    @IsTest
    static void testAddContextObjectWithBlankKey() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        String contextKey = '';
        Object contextObject = new Map<String, Object>{ 'policyNumber' => 'POL-123' };

        // When
        payload.addContextObject(contextKey, contextObject);

        // Then
        System.assertEquals(0, payload.context.size(), 'Context should remain empty with blank key');
    }

    @IsTest
    static void testAddContextObjectWithNullObject() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        String contextKey = 'policy';
        Object contextObject = null;

        // When
        payload.addContextObject(contextKey, contextObject);

        // Then
        System.assertEquals(0, payload.context.size(), 'Context should remain empty with null object');
    }

    @IsTest
    static void testAddMultipleContextObjects() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();

        // When
        payload.addContextObject('policy', new Map<String, Object>{ 'policyNumber' => 'POL-123' });
        payload.addContextObject('account', new Map<String, Object>{ 'accountName' => 'Test Account' });
        payload.addContextObject('task', new Map<String, Object>{ 'taskId' => 'TASK-456' });

        // Then
        System.assertEquals(3, payload.context.size(), 'Context should have three objects');
        System.assert(payload.context.containsKey('policy'), 'Context should contain policy key');
        System.assert(payload.context.containsKey('account'), 'Context should contain account key');
        System.assert(payload.context.containsKey('task'), 'Context should contain task key');
    }

    @IsTest
    static void testIsValidWithValidPayload() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        payload.user_intent = 'Send policy renewal reminder';
        payload.user_role = 'Agent';

        // When/Then
        System.assertEquals(true, payload.isValid(), 'Payload should be valid with required fields');
    }

    @IsTest
    static void testIsValidWithNullUserIntent() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        payload.user_intent = null;
        payload.user_role = 'Agent';

        // When/Then
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid with null user intent');
    }

    @IsTest
    static void testIsValidWithEmptyUserIntent() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        payload.user_intent = '';
        payload.user_role = 'Agent';

        // When/Then
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid with empty user intent');
    }

    @IsTest
    static void testIsValidWithWhitespaceUserIntent() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        payload.user_intent = '   ';
        payload.user_role = 'Agent';

        // When/Then
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid with whitespace user intent');
    }

    @IsTest
    static void testIsValidWithNullUserRole() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        payload.user_intent = 'Send policy renewal reminder';
        payload.user_role = null;

        // When/Then
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid with null user role');
    }

    @IsTest
    static void testIsValidWithEmptyUserRole() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        payload.user_intent = 'Send policy renewal reminder';
        payload.user_role = '';

        // When/Then
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid with empty user role');
    }

    @IsTest
    static void testIsValidWithWhitespaceUserRole() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        payload.user_intent = 'Send policy renewal reminder';
        payload.user_role = '  ';

        // When/Then
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid with whitespace user role');
    }

    @IsTest
    static void testIsValidWithBothNullFields() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        payload.user_intent = null;
        payload.user_role = null;

        // When/Then
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid with both null fields');
    }

    @IsTest
    static void testIsValidWithCurrentEmailDraftOnly() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        payload.user_intent = null;
        payload.user_role = null;
        payload.current_email_draft = 'Some email content';

        // When/Then
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid with only email draft');
    }

    @IsTest
    static void testIsValidWithContextOnly() {
        // Given
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload();
        payload.user_intent = null;
        payload.user_role = null;
        payload.addContextObject('policy', new Map<String, Object>());

        // When/Then
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid with only context');
    }

    @IsTest
    static void testComplexPayloadScenario() {
        // Given
        String userIntent = 'Compose follow-up email for policy inquiry';
        String currentEmailDraft = 'Thank you for your inquiry about our policy options.';

        // When
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload(userIntent, currentEmailDraft);

        // Add context objects
        payload.addContextObject(
            'policy',
            new Map<String, Object>{ 'policyNumber' => 'POL-789', 'type' => 'Homeowners', 'premium' => 1200.00 }
        );

        payload.addContextObject(
            'account',
            new Map<String, Object>{
                'accountName' => 'John Doe',
                'email' => 'john.doe@example.com',
                'phone' => '+1234567890'
            }
        );

        payload.addContextObject(
            'interaction',
            new Map<String, Object>{
                'lastContact' => '2024-01-15',
                'notes' => 'Customer interested in bundling policies'
            }
        );

        // Then
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should be automatically retrieved');
        System.assertNotEquals('', payload.user_role, 'User role should not be empty');
        System.assertEquals(currentEmailDraft, payload.current_email_draft, 'Current email draft should match');
        System.assertEquals(3, payload.context.size(), 'Context should have three objects');
        System.assertEquals(true, payload.isValid(), 'Complex payload should be valid');

        // Verify context objects
        Map<String, Object> policyContext = (Map<String, Object>) payload.context.get('policy');
        System.assertEquals('POL-789', policyContext.get('policyNumber'), 'Policy number should match');
        System.assertEquals('Homeowners', policyContext.get('type'), 'Policy type should match');

        Map<String, Object> accountContext = (Map<String, Object>) payload.context.get('account');
        System.assertEquals('John Doe', accountContext.get('accountName'), 'Account name should match');
    }
}
