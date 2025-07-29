/**
 * @testclass RI_AIEmailComposer_TEST
 * @description Test class for RI_AIEmailComposer
 */
@IsTest
private class RI_AIEmailComposer_TEST {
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

    // Mock class to simulate a failed AI Email Composer callout
    private class ErrorMock implements HttpCalloutMock {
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

    // Mock class to simulate an empty response
    private class EmptyResponseMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status, representing an empty response from the AI Email Composer service.
         * It returns an empty JSON-formatted body.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and empty body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('');
            res.setStatusCode(200);
            return res;
        }
    }

    // Mock class to simulate an invalid response (missing required fields)
    private class InvalidResponseMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status, representing an invalid response from the AI Email Composer service.
         * It returns a JSON-formatted body with missing required fields.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and invalid response body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('[{"subject": "", "body": ""}]');
            res.setStatusCode(200);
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

    // Mock class to simulate a null response scenario
    private class NullResponseMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status, representing a null response from the AI Email Composer service.
         * It returns a JSON-formatted body with a null value.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and null body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('null');
            res.setStatusCode(200);
            return res;
        }
    }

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
    static void testGenerateAIContentSuccess() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When
        Test.startTest();
        RI_AIEmailComposer.AIContentResponse response = RI_AIEmailComposer.generateAIContent(
            userIntent,
            policyId,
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
    static void testGenerateAIContentWithNullEmailDraft() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = null;

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When
        Test.startTest();
        RI_AIEmailComposer.AIContentResponse response = RI_AIEmailComposer.generateAIContent(
            userIntent,
            policyId,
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
    static void testGenerateAIContentWithEmptyEmailDraft() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = '';

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When
        Test.startTest();
        RI_AIEmailComposer.AIContentResponse response = RI_AIEmailComposer.generateAIContent(
            userIntent,
            policyId,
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
    static void testGenerateAIContentWithNullUserIntent() {
        // Given
        String userIntent = null;
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When/Then - Null user intent should not throw exception immediately, but may fail later
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, policyId, currentEmailDraft);
            // Should not throw exception for null user intent - it's handled gracefully
        } catch (AuraHandledException e) {
            // If an exception is thrown, it should be for a different reason
            System.assert(
                e.getMessage().contains('Error generating AI content'),
                'Should throw AuraHandledException for general error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAIContentWithEmptyUserIntent() {
        // Given
        String userIntent = '';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When/Then - Empty user intent should not throw exception immediately, but may fail later
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, policyId, currentEmailDraft);
            // Should not throw exception for empty user intent - it's handled gracefully
        } catch (AuraHandledException e) {
            // If an exception is thrown, it should be for a different reason
            System.assert(
                e.getMessage().contains('Error generating AI content'),
                'Should throw AuraHandledException for general error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAIContentWithInvalidPolicyId() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType); // Invalid ID
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When/Then - Invalid policy ID should not throw exception, but should handle gracefully
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, policyId, currentEmailDraft);
            // Should not throw exception for invalid policy ID - it's handled gracefully
        } catch (AuraHandledException e) {
            // If an exception is thrown, it should be for a different reason
            System.assert(
                e.getMessage().contains('Error generating AI content'),
                'Should throw AuraHandledException for general error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAIContentWithNullPolicyId() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = null;
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When/Then - Null policy ID should not throw exception, but should handle gracefully
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, policyId, currentEmailDraft);
            // Should not throw exception for null policy ID - it's handled gracefully
        } catch (AuraHandledException e) {
            // If an exception is thrown, it should be for a different reason
            System.assert(
                e.getMessage().contains('Error generating AI content'),
                'Should throw AuraHandledException for general error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAIContentWithAdapterException() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new ErrorMock());

        // When/Then
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, policyId, currentEmailDraft);
            System.assert(false, 'Expected exception for adapter error');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('AI Email Composer service error'),
                'Should throw AuraHandledException with service error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAIContentWithEmptyResponse() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new EmptyResponseMock());

        // When/Then
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, policyId, currentEmailDraft);
            System.assert(false, 'Expected exception for empty response');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('AI Email Composer service error'),
                'Should throw AuraHandledException with service error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAIContentWithInvalidResponse() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new InvalidResponseMock());

        // When/Then
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, policyId, currentEmailDraft);
            System.assert(false, 'Expected exception for invalid response');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('Invalid response from AI Email Composer service'),
                'Should throw AuraHandledException with invalid response error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAIContentWithParseException() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new ParseExceptionMock());

        // When/Then
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, policyId, currentEmailDraft);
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
    static void testGenerateAIContentWithGeneralException() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new GeneralExceptionMock());

        // When/Then
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, policyId, currentEmailDraft);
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
    static void testGenerateAIContentWithNullResponse() {
        // Given
        String userIntent = 'Send policy renewal reminder';
        String policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        String currentEmailDraft = 'Dear valued customer,';

        Test.setMock(HttpCalloutMock.class, new NullResponseMock());

        // When/Then
        Test.startTest();
        try {
            RI_AIEmailComposer.generateAIContent(userIntent, policyId, currentEmailDraft);
            System.assert(false, 'Expected exception for null response');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('AI Email Composer service error'),
                'Should throw AuraHandledException with service error'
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
