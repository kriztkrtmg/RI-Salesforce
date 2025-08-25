/**
 * @description Test class for RI_ServiceCopilotAdapter
 */
@IsTest
private class RI_ServiceCopilotAdapter_TEST {
    // Mock class to simulate a successful webhook callout
    private class SuccessMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status, representing a successful webhook callout.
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

    // Mock class to simulate a 201 Created response
    private class Success201Mock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 201 Created status, representing a successful webhook callout.
         * It returns a JSON-formatted body with a mock response.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 201 status and mock response.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(
                '[{"summary": "Customer has multiple active policies and recent call activity", "next_best_action": "Schedule follow-up call to discuss policy renewal options"}]'
            );
            res.setStatusCode(201);
            return res;
        }
    }

    // Mock class to simulate a 400 Bad Request response
    private class BadRequestMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 400 Bad Request status, representing a failed webhook callout.
         * It returns a JSON-formatted body with an error message.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 400 status and error message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"error": "Bad Request - Invalid payload"}');
            res.setStatusCode(400);
            res.setStatus('Bad Request');
            return res;
        }
    }

    // Mock class to simulate a 404 Not Found response
    private class NotFoundMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 404 Not Found status, representing a failed webhook callout.
         * It returns a JSON-formatted body with an error message.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 404 status and error message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"error": "Endpoint not found"}');
            res.setStatusCode(404);
            res.setStatus('Not Found');
            return res;
        }
    }

    // Mock class to simulate a 500 Internal Server Error response
    private class ServerErrorMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 500 Internal Server Error status, representing a failed webhook callout.
         * It returns a JSON-formatted body with an error message.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 500 status and error message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"error": "Internal Server Error"}');
            res.setStatusCode(500);
            res.setStatus('Internal Server Error');
            return res;
        }
    }

    // Mock class to simulate an empty response body
    private class EmptyResponseMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status but an empty response body.
         * It returns an empty response body.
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

    // Mock class to simulate an empty list response
    private class EmptyListResponseMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates an HTTP response
         * with a 200 OK status but an empty list response body.
         * It returns an empty list response body.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and empty list body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('[]');
            res.setStatusCode(200);
            return res;
        }
    }

    // Mock class to simulate a general exception
    private class GeneralExceptionMock implements HttpCalloutMock {
        /**
         * @description Implements the `HttpCalloutMock` interface method. This method simulates a general exception
         * during the webhook callout.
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
         * with a 200 OK status, representing a malformed JSON response from the service.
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

    @IsTest
    static void testSendWebhookSuccess200() {
        // Given
        RI_ServiceCopilotPayload payload = createTestPayload();

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        // When
        Test.startTest();
        RI_ServiceCopilotResponseWrapper response = RI_ServiceCopilotAdapter.sendWebhook(payload);
        Test.stopTest();

        // Then
        System.assertNotEquals(null, response, 'Response should not be null');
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
        System.assertEquals(true, response.isValid(), 'Response should be valid');
    }

    @IsTest
    static void testSendWebhookSuccess201() {
        // Given
        RI_ServiceCopilotPayload payload = createTestPayload();

        Test.setMock(HttpCalloutMock.class, new Success201Mock());

        // When
        Test.startTest();
        RI_ServiceCopilotResponseWrapper response = RI_ServiceCopilotAdapter.sendWebhook(payload);
        Test.stopTest();

        // Then
        System.assertNotEquals(null, response, 'Response should not be null');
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
        System.assertEquals(true, response.isValid(), 'Response should be valid');
    }

    @IsTest
    static void testSendWebhookBadRequest() {
        // Given
        RI_ServiceCopilotPayload payload = createTestPayload();

        Test.setMock(HttpCalloutMock.class, new BadRequestMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilotAdapter.sendWebhook(payload);
            System.assert(false, 'Expected ServiceCopilotException for bad request');
        } catch (RI_ServiceCopilotAdapter.ServiceCopilotException e) {
            System.assert(
                e.getMessage().contains('HTTP 400'),
                'Should throw ServiceCopilotException with 400 error. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testSendWebhookNotFound() {
        // Given
        RI_ServiceCopilotPayload payload = createTestPayload();

        Test.setMock(HttpCalloutMock.class, new NotFoundMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilotAdapter.sendWebhook(payload);
            System.assert(false, 'Expected ServiceCopilotException for not found');
        } catch (RI_ServiceCopilotAdapter.ServiceCopilotException e) {
            System.assert(
                e.getMessage().contains('HTTP 404'),
                'Should throw ServiceCopilotException with 404 error. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testSendWebhookServerError() {
        // Given
        RI_ServiceCopilotPayload payload = createTestPayload();

        Test.setMock(HttpCalloutMock.class, new ServerErrorMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilotAdapter.sendWebhook(payload);
            System.assert(false, 'Expected ServiceCopilotException for server error');
        } catch (RI_ServiceCopilotAdapter.ServiceCopilotException e) {
            System.assert(
                e.getMessage().contains('HTTP 500'),
                'Should throw ServiceCopilotException with 500 error. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testSendWebhookEmptyResponse() {
        // Given
        RI_ServiceCopilotPayload payload = createTestPayload();

        Test.setMock(HttpCalloutMock.class, new EmptyResponseMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilotAdapter.sendWebhook(payload);
            System.assert(false, 'Expected ServiceCopilotException for empty response');
        } catch (RI_ServiceCopilotAdapter.ServiceCopilotException e) {
            System.assert(
                e.getMessage().contains('Empty response body'),
                'Should throw ServiceCopilotException for empty response. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testSendWebhookEmptyListResponse() {
        // Given
        RI_ServiceCopilotPayload payload = createTestPayload();

        Test.setMock(HttpCalloutMock.class, new EmptyListResponseMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilotAdapter.sendWebhook(payload);
            System.assert(false, 'Expected ServiceCopilotException for empty list response');
        } catch (RI_ServiceCopilotAdapter.ServiceCopilotException e) {
            System.assert(
                e.getMessage().contains('No response data'),
                'Should throw ServiceCopilotException for empty list response. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testSendWebhookNullPayload() {
        // Given
        RI_ServiceCopilotPayload payload = null;

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilotAdapter.sendWebhook(payload);
            System.assert(false, 'Expected ServiceCopilotException for null payload');
        } catch (RI_ServiceCopilotAdapter.ServiceCopilotException e) {
            System.assert(
                e.getMessage().contains('Payload cannot be null'),
                'Should throw ServiceCopilotException for null payload. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testSendWebhookGeneralException() {
        // Given
        RI_ServiceCopilotPayload payload = createTestPayload();

        Test.setMock(HttpCalloutMock.class, new GeneralExceptionMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilotAdapter.sendWebhook(payload);
            System.assert(false, 'Expected ServiceCopilotException for general exception');
        } catch (RI_ServiceCopilotAdapter.ServiceCopilotException e) {
            System.assert(
                e.getMessage().contains('Error sending webhook'),
                'Should throw ServiceCopilotException for general exception. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testSendWebhookThrowsServiceCopilotException() {
        // Given
        RI_ServiceCopilotPayload payload = createTestPayload();

        Test.setMock(HttpCalloutMock.class, new ParseExceptionMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilotAdapter.sendWebhook(payload);
            System.assert(false, 'Expected ServiceCopilotException for parse exception');
        } catch (RI_ServiceCopilotAdapter.ServiceCopilotException e) {
            System.assert(
                e.getMessage().contains('Error parsing Service Copilot response'),
                'Should throw ServiceCopilotException for parse exception. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testSendWebhookUnparsableBody() {
        // Given
        RI_ServiceCopilotPayload payload = createTestPayload();

        Test.setMock(HttpCalloutMock.class, new ParseExceptionMock());

        // When/Then
        Test.startTest();
        try {
            RI_ServiceCopilotAdapter.sendWebhook(payload);
            System.assert(false, 'Expected ServiceCopilotException for unparsable body');
        } catch (RI_ServiceCopilotAdapter.ServiceCopilotException e) {
            System.assert(
                e.getMessage().contains('Error parsing Service Copilot response'),
                'Should throw ServiceCopilotException for unparsable body. Actual: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    /**
     * @description Helper method to create a test payload for testing.
     * @return RI_ServiceCopilotPayload A test payload.
     */
    private static RI_ServiceCopilotPayload createTestPayload() {
        RI_ServiceCopilotPayload payload = new RI_ServiceCopilotPayload(
            'Analyze customer account and suggest next actions',
            'Account'
        );
        payload.addContextObject('account', new Map<String, Object>{ 'name' => 'Test Account', 'type' => 'Customer' });
        return payload;
    }
}
