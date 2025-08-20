/**
 * @description Test class for RI_ServiceCopilotPayload
 */
@IsTest
private class RI_ServiceCopilotPayload_TEST {
    @IsTest
    static void testDefaultConstructor() {
        // When
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();

        // Then
        System.assertEquals(null, payload.user_intent, 'User intent should be null');
        System.assertEquals(null, payload.user_role, 'User role should be null');
        System.assertEquals(null, payload.triggered_from, 'Triggered from should be null');
        System.assertNotEquals(null, payload.context, 'Context should not be null');
        System.assertEquals(0, payload.context.size(), 'Context should be empty');
        System.assertEquals(false, payload.isValid(), 'Payload should not be valid');
    }

    @IsTest
    static void testConstructorWithUserIntentAndTriggeredFrom() {
        // Given
        String userIntent = 'Analyze customer account and suggest next actions';
        String triggeredFrom = 'Account';

        // When
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload(userIntent, triggeredFrom);

        // Then
        System.assertEquals(userIntent, payload.user_intent, 'User intent should match');
        System.assertNotEquals(null, payload.user_role, 'User role should not be null');
        System.assertEquals(triggeredFrom, payload.triggered_from, 'Triggered from should match');
        System.assertNotEquals(null, payload.context, 'Context should not be null');
        System.assertEquals(0, payload.context.size(), 'Context should be empty');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testAddContextObject() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        String contextKey = 'account';
        Map<String, Object> contextObject = new Map<String, Object>{ 'name' => 'Test Account', 'type' => 'Customer' };

        // When
        payload.addContextObject(contextKey, contextObject);

        // Then
        System.assertEquals(1, payload.context.size(), 'Context should have one object');
        System.assert(payload.context.containsKey(contextKey), 'Context should contain the key');
        System.assertEquals(contextObject, payload.context.get(contextKey), 'Context object should match');
    }

    @IsTest
    static void testAddMultipleContextObjects() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        Map<String, Object> accountData = new Map<String, Object>{ 'name' => 'Test Account', 'type' => 'Customer' };
        Map<String, Object> policyData = new Map<String, Object>{ 'number' => 'POL-123', 'status' => 'Active' };

        // When
        payload.addContextObject('account', accountData);
        payload.addContextObject('policy', policyData);

        // Then
        System.assertEquals(2, payload.context.size(), 'Context should have two objects');
        System.assert(payload.context.containsKey('account'), 'Context should contain account key');
        System.assert(payload.context.containsKey('policy'), 'Context should contain policy key');
        System.assertEquals(accountData, payload.context.get('account'), 'Account data should match');
        System.assertEquals(policyData, payload.context.get('policy'), 'Policy data should match');
    }

    @IsTest
    static void testAddContextObjectWithBlankKey() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        String contextKey = '';
        Map<String, Object> contextObject = new Map<String, Object>{ 'name' => 'Test Account' };

        // When
        payload.addContextObject(contextKey, contextObject);

        // Then
        System.assertEquals(0, payload.context.size(), 'Context should remain empty');
    }

    @IsTest
    static void testAddContextObjectWithNullKey() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        String contextKey = null;
        Map<String, Object> contextObject = new Map<String, Object>{ 'name' => 'Test Account' };

        // When
        payload.addContextObject(contextKey, contextObject);

        // Then
        System.assertEquals(0, payload.context.size(), 'Context should remain empty');
    }

    @IsTest
    static void testAddContextObjectWithNullObject() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        String contextKey = 'account';
        Object contextObject = null;

        // When
        payload.addContextObject(contextKey, contextObject);

        // Then
        System.assertEquals(0, payload.context.size(), 'Context should remain empty');
    }

    @IsTest
    static void testIsValidWithValidPayload() {
        // Given
        String userIntent = 'Analyze customer account';
        String triggeredFrom = 'Account';
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload(userIntent, triggeredFrom);

        // When
        Boolean isValid = payload.isValid();

        // Then
        System.assertEquals(true, isValid, 'Payload should be valid');
    }

    @IsTest
    static void testIsValidWithNullUserIntent() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        payload.user_role = 'User';
        payload.triggered_from = 'Account';

        // When
        Boolean isValid = payload.isValid();

        // Then
        System.assertEquals(false, isValid, 'Payload should not be valid with null user intent');
    }

    @IsTest
    static void testIsValidWithEmptyUserIntent() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        payload.user_intent = '';
        payload.user_role = 'User';
        payload.triggered_from = 'Account';

        // When
        Boolean isValid = payload.isValid();

        // Then
        System.assertEquals(false, isValid, 'Payload should not be valid with empty user intent');
    }

    @IsTest
    static void testIsValidWithWhitespaceUserIntent() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        payload.user_intent = '   ';
        payload.user_role = 'User';
        payload.triggered_from = 'Account';

        // When
        Boolean isValid = payload.isValid();

        // Then
        System.assertEquals(false, isValid, 'Payload should not be valid with whitespace user intent');
    }

    @IsTest
    static void testIsValidWithNullUserRole() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        payload.user_intent = 'Analyze customer account';
        payload.triggered_from = 'Account';

        // When
        Boolean isValid = payload.isValid();

        // Then
        System.assertEquals(false, isValid, 'Payload should not be valid with null user role');
    }

    @IsTest
    static void testIsValidWithEmptyUserRole() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        payload.user_intent = 'Analyze customer account';
        payload.user_role = '';
        payload.triggered_from = 'Account';

        // When
        Boolean isValid = payload.isValid();

        // Then
        System.assertEquals(false, isValid, 'Payload should not be valid with empty user role');
    }

    @IsTest
    static void testIsValidWithWhitespaceUserRole() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        payload.user_intent = 'Analyze customer account';
        payload.user_role = '   ';
        payload.triggered_from = 'Account';

        // When
        Boolean isValid = payload.isValid();

        // Then
        System.assertEquals(false, isValid, 'Payload should not be valid with whitespace user role');
    }

    @IsTest
    static void testIsValidWithNullTriggeredFrom() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        payload.user_intent = 'Analyze customer account';
        payload.user_role = 'User';

        // When
        Boolean isValid = payload.isValid();

        // Then
        System.assertEquals(false, isValid, 'Payload should not be valid with null triggered from');
    }

    @IsTest
    static void testIsValidWithEmptyTriggeredFrom() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        payload.user_intent = 'Analyze customer account';
        payload.user_role = 'User';
        payload.triggered_from = '';

        // When
        Boolean isValid = payload.isValid();

        // Then
        System.assertEquals(false, isValid, 'Payload should not be valid with empty triggered from');
    }

    @IsTest
    static void testIsValidWithWhitespaceTriggeredFrom() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();
        payload.user_intent = 'Analyze customer account';
        payload.user_role = 'User';
        payload.triggered_from = '   ';

        // When
        Boolean isValid = payload.isValid();

        // Then
        System.assertEquals(false, isValid, 'Payload should not be valid with whitespace triggered from');
    }

    @IsTest
    static void testIsValidWithBothNullFields() {
        // Given
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload();

        // When
        Boolean isValid = payload.isValid();

        // Then
        System.assertEquals(false, isValid, 'Payload should not be valid with null fields');
    }

    @IsTest
    static void testComplexPayloadScenario() {
        // Given
        String userIntent = 'Analyze customer account and suggest next actions';
        String triggeredFrom = 'Account';
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload(userIntent, triggeredFrom);

        // Add various context objects
        Map<String, Object> accountData = new Map<String, Object>{
            'name' => 'Test Account',
            'type' => 'Customer',
            'industry' => 'Insurance'
        };
        Map<String, Object> policyData = new Map<String, Object>{
            'number' => 'POL-123',
            'status' => 'Active',
            'premium' => 1000.00
        };
        List<Object> taskData = new List<Object>{
            new Map<String, Object>{ 'subject' => 'Follow up call', 'status' => 'Open' },
            new Map<String, Object>{ 'subject' => 'Policy review', 'status' => 'Completed' }
        };

        // When
        payload.addContextObject('account', accountData);
        payload.addContextObject('policy', policyData);
        payload.addContextObject('tasks', taskData);

        // Then
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
        System.assertEquals(3, payload.context.size(), 'Context should have three objects');
        System.assert(payload.context.containsKey('account'), 'Context should contain account');
        System.assert(payload.context.containsKey('policy'), 'Context should contain policy');
        System.assert(payload.context.containsKey('tasks'), 'Context should contain tasks');

        // Verify account data
        Map<String, Object> retrievedAccountData = (Map<String, Object>) payload.context.get('account');
        System.assertEquals('Test Account', retrievedAccountData.get('name'), 'Account name should match');
        System.assertEquals('Customer', retrievedAccountData.get('type'), 'Account type should match');
        System.assertEquals('Insurance', retrievedAccountData.get('industry'), 'Account industry should match');

        // Verify policy data
        Map<String, Object> retrievedPolicyData = (Map<String, Object>) payload.context.get('policy');
        System.assertEquals('POL-123', retrievedPolicyData.get('number'), 'Policy number should match');
        System.assertEquals('Active', retrievedPolicyData.get('status'), 'Policy status should match');
        System.assertEquals(1000.00, retrievedPolicyData.get('premium'), 'Policy premium should match');

        // Verify task data
        List<Object> retrievedTaskData = (List<Object>) payload.context.get('tasks');
        System.assertEquals(2, retrievedTaskData.size(), 'Should have two tasks');

        Map<String, Object> firstTask = (Map<String, Object>) retrievedTaskData[0];
        System.assertEquals('Follow up call', firstTask.get('subject'), 'First task subject should match');
        System.assertEquals('Open', firstTask.get('status'), 'First task status should match');

        Map<String, Object> secondTask = (Map<String, Object>) retrievedTaskData[1];
        System.assertEquals('Policy review', secondTask.get('subject'), 'Second task subject should match');
        System.assertEquals('Completed', secondTask.get('status'), 'Second task status should match');
    }
}
