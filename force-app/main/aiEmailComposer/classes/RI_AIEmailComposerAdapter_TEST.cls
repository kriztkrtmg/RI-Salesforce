/**
 * @description Unit tests for the RI_AIEmailComposerAdapter class, validating various webhook call scenarios.
 */
@isTest
private class RI_AIEmailComposerAdapter_TEST {
    /**
     * @innerclass SuccessMock
     * @description
     * Simulates a successful webhook HTTP callout with a 200 OK response.
     */
    private class SuccessMock implements HttpCalloutMock {
        /**
         * @method respond
         * @description
         * Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status, indicating a successful webhook call. It returns a JSON-formatted
         * body with email subject and body.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and a valid response body.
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

    private class SuccessMockUnparsableBody implements HttpCalloutMock {
        /**
         * @method respond
         * @description
         * Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status, indicating a successful webhook call. It returns a JSON-formatted
         * body with email subject and body.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and a valid response body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"error": "Unparsable body"}');
            res.setStatusCode(200);
            return res;
        }
    }

    /**
     * @innerclass CreatedMock
     * @description
     * Simulates a successful webhook HTTP callout with a 201 Created response.
     */
    private class CreatedMock implements HttpCalloutMock {
        /**
         * @method respond
         * @description
         * Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 201 Created status, representing a successful creation of a webhook resource.
         * It returns a JSON-formatted body with email subject and body.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 201 status and a valid response body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('[{"subject": "Welcome Email", "body": "<p>Welcome to our service!</p>"}]');
            res.setStatusCode(201);
            return res;
        }
    }

    /**
     * @innerclass ErrorMock
     * @description
     * Simulates an HTTP 500 Internal Server Error response.
     */
    private class ErrorMock implements HttpCalloutMock {
        /**
         * @method respond
         * @description
         * Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 500 Internal Server Error status, representing a failed webhook call.
         * It returns a JSON-formatted body with an error message.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 500 status and failure message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"error": "Internal server error", "message": "Service temporarily unavailable"}');
            res.setStatusCode(500);
            res.setStatus('Internal Server Error');
            return res;
        }
    }

    /**
     * @innerclass EmptyResponseMock
     * @description
     * Simulates a 200 OK response with an empty body.
     */
    private class EmptyResponseMock implements HttpCalloutMock {
        /**
         * @method respond
         * @description
         * Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status but an empty response body. It is used to test how the system handles
         * cases where the HTTP callout succeeds but returns no content.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status with an empty body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('');
            res.setStatusCode(200);
            return res;
        }
    }

    /**
     * @innerclass EmptyListResponseMock
     * @description
     * Simulates a 200 OK response with an empty list.
     */
    private class EmptyListResponseMock implements HttpCalloutMock {
        /**
         * @method respond
         * @description
         * Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status but an empty list response body. It is used to test how the system handles
         * cases where the HTTP callout succeeds but returns an empty list.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status with an empty list body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('[]');
            res.setStatusCode(200);
            return res;
        }
    }

    /**
     * @innerclass ExceptionMock
     * @description
     * Simulates a thrown exception during an HTTP callout.
     */
    private class ExceptionMock implements HttpCalloutMock {
        /**
         * @method respond
         * @description
         * Implements the `HttpCalloutMock` interface method. This method simulates a scenario
         * where a general exception (specifically a `CalloutException`) is thrown during the HTTP callout.
         * It is used to test the system's ability to handle unexpected runtime errors during external service communication.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` This method does not return a response as it throws an exception.
         * @throws CalloutException Always throws a simulated `CalloutException` with a test error message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException('Simulated callout exception');
        }
    }

    /**
     * @testmethod
     * @description
     * Tests successful webhook call with HTTP 200 response.
     */
    @isTest
    static void testSendWebhookSuccess200() {
        Test.setMock(HttpCalloutMock.class, new SuccessMock());
        RI_AIEmailComposerPayload payload = buildValidPayload();

        Test.startTest();
        RI_AIEmailComposerResponseWrapper response = RI_AIEmailComposerAdapter.sendWebhook(payload);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals('Policy Renewal Reminder', response.subject, 'Expected subject to match');
        System.assertEquals(
            '<p>Dear valued customer,</p><p>Your policy is due for renewal.</p>',
            response.body,
            'Expected body to match'
        );
        System.assertEquals(true, response.isValid(), 'Response should be valid');
    }

    /**
     * @testmethod
     * @description
     * Tests successful webhook call with HTTP 201 response.
     */
    @isTest
    static void testSendWebhookSuccess201() {
        Test.setMock(HttpCalloutMock.class, new CreatedMock());
        RI_AIEmailComposerPayload payload = buildValidPayload();

        Test.startTest();
        RI_AIEmailComposerResponseWrapper response = RI_AIEmailComposerAdapter.sendWebhook(payload);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals('Welcome Email', response.subject, 'Expected subject to match');
        System.assertEquals('<p>Welcome to our service!</p>', response.body, 'Expected body to match');
        System.assertEquals(true, response.isValid(), 'Response should be valid');
    }

    /**
     * @testmethod
     * @description
     * Tests that AIEmailComposerException is thrown for HTTP error (500).
     */
    @isTest
    static void testSendWebhookThrowsAIEmailComposerException() {
        Test.setMock(HttpCalloutMock.class, new ErrorMock());
        RI_AIEmailComposerPayload payload = buildValidPayload();

        Test.startTest();
        try {
            RI_AIEmailComposerAdapter.sendWebhook(payload);
            System.assert(false, 'Expected AIEmailComposerException to be thrown');
        } catch (RI_AIEmailComposerAdapter.AIEmailComposerException e) {
            System.assert(e.getMessage().contains('HTTP 500'), 'Expected HTTP status in error message');
            System.assert(e.getMessage().contains('Internal Server Error'), 'Expected status message in error');
            System.assert(
                e.getMessage().contains('Service temporarily unavailable'),
                'Expected response body in error'
            );
        }
        Test.stopTest();
    }

    /**
     * @testmethod
     * @description
     * Tests that AIEmailComposerException is thrown when response body is empty.
     */
    @isTest
    static void testSendWebhookEmptyResponse() {
        Test.setMock(HttpCalloutMock.class, new EmptyResponseMock());
        RI_AIEmailComposerPayload payload = buildValidPayload();

        Test.startTest();
        try {
            RI_AIEmailComposerAdapter.sendWebhook(payload);
            System.assert(false, 'Expected AIEmailComposerException to be thrown');
        } catch (RI_AIEmailComposerAdapter.AIEmailComposerException e) {
            System.assertEquals(
                'Empty response body received from AI Email Composer service',
                e.getMessage(),
                'Expected empty response error'
            );
        }
        Test.stopTest();
    }

    /**
     * @testmethod
     * @description
     * Tests that AIEmailComposerException is thrown when response body is unparsable.
     */
    @isTest
    static void testSendWebhookUnparsableBody() {
        Test.setMock(HttpCalloutMock.class, new SuccessMockUnparsableBody());
        RI_AIEmailComposerPayload payload = buildValidPayload();

        Test.startTest();
        try {
            RI_AIEmailComposerAdapter.sendWebhook(payload);
            System.assert(false, 'Expected AIEmailComposerException to be thrown');
        } catch (RI_AIEmailComposerAdapter.AIEmailComposerException e) {
            System.assert(
                e.getMessage().contains('Error parsing AI Email Composer response'),
                'Expected parsing error message. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    /**
     * @testmethod
     * @description
     * Tests that AIEmailComposerException is thrown when response list is empty.
     */
    @isTest
    static void testSendWebhookEmptyListResponse() {
        Test.setMock(HttpCalloutMock.class, new EmptyListResponseMock());
        RI_AIEmailComposerPayload payload = buildValidPayload();

        Test.startTest();
        try {
            RI_AIEmailComposerAdapter.sendWebhook(payload);
            System.assert(false, 'Expected AIEmailComposerException to be thrown');
        } catch (RI_AIEmailComposerAdapter.AIEmailComposerException e) {
            System.assertEquals(
                'No response data received from AI Email Composer service',
                e.getMessage(),
                'Expected empty list response error'
            );
        }
        Test.stopTest();
    }

    /**
     * @testmethod
     * @description
     * Tests that AIEmailComposerException is thrown when input payload is null.
     */
    @isTest
    static void testSendWebhookNullPayload() {
        Test.startTest();
        try {
            RI_AIEmailComposerAdapter.sendWebhook(null);
            System.assert(false, 'Expected AIEmailComposerException to be thrown');
        } catch (RI_AIEmailComposerAdapter.AIEmailComposerException e) {
            System.assertEquals('Payload cannot be null', e.getMessage(), 'Expected null payload error');
        }
        Test.stopTest();
    }

    /**
     * @testmethod
     * @description
     * Tests that a general exception during callout is handled and wrapped in AIEmailComposerException.
     */
    @isTest
    static void testSendWebhookGeneralException() {
        Test.setMock(HttpCalloutMock.class, new ExceptionMock());
        RI_AIEmailComposerPayload payload = buildValidPayload();

        Test.startTest();
        try {
            RI_AIEmailComposerAdapter.sendWebhook(payload);
            System.assert(false, 'Expected AIEmailComposerException to be thrown');
        } catch (RI_AIEmailComposerAdapter.AIEmailComposerException e) {
            System.assert(e.getMessage().startsWith('Error sending webhook:'), 'Expected error message prefix');
            System.assert(
                e.getMessage().contains('Simulated callout exception'),
                'Expected original exception message'
            );
        }
        Test.stopTest();
    }

    /**
     * @testmethod
     * @description
     * Tests HTTP 400 Bad Request error handling.
     */
    @isTest
    static void testSendWebhookBadRequest() {
        Test.setMock(HttpCalloutMock.class, new BadRequestMock());
        RI_AIEmailComposerPayload payload = buildValidPayload();

        Test.startTest();
        try {
            RI_AIEmailComposerAdapter.sendWebhook(payload);
            System.assert(false, 'Expected AIEmailComposerException to be thrown');
        } catch (RI_AIEmailComposerAdapter.AIEmailComposerException e) {
            System.assert(e.getMessage().contains('HTTP 400'), 'Expected HTTP status in error message');
            System.assert(e.getMessage().contains('Bad Request'), 'Expected status message in error');
        }
        Test.stopTest();
    }

    /**
     * @testmethod
     * @description
     * Tests HTTP 404 Not Found error handling.
     */
    @isTest
    static void testSendWebhookNotFound() {
        Test.setMock(HttpCalloutMock.class, new NotFoundMock());
        RI_AIEmailComposerPayload payload = buildValidPayload();

        Test.startTest();
        try {
            RI_AIEmailComposerAdapter.sendWebhook(payload);
            System.assert(false, 'Expected AIEmailComposerException to be thrown');
        } catch (RI_AIEmailComposerAdapter.AIEmailComposerException e) {
            System.assert(e.getMessage().contains('HTTP 404'), 'Expected HTTP status in error message');
            System.assert(e.getMessage().contains('Not Found'), 'Expected status message in error');
        }
        Test.stopTest();
    }

    /**
     * @innerclass BadRequestMock
     * @description
     * Simulates an HTTP 400 Bad Request response.
     */
    private class BadRequestMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 400 Bad Request status, representing a failed webhook call due to invalid payload format.
         * It returns a JSON-formatted body with an error message.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 400 status and error message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"error": "Bad Request", "message": "Invalid payload format"}');
            res.setStatusCode(400);
            res.setStatus('Bad Request');
            return res;
        }
    }

    /**
     * @innerclass NotFoundMock
     * @description
     * Simulates an HTTP 404 Not Found response.
     */
    private class NotFoundMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 404 Not Found status, representing a failed webhook call due to an invalid endpoint.
         * It returns a JSON-formatted body with an error message.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 404 status and error message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"error": "Not Found", "message": "Endpoint not found"}');
            res.setStatusCode(404);
            res.setStatus('Not Found');
            return res;
        }
    }

    /**
     * @helper
     * @description
     * Returns a valid mock AIEmailComposerPayload instance for testing.
     *
     * @return RI_AIEmailComposerPayload
     */
    private static RI_AIEmailComposerPayload buildValidPayload() {
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload(
            'Send policy renewal reminder',
            'Dear valued customer,'
        );

        // Add context objects
        payload.addContextObject(
            'policy',
            new Map<String, Object>{ 'policyNumber' => 'POL-123', 'status' => 'Active', 'type' => 'Homeowners' }
        );

        payload.addContextObject(
            'account',
            new Map<String, Object>{ 'accountName' => 'John Doe', 'email' => 'john.doe@example.com' }
        );

        return payload;
    }
}
