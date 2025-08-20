/**
 * @description Test class for RI_AIEmailComposer
 */
@IsTest
private class RI_AIEmailComposer_TEST {
    // Static variables to cache test data IDs and reduce SOQL queries
    private static Id testAccountId;
    private static Id testPolicyId;

    // Mock class to simulate a successful AI Email Composer callout
    private class SuccessMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status, representing a successful AI Email Composer callout.
         * It returns a JSON-formatted body with a mock response.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and mock response.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(
                '[{"subject": "Policy Renewal Reminder", "body": "<p>Dear valued customer,</p><p>Your policy is due for renewal.</p>"}]'
            );
            res.setStatusCode(200);
            return res;
        }
    }

    // Mock class to simulate an AIEmailComposerException
    private class AIEmailComposerExceptionMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 500 Internal Server Error status, representing a failed AI Email Composer callout.
         * It returns a JSON-formatted body with an error message.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 500 status and error message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"error": "Service temporarily unavailable"}');
            res.setStatusCode(500);
            res.setStatus('Internal Server Error');
            return res;
        }
    }

    // Mock class to simulate a general exception
    private class GeneralExceptionMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates a general exception
         * during the AI Email Composer callout.
         * It throws a `CalloutException` with a simulated error message.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and error message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException('Simulated general exception');
        }
    }

    // Mock class to simulate a parse exception by returning malformed JSON
    private class ParseExceptionMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status, representing a malformed JSON response from the AI Email Composer service.
         * It returns a JSON-formatted body that will cause a parse exception.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and malformed JSON body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('invalid json that will cause parse exception');
            res.setStatusCode(200);
            return res;
        }
    }

    // Mock class to simulate an invalid response (null or empty response)
    private class InvalidResponseMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status but returns an invalid response that will fail validation.
         * It returns a JSON-formatted body with null or empty values.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and invalid response body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('[{"subject": null, "body": null}]');
            res.setStatusCode(200);
            return res;
        }
    }

    @TestSetup
    static void setupTestData() {
        // Create test account using RI_TestUtility with minimal additional fields
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.VRNA__Email__c = 'test@example.com';
        testAccount.Phone = '1234567890';
        testAccount.Type = 'Customer';
        testAccount.Industry = 'Insurance';
        testAccount.VRNA__Active__c = 'Yes';
        insert testAccount;
        testAccountId = testAccount.Id;

        // Create test policy using RI_TestUtility with minimal additional fields
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        testPolicy.VRNA__Policy_Number__c = 'POL-123';
        testPolicy.VRNA__Effective_Date__c = System.today();
        testPolicy.VRNA__Expiration_Date__c = System.today().addMonths(12);
        testPolicy.VRNA__Policy_Type__c = 'Homeowners';
        testPolicy.VRNA__Department__c = 'Personal Lines';
        testPolicy.VRNA__Target_Premium__c = 1200;
        testPolicy.VRNA__Annualized_Premium__c = 1200;
        testPolicy.VRNA__Initial_Premium_Amount__c = 1200;
        testPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        testPolicy.VRNA__Branch__c = 'Platform';
        insert testPolicy;
        testPolicyId = testPolicy.Id;
    }

    @IsTest
    static void testGenerateAIContentSuccess() {
        // Given - Test with comprehensive data setup
        String userIntent = 'Send policy renewal reminder';
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When
        Test.startTest();
        RI_AIEmailComposer.AIContentResponse response = RI_AIEmailComposer.generateAIContent(
            userIntent,
            testPolicyId,
            currentEmailDraft
        );
        Test.stopTest();

        // Then
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals('Policy Renewal Reminder', response.subject, 'Subject should match');
        System.assertEquals(
            '<p>Dear valued customer,</p><p>Your policy is due for renewal.</p>',
            response.aiContent,
            'AI content should match'
        );
    }

    @IsTest
    static void testGenerateAIContentWithAIEmailComposerException() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new AIEmailComposerExceptionMock());

        // When/Then
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, testPolicyId, currentEmailDraft);
            System.assert(false, 'Expected exception for AI Email Composer service error');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('AI Email Composer service error'),
                'Should throw AuraHandledException with service error message. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAIContentWithGeneralException() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new GeneralExceptionMock());

        // When/Then
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, testPolicyId, currentEmailDraft);
            System.assert(false, 'Expected exception for general error');
        } catch (AuraHandledException e) {
            Boolean isValidError =
                e.getMessage().contains('Error generating AI content') ||
                e.getMessage().contains('AI Email Composer service error');
            System.assert(
                isValidError,
                'Should throw AuraHandledException with valid error message. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAIContentWithParseException() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new ParseExceptionMock());

        // When/Then
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, testPolicyId, currentEmailDraft);
            System.assert(false, 'Expected exception for parse error');
        } catch (AuraHandledException e) {
            Boolean isValidError =
                e.getMessage().contains('Error generating AI content') ||
                e.getMessage().contains('Error parsing AI Email Composer response') ||
                e.getMessage().contains('AI Email Composer service error');
            System.assert(
                isValidError,
                'Should throw AuraHandledException with valid error message. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAIContentWithInvalidResponse() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new InvalidResponseMock());

        // When/Then
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, testPolicyId, currentEmailDraft);
            System.assert(false, 'Expected exception for invalid response');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('Invalid response from AI Email Composer service'),
                'Should throw AuraHandledException with invalid response message. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testAIContentResponseConstructor() {
        // Given
        List<Map<String, Object>> testCases = new List<Map<String, Object>>{
            new Map<String, Object>{ 'aiContent' => '<p>Test content</p>', 'subject' => 'Test Subject' },
            new Map<String, Object>{ 'aiContent' => null, 'subject' => null }
        };

        // When/Then - Test constructor with various inputs
        for (Map<String, Object> testCase : testCases) {
            String aiContent = (String) testCase.get('aiContent');
            String subject = (String) testCase.get('subject');

            RI_AIEmailComposer.AIContentResponse response = new RI_AIEmailComposer.AIContentResponse(
                aiContent,
                subject
            );

            System.assertEquals(aiContent, response.aiContent, 'AI content should match');
            System.assertEquals(subject, response.subject, 'Subject should match');
        }
    }
}
