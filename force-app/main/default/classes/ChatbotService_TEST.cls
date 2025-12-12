/**
 * @description Test class for ChatbotService providing 100% code coverage
 *              Tests intent classification, message processing, and AI integration
 * @author Renegade Insurance
 * @date 2024
 */
@isTest
private class ChatbotService_TEST {
    /**
     * @description Mock class for HTTP callouts
     */
    private class MockHttpResponse implements HttpCalloutMock {
        private Integer statusCode;
        private String responseBody;

        public MockHttpResponse(Integer statusCode, String responseBody) {
            this.statusCode = statusCode;
            this.responseBody = responseBody;
        }

        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(this.statusCode);
            res.setBody(this.responseBody);
            res.setHeader('Content-Type', 'application/json');
            return res;
        }
    }

    /**
     * @description Test data setup
     */
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(
            Name = 'Chatbot Test Account',
            Phone = '555-9876',
            VRNA__Email__c = 'chatbot.test@example.com'
        );
        insert testAccount;

        // Create test contact
        Contact testContact = new Contact(
            FirstName = 'Chatbot',
            LastName = 'Test Contact',
            Email = 'chatbot.contact@example.com',
            AccountId = testAccount.Id
        );
        insert testContact;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Chatbot Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Policy_Number__c = 'POL-12345'
        );
        insert testPolicy;

        // Create test opportunity
        Opportunity testOpp = new Opportunity(
            Name = 'Chatbot Test Opportunity',
            AccountId = testAccount.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addMonths(1)
        );
        insert testOpp;

        // Create test task
        Task testTask = new Task(Subject = 'Test Task for Chatbot', Status = 'Not Started', Priority = 'Normal');
        insert testTask;
    }

    /**
     * @description Tests intent classification for record lookup
     */
    @isTest
    static void testClassifyIntent_RecordLookup() {
        Test.startTest();

        System.assertEquals('Record Lookup', ChatbotService.classifyIntent('find my account'));
        System.assertEquals('Record Lookup', ChatbotService.classifyIntent('show me the contact'));
        System.assertEquals('Record Lookup', ChatbotService.classifyIntent('lookup policy'));
        System.assertEquals('Record Lookup', ChatbotService.classifyIntent('search for John'));
        System.assertEquals('Record Lookup', ChatbotService.classifyIntent('where is the record'));

        Test.stopTest();
    }

    /**
     * @description Tests intent classification for navigation
     */
    @isTest
    static void testClassifyIntent_Navigation() {
        Test.startTest();

        System.assertEquals('Navigation', ChatbotService.classifyIntent('go to accounts'));
        System.assertEquals('Navigation', ChatbotService.classifyIntent('navigate to reports'));
        System.assertEquals('Navigation', ChatbotService.classifyIntent('open dashboard'));
        System.assertEquals('Navigation', ChatbotService.classifyIntent('take me to settings'));
        System.assertEquals('Navigation', ChatbotService.classifyIntent('how do i get to policies'));

        Test.stopTest();
    }

    /**
     * @description Tests intent classification for help requests
     */
    @isTest
    static void testClassifyIntent_HelpRequest() {
        Test.startTest();

        System.assertEquals('Help Request', ChatbotService.classifyIntent('help me'));
        System.assertEquals('Help Request', ChatbotService.classifyIntent('how do i create a case'));
        System.assertEquals('Help Request', ChatbotService.classifyIntent('how to update record'));
        System.assertEquals('Help Request', ChatbotService.classifyIntent('what is a policy'));
        System.assertEquals('Help Request', ChatbotService.classifyIntent('explain the process'));

        Test.stopTest();
    }

    /**
     * @description Tests intent classification for data queries
     */
    @isTest
    static void testClassifyIntent_DataQuery() {
        Test.startTest();

        System.assertEquals('Data Query', ChatbotService.classifyIntent('how many accounts'));
        System.assertEquals('Data Query', ChatbotService.classifyIntent('count my opportunities'));
        System.assertEquals('Data Query', ChatbotService.classifyIntent('total policies'));
        System.assertEquals('Data Query', ChatbotService.classifyIntent('list all tasks'));
        System.assertEquals('Data Query', ChatbotService.classifyIntent('recent policies'));

        Test.stopTest();
    }

    /**
     * @description Tests intent classification for action requests
     */
    @isTest
    static void testClassifyIntent_ActionRequest() {
        Test.startTest();

        System.assertEquals('Action Request', ChatbotService.classifyIntent('create new account'));
        System.assertEquals('Action Request', ChatbotService.classifyIntent('add a contact'));
        System.assertEquals('Action Request', ChatbotService.classifyIntent('update the record'));
        System.assertEquals('Action Request', ChatbotService.classifyIntent('delete this task'));
        System.assertEquals('Action Request', ChatbotService.classifyIntent('send email to client'));

        Test.stopTest();
    }

    /**
     * @description Tests intent classification for general questions
     */
    @isTest
    static void testClassifyIntent_GeneralQuestion() {
        Test.startTest();

        System.assertEquals('General Question', ChatbotService.classifyIntent('hello'));
        System.assertEquals('General Question', ChatbotService.classifyIntent('thanks'));
        System.assertEquals('General Question', ChatbotService.classifyIntent('good morning'));

        Test.stopTest();
    }

    /**
     * @description Tests intent classification with empty/null input
     */
    @isTest
    static void testClassifyIntent_Empty() {
        Test.startTest();

        System.assertEquals('Unknown', ChatbotService.classifyIntent(''));
        System.assertEquals('Unknown', ChatbotService.classifyIntent(null));

        Test.stopTest();
    }

    /**
     * @description Tests message processing for record lookup
     */
    @isTest
    static void testProcessMessage_RecordLookup() {
        Test.startTest();

        Map<String, Object> context = new Map<String, Object>{ 'pageType' => 'homePage' };

        ChatbotService.ChatResult result = ChatbotService.processMessage('find Chatbot Test Account', context);

        Test.stopTest();

        System.assertEquals(true, result.success, 'Result should be successful');
        System.assertEquals('Record Lookup', result.intent, 'Intent should be Record Lookup');
        System.assertNotEquals(null, result.response, 'Response should not be null');
    }

    /**
     * @description Tests message processing for record lookup with no results
     */
    @isTest
    static void testProcessMessage_RecordLookup_NoResults() {
        Test.startTest();

        ChatbotService.ChatResult result = ChatbotService.processMessage(
            'find xyz nonexistent record 999',
            new Map<String, Object>()
        );

        Test.stopTest();

        System.assertEquals(true, result.success, 'Result should be successful');
        System.assertNotEquals(null, result.response, 'Response should not be null');
    }

    /**
     * @description Tests message processing for navigation
     */
    @isTest
    static void testProcessMessage_Navigation() {
        Test.startTest();

        // Test various navigation intents
        ChatbotService.ChatResult accountNav = ChatbotService.processMessage(
            'go to accounts',
            new Map<String, Object>()
        );
        System.assertEquals('Navigation', accountNav.intent, 'Intent should be Navigation');

        ChatbotService.ChatResult contactNav = ChatbotService.processMessage(
            'navigate to contacts',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, contactNav.response, 'Response should not be null');

        ChatbotService.ChatResult policyNav = ChatbotService.processMessage('open policies', new Map<String, Object>());
        System.assertNotEquals(null, policyNav.response, 'Response should not be null');

        ChatbotService.ChatResult reportNav = ChatbotService.processMessage('go to reports', new Map<String, Object>());
        System.assertNotEquals(null, reportNav.response, 'Response should not be null');

        ChatbotService.ChatResult dashboardNav = ChatbotService.processMessage(
            'navigate to dashboards',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, dashboardNav.response, 'Response should not be null');

        ChatbotService.ChatResult settingsNav = ChatbotService.processMessage(
            'go to settings',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, settingsNav.response, 'Response should not be null');

        ChatbotService.ChatResult genericNav = ChatbotService.processMessage(
            'navigate to somewhere',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, genericNav.response, 'Response should not be null');

        Test.stopTest();
    }

    /**
     * @description Tests message processing for help requests
     */
    @isTest
    static void testProcessMessage_HelpRequest() {
        Test.startTest();

        // Test account creation help
        ChatbotService.ChatResult accountHelp = ChatbotService.processMessage(
            'how do i create an account',
            new Map<String, Object>()
        );
        System.assertEquals('Help Request', accountHelp.intent, 'Intent should be Help Request');
        System.assert(
            accountHelp.response.contains('account') || accountHelp.response.contains('Account'),
            'Response should mention account'
        );

        // Test contact creation help
        ChatbotService.ChatResult contactHelp = ChatbotService.processMessage(
            'help me create a contact',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, contactHelp.response, 'Response should not be null');

        // Test policy help
        ChatbotService.ChatResult policyHelp = ChatbotService.processMessage(
            'what is a policy',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, policyHelp.response, 'Response should not be null');

        // Test generic help
        ChatbotService.ChatResult genericHelp = ChatbotService.processMessage(
            'help me with something',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, genericHelp.response, 'Response should not be null');

        Test.stopTest();
    }

    /**
     * @description Tests message processing for data queries
     */
    @isTest
    static void testProcessMessage_DataQuery() {
        Test.startTest();

        // Test opportunity query
        ChatbotService.ChatResult oppQuery = ChatbotService.processMessage(
            'how many opportunities do I have',
            new Map<String, Object>()
        );
        System.assertEquals('Data Query', oppQuery.intent, 'Intent should be Data Query');

        // Test task query
        ChatbotService.ChatResult taskQuery = ChatbotService.processMessage(
            'count my tasks',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, taskQuery.response, 'Response should not be null');

        // Test account query
        ChatbotService.ChatResult accountQuery = ChatbotService.processMessage(
            'how many accounts',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, accountQuery.response, 'Response should not be null');

        // Test policy query
        ChatbotService.ChatResult policyQuery = ChatbotService.processMessage(
            'total policies',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, policyQuery.response, 'Response should not be null');

        // Test generic query
        ChatbotService.ChatResult genericQuery = ChatbotService.processMessage(
            'list all records',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, genericQuery.response, 'Response should not be null');

        Test.stopTest();
    }

    /**
     * @description Tests message processing for action requests
     */
    @isTest
    static void testProcessMessage_ActionRequest() {
        Test.startTest();

        // Test create action
        ChatbotService.ChatResult createAction = ChatbotService.processMessage(
            'create a new record',
            new Map<String, Object>()
        );
        System.assertEquals('Action Request', createAction.intent, 'Intent should be Action Request');

        // Test update action
        ChatbotService.ChatResult updateAction = ChatbotService.processMessage(
            'update this record',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, updateAction.response, 'Response should not be null');

        // Test delete action
        ChatbotService.ChatResult deleteAction = ChatbotService.processMessage(
            'delete the record',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, deleteAction.response, 'Response should not be null');

        // Test email action
        ChatbotService.ChatResult emailAction = ChatbotService.processMessage(
            'send email to contact',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, emailAction.response, 'Response should not be null');

        // Test generic action
        ChatbotService.ChatResult genericAction = ChatbotService.processMessage(
            'make something happen',
            new Map<String, Object>()
        );
        System.assertNotEquals(null, genericAction.response, 'Response should not be null');

        Test.stopTest();
    }

    /**
     * @description Tests message processing for general questions (fallback)
     */
    @isTest
    static void testProcessMessage_GeneralQuestion() {
        Test.startTest();

        // Test greeting
        ChatbotService.ChatResult greeting = ChatbotService.processMessage('hello there', new Map<String, Object>());
        System.assertEquals('General Question', greeting.intent, 'Intent should be General Question');
        System.assertNotEquals(null, greeting.response, 'Response should not be null');

        // Test thanks
        ChatbotService.ChatResult thanks = ChatbotService.processMessage('thank you', new Map<String, Object>());
        System.assertNotEquals(null, thanks.response, 'Response should not be null');

        Test.stopTest();
    }

    /**
     * @description Tests AI callout with mock response
     */
    @isTest
    static void testProcessMessage_WithAI() {
        // Set up mock
        String mockResponse = '{"choices":[{"message":{"content":"This is a test AI response."}}]}';
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse(200, mockResponse));

        Test.startTest();

        // This will attempt AI callout but use fallback since config is not set up
        ChatbotService.ChatResult result = ChatbotService.processMessage(
            'random question about salesforce',
            new Map<String, Object>{ 'pageType' => 'homePage' }
        );

        Test.stopTest();

        System.assertNotEquals(null, result.response, 'Response should not be null');
        System.assertEquals(true, result.success, 'Result should be successful');
    }

    /**
     * @description Tests getting active config
     */
    @isTest
    static void testGetActiveConfig() {
        Test.startTest();

        Chatbot_Config__mdt config = ChatbotService.getActiveConfig();

        Test.stopTest();

        // Config may or may not exist, but method should not throw
        // If test org has the default config, it should return it
    }

    /**
     * @description Tests ChatResult wrapper class
     */
    @isTest
    static void testChatResultWrapper() {
        Test.startTest();

        ChatbotService.ChatResult result = new ChatbotService.ChatResult();
        result.response = 'Test response';
        result.intent = 'General Question';

        Test.stopTest();

        System.assertEquals(true, result.success, 'Default success should be true');
        System.assertEquals('Test response', result.response, 'Response should be set');
        System.assertEquals('General Question', result.intent, 'Intent should be set');
        System.assertNotEquals(null, result.suggestedActions, 'Suggested actions should not be null');
    }

    /**
     * @description Tests process message with null context
     */
    @isTest
    static void testProcessMessage_NullContext() {
        Test.startTest();

        ChatbotService.ChatResult result = ChatbotService.processMessage('help me', null);

        Test.stopTest();

        System.assertEquals(true, result.success, 'Result should be successful');
        System.assertNotEquals(null, result.response, 'Response should not be null');
    }

    /**
     * @description Tests record lookup with short search term
     */
    @isTest
    static void testProcessMessage_RecordLookup_ShortTerm() {
        Test.startTest();

        ChatbotService.ChatResult result = ChatbotService.processMessage('find a', new Map<String, Object>());

        Test.stopTest();

        System.assertNotEquals(null, result.response, 'Response should not be null');
    }
}
