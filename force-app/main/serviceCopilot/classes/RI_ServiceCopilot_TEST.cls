/**
 * @description Test class for RI_ServiceCopilot
 */
@IsTest
private class RI_ServiceCopilot_TEST {
    // Static variables to cache test data IDs and reduce SOQL queries
    private static Id testAccountId;
    private static Id testPolicyId;
    private static Id testTaskId;

    // Mock class to simulate a successful Service Copilot callout
    private class SuccessMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status, representing a successful Service Copilot callout.
         * It returns a JSON-formatted body with a mock response.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and mock response.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(
                '[{"summary": "Customer has multiple active policies and recent call activity", "next_best_action": "Schedule follow-up call to discuss policy renewal options"}]'
            );
            res.setStatusCode(200);
            return res;
        }
    }

    // Mock class to simulate a ServiceCopilotException
    private class ServiceCopilotExceptionMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 500 Internal Server Error status, representing a failed Service Copilot callout.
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
         * during the Service Copilot callout.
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
         * with a 200 OK status, representing a malformed JSON response from the Service Copilot service.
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
            res.setBody('[{"summary": null, "next_best_action": null}]');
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
        System.debug('Setup - testAccountId: [' + testAccountId + ']');

        // Create test policy using RI_TestUtility with minimal additional fields
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        testPolicy.VRNA__Policy_Number__c = 'POL-123';
        testPolicy.VRNA__Effective_Date__c = System.today();
        testPolicy.VRNA__Expiration_Date__c = System.today().addYears(1);
        testPolicy.VRNA__Status__c = 'Active';
        // Ensure the policy is properly linked to the account
        testPolicy.VRNA__Account__c = testAccount.Id;
        insert testPolicy;
        testPolicyId = testPolicy.Id;
        System.debug('Setup - testPolicyId: [' + testPolicyId + ']');

        // Create test task
        Task testTask = RI_TestUtility.createTask(testPolicy.Id);
        testTask.Subject = 'Follow up on policy renewal';
        testTask.Status = 'Open';
        testTask.Priority = 'Normal';
        testTask.Type = 'Call';
        insert testTask;
        testTaskId = testTask.Id;
        System.debug('Setup - testTaskId: [' + testTaskId + ']');
    }

    @IsTest
    static void testGenerateAssistanceSuccess() {
        // Given
        String userIntent = 'Analyze customer account and suggest next actions';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When
        Test.startTest();
        RI_ServiceCopilot.ServiceCopilotResponse response = RI_ServiceCopilot.generateAssistance(
            userIntent,
            triggeredFrom,
            recordId
        );
        Test.stopTest();

        // Then
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.summary, 'Summary should not be null');
        System.assertNotEquals(null, response.next_best_action, 'Next best action should not be null');
        System.assertEquals(
            'Customer has multiple active policies and recent call activity',
            response.summary,
            'Summary should match expected value'
        );
        System.assertEquals(
            'Schedule follow-up call to discuss policy renewal options',
            response.next_best_action,
            'Next best action should match expected value'
        );
    }

    @IsTest
    static void testGenerateAssistanceWithServiceCopilotException() {
        // Given
        String userIntent = 'Analyze customer account and suggest next actions';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        Test.setMock(HttpCalloutMock.class, new ServiceCopilotExceptionMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilot.generateAssistance(userIntent, triggeredFrom, recordId);
            System.assert(false, 'Expected exception for Service Copilot service error');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('Service Copilot service error'),
                'Should throw AuraHandledException with service error message. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAssistanceWithGeneralException() {
        // Given
        String userIntent = 'Analyze customer account and suggest next actions';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        Test.setMock(HttpCalloutMock.class, new GeneralExceptionMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilot.generateAssistance(userIntent, triggeredFrom, recordId);
            System.assert(false, 'Expected exception for general error');
        } catch (AuraHandledException e) {
            Boolean isValidError =
                e.getMessage().contains('Error generating AI assistance') ||
                e.getMessage().contains('Service Copilot service error');
            System.assert(
                isValidError,
                'Should throw AuraHandledException with valid error message. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAssistanceWithParseException() {
        // Given
        String userIntent = 'Analyze customer account and suggest next actions';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        Test.setMock(HttpCalloutMock.class, new ParseExceptionMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilot.generateAssistance(userIntent, triggeredFrom, recordId);
            System.assert(false, 'Expected exception for parse error');
        } catch (AuraHandledException e) {
            Boolean isValidError =
                e.getMessage().contains('Error generating AI assistance') ||
                e.getMessage().contains('Error parsing Service Copilot response') ||
                e.getMessage().contains('Service Copilot service error');
            System.assert(
                isValidError,
                'Should throw AuraHandledException with valid error message. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAssistanceWithInvalidResponse() {
        // Given
        String userIntent = 'Analyze customer account and suggest next actions';
        String triggeredFrom = 'Account';
        String recordId = testAccountId;

        Test.setMock(HttpCalloutMock.class, new InvalidResponseMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilot.generateAssistance(userIntent, triggeredFrom, recordId);
            System.assert(false, 'Expected exception for invalid response');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('Invalid response from Service Copilot service'),
                'Should throw AuraHandledException with invalid response message. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateAssistanceWithPolicyRecord() {
        // Given
        String userIntent = 'Analyze policy and suggest renewal actions';
        String triggeredFrom = 'Policy';
        String recordId = testPolicyId;

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When
        Test.startTest();
        RI_ServiceCopilot.ServiceCopilotResponse response = RI_ServiceCopilot.generateAssistance(
            userIntent,
            triggeredFrom,
            recordId
        );
        Test.stopTest();

        // Then
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.summary, 'Summary should not be null');
        System.assertNotEquals(null, response.next_best_action, 'Next best action should not be null');
    }

    @IsTest
    static void testGenerateAssistanceWithTaskRecord() {
        // Given
        String userIntent = 'Analyze task and suggest next steps';
        String triggeredFrom = 'Task';
        String recordId = testTaskId;

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When
        Test.startTest();
        RI_ServiceCopilot.ServiceCopilotResponse response = RI_ServiceCopilot.generateAssistance(
            userIntent,
            triggeredFrom,
            recordId
        );
        Test.stopTest();

        // Then
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.summary, 'Summary should not be null');
        System.assertNotEquals(null, response.next_best_action, 'Next best action should not be null');
    }

    @IsTest
    static void testLogFeedbackSuccess() {
        // Given
        Map<String, String> content = new Map<String, String>{
            'intent' => 'Analyze customer account',
            'response' => 'Customer has multiple active policies',
            'additionalComments' => 'Very helpful analysis'
        };
        String feedbackType = 'Positive';

        // Get the account ID directly from the database
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        String recordId = testAccount.Id;

        // When
        System.debug('Test - recordId: [' + recordId + ']');
        System.debug('Test - recordId is null: ' + (recordId == null));
        Test.startTest();
        RI_ServiceCopilot.logFeedback(content, feedbackType, recordId);
        Test.stopTest();

        // Then
        List<Feedback__c> feedbackRecords = [
            SELECT
                Id,
                Feature_Type__c,
                User_Intent__c,
                Response_Content__c,
                Feedback_Type__c,
                Record_ID__c,
                Record_Type__c,
                Additional_Comments__c
            FROM Feedback__c
            WHERE Record_ID__c = :recordId
        ];
        System.assertEquals(1, feedbackRecords.size(), 'Should have created one feedback record');

        Feedback__c feedback = feedbackRecords[0];
        System.assertEquals('Service Copilot', feedback.Feature_Type__c, 'Feature type should match');
        System.assertEquals('Analyze customer account', feedback.User_Intent__c, 'User intent should match');
        System.assertEquals(
            'Customer has multiple active policies',
            feedback.Response_Content__c,
            'Response content should match'
        );
        System.assertEquals('Positive', feedback.Feedback_Type__c, 'Feedback type should match');
        System.assertEquals(recordId, feedback.Record_ID__c, 'Record ID should match');
        System.assertEquals('Account', feedback.Record_Type__c, 'Record type should match');
        System.assertEquals(
            'Very helpful analysis',
            feedback.Additional_Comments__c,
            'Additional comments should match'
        );
    }

    @IsTest
    static void testLogFeedbackWithPolicyRecord() {
        // Given
        Map<String, String> content = new Map<String, String>{
            'intent' => 'Analyze policy',
            'response' => 'Policy is due for renewal',
            'additionalComments' => 'Good policy analysis'
        };
        String feedbackType = 'Positive';

        // Get the policy ID directly from the database
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Policy_Number__c = 'POL-123' LIMIT 1];
        String recordId = testPolicy.Id;

        // When
        Test.startTest();
        RI_ServiceCopilot.logFeedback(content, feedbackType, recordId);
        Test.stopTest();

        // Then
        List<Feedback__c> feedbackRecords = [
            SELECT Id, Record_Type__c
            FROM Feedback__c
            WHERE Record_ID__c = :recordId
        ];
        System.assertEquals(1, feedbackRecords.size(), 'Should have created one feedback record');
        System.assertEquals('VRNA__Policy__c', feedbackRecords[0].Record_Type__c, 'Record type should match policy');
    }

    @IsTest
    static void testLogFeedbackWithTaskRecord() {
        // Given
        Map<String, String> content = new Map<String, String>{
            'intent' => 'Analyze task',
            'response' => 'Task requires follow-up',
            'additionalComments' => 'Task analysis was accurate'
        };
        String feedbackType = 'Positive';

        // Get the task ID directly from the database
        Task testTask = [SELECT Id FROM Task WHERE Subject = 'Follow up on policy renewal' LIMIT 1];
        String recordId = testTask.Id;

        // When
        Test.startTest();
        RI_ServiceCopilot.logFeedback(content, feedbackType, recordId);
        Test.stopTest();

        // Then
        List<Feedback__c> feedbackRecords = [
            SELECT Id, Record_Type__c
            FROM Feedback__c
            WHERE Record_ID__c = :recordId
        ];
        System.assertEquals(1, feedbackRecords.size(), 'Should have created one feedback record');
        System.assertEquals('Task', feedbackRecords[0].Record_Type__c, 'Record type should match task');
    }

    @IsTest
    static void testLogFeedbackWithNegativeFeedback() {
        // Given
        Map<String, String> content = new Map<String, String>{
            'intent' => 'Analyze customer account',
            'response' => 'Incomplete analysis',
            'additionalComments' => 'Missing important details'
        };
        String feedbackType = 'Negative';

        // Get the account ID directly from the database
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        String recordId = testAccount.Id;

        // When
        Test.startTest();
        RI_ServiceCopilot.logFeedback(content, feedbackType, recordId);
        Test.stopTest();

        // Then
        List<Feedback__c> feedbackRecords = [
            SELECT Id, Feedback_Type__c
            FROM Feedback__c
            WHERE Record_ID__c = :recordId AND Feedback_Type__c = 'Negative'
        ];
        System.assertEquals(1, feedbackRecords.size(), 'Should have created one negative feedback record');
    }

    @IsTest
    static void testLogFeedbackWithNullContent() {
        // Given
        Map<String, String> content = null;
        String feedbackType = 'Positive';
        String recordId = testAccountId;

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilot.logFeedback(content, feedbackType, recordId);
            System.assert(false, 'Expected exception for null content');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('Error logging feedback'),
                'Should throw AuraHandledException for null content. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testLogFeedbackWithBlankRecordId() {
        // Given
        Map<String, String> content = new Map<String, String>{
            'intent' => 'Analyze customer account',
            'response' => 'Customer has multiple active policies',
            'additionalComments' => 'Very helpful analysis'
        };
        String feedbackType = 'Positive';
        String recordId = ''; // Blank record ID

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilot.logFeedback(content, feedbackType, recordId);
            System.assert(false, 'Expected exception for blank record ID');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('Error logging feedback'),
                'Should throw AuraHandledException for blank record ID. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testLogFeedbackWithWhitespaceRecordId() {
        // Given
        Map<String, String> content = new Map<String, String>{
            'intent' => 'Analyze customer account',
            'response' => 'Customer has multiple active policies',
            'additionalComments' => 'Very helpful analysis'
        };
        String feedbackType = 'Positive';
        String recordId = '   '; // Whitespace record ID

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilot.logFeedback(content, feedbackType, recordId);
            System.assert(false, 'Expected exception for whitespace record ID');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('Error logging feedback'),
                'Should throw AuraHandledException for whitespace record ID. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testServiceCopilotResponseConstructor() {
        // Given
        List<Map<String, Object>> testCases = new List<Map<String, Object>>{
            new Map<String, Object>{ 'summary' => 'Test summary', 'nextBestAction' => 'Test action' },
            new Map<String, Object>{ 'summary' => null, 'nextBestAction' => null }
        };

        // When/Then - Test constructor with various inputs
        for (Map<String, Object> testCase : testCases) {
            String summary = (String) testCase.get('summary');
            String nextBestAction = (String) testCase.get('nextBestAction');

            RI_ServiceCopilot.ServiceCopilotResponse response = new RI_ServiceCopilot.ServiceCopilotResponse(
                summary,
                nextBestAction
            );

            System.assertEquals(summary, response.summary, 'Summary should match');
            System.assertEquals(nextBestAction, response.next_best_action, 'Next best action should match');
        }
    }
}
