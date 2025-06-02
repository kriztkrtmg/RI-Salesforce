/**
 * @testclass RI_VoiceAIAdapter_TEST
 * @description
 * Unit tests for the RI_VoiceAIAdapter class. Verifies the success and failure paths for webhook calls.
 * Includes test coverage for:
 * - Successful HTTP callout with 2xx status codes
 * - HTTP callout error response
 * - Empty response body handling
 * - Null payload validation
 * - Timeout handling
 * - General exception handling
 */
@isTest
private class RI_VoiceAIAdapter_TEST {
    /**
     * @description
     * Mock class for simulating a successful webhook response with 200 status.
     */
    private class SuccessMock implements HttpCalloutMock {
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
     * @description
     * Mock class for simulating a successful webhook response with 201 status.
     */
    private class CreatedMock implements HttpCalloutMock {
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
     * @description
     * Mock class for simulating a failed webhook response.
     */
    private class ErrorMock implements HttpCalloutMock {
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
     * @description
     * Mock class for simulating an empty response body.
     */
    private class EmptyResponseMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('');
            res.setStatusCode(200);
            return res;
        }
    }

    /**
     * @description
     * Mock class for simulating a general exception during HTTP callout.
     */
    private class ExceptionMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException('Simulated callout exception');
        }
    }

    /**
     * @test
     * @description
     * Verifies that the webhook call returns a valid response when successful with 200 status.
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
     * @test
     * @description
     * Verifies that the webhook call returns a valid response when successful with 201 status.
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
     * @test
     * @description
     * Verifies that a VoiceAIException is thrown on HTTP error response.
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
     * @test
     * @description
     * Verifies that a VoiceAIException is thrown when the response body is empty.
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
     * @test
     * @description
     * Verifies that a VoiceAIException is thrown when the input payload is null.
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
     * @test
     * @description
     * Verifies that a VoiceAIException is thrown when a general exception occurs during the callout.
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
     * Creates and returns a valid instance of VoiceAIPayload for testing purposes.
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
