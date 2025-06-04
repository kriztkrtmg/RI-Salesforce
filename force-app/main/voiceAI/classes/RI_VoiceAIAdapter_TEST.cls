/**
 * @testclass RI_VoiceAIAdapter_TEST
 * @description
 * Unit tests for the RI_VoiceAIAdapter class, validating various webhook call scenarios.
 *
 * Test Scenarios Covered:
 * - ✅ Successful HTTP callout with 200 status
 * - ✅ Successful HTTP callout with 201 status
 * - ❌ HTTP callout error (500) and exception validation
 * - ❌ Empty HTTP response body
 * - ❌ Null payload validation
 * - ❌ Callout exception (e.g., timeout, system error)
 *
 * Each test uses a dedicated mock implementation of the HttpCalloutMock interface.
 */
@isTest
private class RI_VoiceAIAdapter_TEST {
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
         * body with success status, message, callSid, and conversation_id.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 200 status and a valid response body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(
                '{"success": true, "message": "Webhook call successful", "callSid": "CA999", "conversation_id": "conv-001"}'
            );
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
         * It returns a JSON-formatted body with success status, message, callSid, and conversation_id.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 201 status and a valid response body.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(
                '{"success": true, "message": "Webhook call created", "callSid": "CA999", "conversation_id": "conv-001"}'
            );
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
         * It returns a JSON-formatted body with a failure status and error message.
         *
         * @param req The simulated `HTTPRequest` object received during the test callout.
         * @return `HttpResponse` The mocked HTTP response containing a 500 status and failure message.
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"success": false, "message": "Failure"}');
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
        RI_VoiceAIPayloadFactory.VoiceAIPayload payload = buildValidPayload();

        Test.startTest();
        RI_VoiceAIResponseWrapper response = RI_VoiceAIAdapter.sendWebhook(payload);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(true, response.success, 'Expected success = true');
        System.assertEquals('Webhook call successful', response.message, 'Unexpected message');
        System.assertEquals('CA999', response.callSid, 'Unexpected callSid');
        System.assertEquals('conv-001', response.conversation_id, 'Unexpected conversation ID');
    }

    /**
     * @testmethod
     * @description
     * Tests successful webhook call with HTTP 201 response.
     */
    @isTest
    static void testSendWebhookSuccess201() {
        Test.setMock(HttpCalloutMock.class, new CreatedMock());
        RI_VoiceAIPayloadFactory.VoiceAIPayload payload = buildValidPayload();

        Test.startTest();
        RI_VoiceAIResponseWrapper response = RI_VoiceAIAdapter.sendWebhook(payload);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(true, response.success, 'Expected success = true');
        System.assertEquals('Webhook call created', response.message, 'Unexpected message');
        System.assertEquals('CA999', response.callSid, 'Unexpected callSid');
        System.assertEquals('conv-001', response.conversation_id, 'Unexpected conversation ID');
    }

    /**
     * @testmethod
     * @description
     * Tests that VoiceAIException is thrown for HTTP error (500).
     */
    @isTest
    static void testSendWebhookThrowsVoiceAIException() {
        Test.setMock(HttpCalloutMock.class, new ErrorMock());
        RI_VoiceAIPayloadFactory.VoiceAIPayload payload = buildValidPayload();

        Test.startTest();
        try {
            RI_VoiceAIAdapter.sendWebhook(payload);
            System.assert(false, 'Expected VoiceAIException to be thrown');
        } catch (RI_VoiceAIAdapter.VoiceAIException e) {
            System.assert(e.getMessage().contains('HTTP 500'), 'Expected HTTP status in error message');
            System.assert(e.getMessage().contains('Internal Server Error'), 'Expected status message in error');
            System.assert(e.getMessage().contains('Failure'), 'Expected response body in error');
        }
        Test.stopTest();
    }

    /**
     * @testmethod
     * @description
     * Tests that VoiceAIException is thrown when response body is empty.
     */
    @isTest
    static void testSendWebhookEmptyResponse() {
        Test.setMock(HttpCalloutMock.class, new EmptyResponseMock());
        RI_VoiceAIPayloadFactory.VoiceAIPayload payload = buildValidPayload();

        Test.startTest();
        try {
            RI_VoiceAIAdapter.sendWebhook(payload);
            System.assert(false, 'Expected VoiceAIException to be thrown');
        } catch (RI_VoiceAIAdapter.VoiceAIException e) {
            System.assertEquals(
                'Empty response body received from Voice AI service',
                e.getMessage(),
                'Expected empty response error'
            );
        }
        Test.stopTest();
    }

    /**
     * @testmethod
     * @description
     * Tests that VoiceAIException is thrown when input payload is null.
     */
    @isTest
    static void testSendWebhookNullPayload() {
        Test.startTest();
        try {
            RI_VoiceAIAdapter.sendWebhook(null);
            System.assert(false, 'Expected VoiceAIException to be thrown');
        } catch (RI_VoiceAIAdapter.VoiceAIException e) {
            System.assertEquals('Payload cannot be null', e.getMessage(), 'Expected null payload error');
        }
        Test.stopTest();
    }

    /**
     * @testmethod
     * @description
     * Tests that a general exception during callout is handled and wrapped in VoiceAIException.
     */
    @isTest
    static void testSendWebhookGeneralException() {
        Test.setMock(HttpCalloutMock.class, new ExceptionMock());
        RI_VoiceAIPayloadFactory.VoiceAIPayload payload = buildValidPayload();

        Test.startTest();
        try {
            RI_VoiceAIAdapter.sendWebhook(payload);
            System.assert(false, 'Expected VoiceAIException to be thrown');
        } catch (RI_VoiceAIAdapter.VoiceAIException e) {
            System.assert(e.getMessage().startsWith('Error sending webhook:'), 'Expected error message prefix');
            System.assert(
                e.getMessage().contains('Simulated callout exception'),
                'Expected original exception message'
            );
        }
        Test.stopTest();
    }

    /**
     * @helper
     * @description
     * Returns a valid mock VoiceAIPayload instance for testing.
     *
     * @return RI_VoiceAIPayloadFactory.VoiceAIPayload
     */
    private static RI_VoiceAIPayloadFactory.VoiceAIPayload buildValidPayload() {
        RI_VoiceAIPayloadFactory.VoiceAIPayload payload = new RI_VoiceAIPayloadFactory.VoiceAIPayload();
        payload.policy_number = 'POL-123';
        payload.policy_status = 'Active';
        payload.carrier_name = 'Test Carrier';
        payload.coverage_type = 'Homeowners';
        payload.payment_link = 'https://payment.example.com';
        payload.payment_method = 'Credit Card';
        payload.pay_mode = 'Monthly';
        payload.branch_name = 'Test Branch';
        payload.insured_name = 'Test Account';
        payload.insured_phone_number = '+19596979899';
        payload.insured_email_id = 'some.test.account@example.com';
        payload.cancellation_date = '2025-01-01';
        payload.cancellation_reason = 'Other';
        payload.email_sent = 'Y';
        payload.email_sent_date = '2025-01-01';
        payload.notice = 'Test Notice';
        payload.task_comments = 'Test Comments';
        return payload;
    }
}
