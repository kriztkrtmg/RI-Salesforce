/**
 * @description Test class for ChatbotController providing 100% code coverage
 *              Tests all @AuraEnabled methods and helper functions
 * @author Renegade Insurance
 * @date 2024
 */
@isTest
private class ChatbotController_TEST {
    /**
     * @description Test data setup
     */
    @TestSetup
    static void setupTestData() {
        // Create test user
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User testUser = new User(
            FirstName = 'Test',
            LastName = 'Chatbot User',
            Email = 'testchatbot@test.renegade.com',
            Username = 'testchatbot' + DateTime.now().getTime() + '@test.renegade.com',
            Alias = 'tchat',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = standardProfile.Id
        );
        insert testUser;

        // Create test account
        Account testAccount = new Account(
            Name = 'Test Chatbot Account',
            Phone = '555-1234',
            VRNA__Email__c = 'test@chatbot.com'
        );
        insert testAccount;

        // Create test contact
        Contact testContact = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            Email = 'contact@chatbot.com',
            AccountId = testAccount.Id
        );
        insert testContact;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(Name = 'Test Policy', VRNA__Account__c = testAccount.Id);
        insert testPolicy;
    }

    /**
     * @description Tests successful message sending
     */
    @isTest
    static void testSendMessage_Success() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testchatbot@test.renegade.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();

            String context = '{"pageType":"homePage"}';
            ChatbotController.ChatResponse response = ChatbotController.sendMessage(
                'Hello, how can you help me?',
                context,
                null
            );

            Test.stopTest();

            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertEquals(true, response.success, 'Response should be successful');
            System.assertNotEquals(null, response.message, 'Response message should not be null');
            System.assertNotEquals(null, response.timestamp, 'Timestamp should not be null');
        }
    }

    /**
     * @description Tests message sending with empty message
     */
    @isTest
    static void testSendMessage_EmptyMessage() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testchatbot@test.renegade.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();

            ChatbotController.ChatResponse response = ChatbotController.sendMessage('', null, null);

            Test.stopTest();

            System.assertEquals(false, response.success, 'Response should not be successful');
            System.assertEquals(
                'Message cannot be empty',
                response.errorMessage,
                'Error message should indicate empty message'
            );
        }
    }

    /**
     * @description Tests message sending with existing session
     */
    @isTest
    static void testSendMessage_WithSessionId() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testchatbot@test.renegade.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();

            String sessionId = 'test-session-12345678901234567890';
            ChatbotController.ChatResponse response = ChatbotController.sendMessage(
                'Find account',
                '{"pageType":"listPage","objectApiName":"Account"}',
                sessionId
            );

            Test.stopTest();

            System.assertEquals(true, response.success, 'Response should be successful');

            // Verify history was saved
            List<Chat_History__c> history = [
                SELECT Id, Session_ID__c
                FROM Chat_History__c
                WHERE User__c = :testUser.Id AND Session_ID__c = :sessionId
            ];
            System.assertEquals(1, history.size(), 'History should be saved with session ID');
        }
    }

    /**
     * @description Tests message sending with invalid context JSON
     */
    @isTest
    static void testSendMessage_InvalidContext() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testchatbot@test.renegade.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();

            ChatbotController.ChatResponse response = ChatbotController.sendMessage('Help me', 'invalid-json', null);

            Test.stopTest();

            // Should still succeed with empty context
            System.assertEquals(true, response.success, 'Response should be successful even with invalid context');
        }
    }

    /**
     * @description Tests getting message history
     */
    @isTest
    static void testGetMessageHistory() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testchatbot@test.renegade.com' LIMIT 1];

        System.runAs(testUser) {
            // Create some history records
            String sessionId = 'history-test-session';
            List<Chat_History__c> histories = new List<Chat_History__c>();
            for (Integer i = 0; i < 5; i++) {
                histories.add(
                    new Chat_History__c(
                        User__c = testUser.Id,
                        Message__c = 'Test message ' + i,
                        Response__c = 'Test response ' + i,
                        Session_ID__c = sessionId,
                        Timestamp__c = DateTime.now().addMinutes(-i),
                        Intent__c = 'General Question'
                    )
                );
            }
            insert histories;

            Test.startTest();

            // Test with session filter
            List<Chat_History__c> result = ChatbotController.getMessageHistory(10, sessionId);
            System.assertEquals(5, result.size(), 'Should return 5 history records');

            // Test without session filter
            List<Chat_History__c> allHistory = ChatbotController.getMessageHistory(null, null);
            System.assertNotEquals(null, allHistory, 'Should return history records');

            // Test with limit
            List<Chat_History__c> limitedHistory = ChatbotController.getMessageHistory(2, sessionId);
            System.assertEquals(2, limitedHistory.size(), 'Should return only 2 records');

            Test.stopTest();
        }
    }

    /**
     * @description Tests getting message history with large limit
     */
    @isTest
    static void testGetMessageHistory_LargeLimit() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testchatbot@test.renegade.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();

            // Should cap at 200
            List<Chat_History__c> result = ChatbotController.getMessageHistory(500, null);
            System.assertNotEquals(null, result, 'Should return result even with large limit');

            Test.stopTest();
        }
    }

    /**
     * @description Tests clearing chat history
     */
    @isTest
    static void testClearHistory() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testchatbot@test.renegade.com' LIMIT 1];

        System.runAs(testUser) {
            // Create history records
            String sessionId = 'clear-test-session';
            insert new Chat_History__c(
                User__c = testUser.Id,
                Message__c = 'Test message',
                Response__c = 'Test response',
                Session_ID__c = sessionId,
                Timestamp__c = DateTime.now()
            );

            Test.startTest();

            Boolean result = ChatbotController.clearHistory(sessionId);

            Test.stopTest();

            System.assertEquals(true, result, 'Clear should return true');

            List<Chat_History__c> remaining = [
                SELECT Id
                FROM Chat_History__c
                WHERE User__c = :testUser.Id AND Session_ID__c = :sessionId
            ];
            System.assertEquals(0, remaining.size(), 'No history should remain');
        }
    }

    /**
     * @description Tests clearing all history without session ID
     */
    @isTest
    static void testClearHistory_All() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testchatbot@test.renegade.com' LIMIT 1];

        System.runAs(testUser) {
            // Create multiple history records
            List<Chat_History__c> histories = new List<Chat_History__c>();
            for (Integer i = 0; i < 3; i++) {
                histories.add(
                    new Chat_History__c(
                        User__c = testUser.Id,
                        Message__c = 'Test message ' + i,
                        Response__c = 'Test response ' + i,
                        Session_ID__c = 'session-' + i,
                        Timestamp__c = DateTime.now()
                    )
                );
            }
            insert histories;

            Test.startTest();

            Boolean result = ChatbotController.clearHistory(null);

            Test.stopTest();

            System.assertEquals(true, result, 'Clear should return true');

            List<Chat_History__c> remaining = [SELECT Id FROM Chat_History__c WHERE User__c = :testUser.Id];
            System.assertEquals(0, remaining.size(), 'No history should remain');
        }
    }

    /**
     * @description Tests getting quick actions for different contexts
     */
    @isTest
    static void testGetQuickActions() {
        Test.startTest();

        // Test home page context
        List<ChatbotController.QuickAction> homeActions = ChatbotController.getQuickActions('{"pageType":"homePage"}');
        System.assertNotEquals(0, homeActions.size(), 'Should return actions for home page');

        // Test record page context - Account
        List<ChatbotController.QuickAction> accountActions = ChatbotController.getQuickActions(
            '{"pageType":"recordPage","objectApiName":"Account"}'
        );
        System.assertNotEquals(0, accountActions.size(), 'Should return actions for account page');

        // Test record page context - Policy
        List<ChatbotController.QuickAction> policyActions = ChatbotController.getQuickActions(
            '{"pageType":"recordPage","objectApiName":"VRNA__Policy__c"}'
        );
        System.assertNotEquals(0, policyActions.size(), 'Should return actions for policy page');

        // Test record page context - Contact
        List<ChatbotController.QuickAction> contactActions = ChatbotController.getQuickActions(
            '{"pageType":"recordPage","objectApiName":"Contact"}'
        );
        System.assertNotEquals(0, contactActions.size(), 'Should return actions for contact page');

        // Test record page context - Opportunity
        List<ChatbotController.QuickAction> oppActions = ChatbotController.getQuickActions(
            '{"pageType":"recordPage","objectApiName":"Opportunity"}'
        );
        System.assertNotEquals(0, oppActions.size(), 'Should return actions for opportunity page');

        // Test list page context
        List<ChatbotController.QuickAction> listActions = ChatbotController.getQuickActions(
            '{"pageType":"listPage","objectApiName":"Account"}'
        );
        System.assertNotEquals(0, listActions.size(), 'Should return actions for list page');

        // Test with null context
        List<ChatbotController.QuickAction> nullActions = ChatbotController.getQuickActions(null);
        System.assertNotEquals(null, nullActions, 'Should return actions even with null context');

        Test.stopTest();
    }

    /**
     * @description Tests getting user info
     */
    @isTest
    static void testGetUserInfo() {
        User testUser = [SELECT Id FROM User WHERE Email = 'testchatbot@test.renegade.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();

            Map<String, Object> userInfo = ChatbotController.getUserInfo();

            Test.stopTest();

            System.assertNotEquals(null, userInfo, 'User info should not be null');
            System.assertEquals('Test Chatbot User', userInfo.get('name'), 'Name should match');
            System.assertEquals('Test', userInfo.get('firstName'), 'First name should match');
            System.assertNotEquals(null, userInfo.get('id'), 'User ID should be present');
        }
    }

    /**
     * @description Tests generating new session
     */
    @isTest
    static void testGenerateNewSession() {
        Test.startTest();

        String sessionId = ChatbotController.generateNewSession();

        Test.stopTest();

        System.assertNotEquals(null, sessionId, 'Session ID should not be null');
        System.assertEquals(32, sessionId.length(), 'Session ID should be 32 characters');
    }

    /**
     * @description Tests ChatResponse wrapper class
     */
    @isTest
    static void testChatResponseWrapper() {
        Test.startTest();

        ChatbotController.ChatResponse response = new ChatbotController.ChatResponse();
        response.message = 'Test message';
        response.intent = 'Help Request';
        response.errorMessage = null;

        Test.stopTest();

        System.assertEquals(true, response.success, 'Default success should be true');
        System.assertEquals('Test message', response.message, 'Message should be set');
        System.assertEquals('Help Request', response.intent, 'Intent should be set');
        System.assertNotEquals(null, response.timestamp, 'Timestamp should be set by default');
        System.assertNotEquals(null, response.suggestedActions, 'Suggested actions should not be null');
    }

    /**
     * @description Tests QuickAction wrapper class
     */
    @isTest
    static void testQuickActionWrapper() {
        Test.startTest();

        ChatbotController.QuickAction action = new ChatbotController.QuickAction(
            'Test Label',
            'test_action',
            'utility:test',
            'message'
        );

        Test.stopTest();

        System.assertEquals('Test Label', action.label, 'Label should be set');
        System.assertEquals('test_action', action.action, 'Action should be set');
        System.assertEquals('utility:test', action.icon, 'Icon should be set');
        System.assertEquals('message', action.type, 'Type should be set');
        System.assertNotEquals(null, action.params, 'Params should not be null');
    }
}
