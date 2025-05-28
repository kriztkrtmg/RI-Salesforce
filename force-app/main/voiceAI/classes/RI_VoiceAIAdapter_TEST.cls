@isTest
private class RI_VoiceAIAdapter_TEST {
    // Mock for successful webhook response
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

    // Mock for failed webhook response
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

    @isTest
    static void testSendWebhookSuccess() {
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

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
        payload.insured_phone_number = '9596979899';
        payload.insured_email_id = 'some.test.account@example.com';
        payload.cancellation_date = '2025-01-01';
        payload.cancellation_reason = 'Other';
        payload.email_sent = 'Y';
        payload.email_sent_date = '2025-01-01';
        payload.notice = 'Test Notice';
        payload.task_comments = 'Test Comments';

        Test.startTest();
        RI_VoiceAIResponseWrapper response = RI_VoiceAIAdapter.sendWebhook(payload);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(true, response.success, 'Response should be successful');
        System.assertEquals('Webhook call successful', response.message, 'Message should be "Webhook call successful"');
        System.assertEquals('CA999', response.callSid, 'Call SID should be "CA999"');
        System.assertEquals('conv-001', response.conversation_id, 'Conversation ID should be "conv-001"');
    }

    @isTest
    static void testSendWebhookThrowsVoiceAIException() {
        Test.setMock(HttpCalloutMock.class, new ErrorMock());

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
        payload.insured_phone_number = '9596979899';
        payload.insured_email_id = 'some.test.account@example.com';
        payload.cancellation_date = '2025-01-01';
        payload.cancellation_reason = 'Other';
        payload.email_sent = 'Y';
        payload.email_sent_date = '2025-01-01';
        payload.notice = 'Test Notice';
        payload.task_comments = 'Test Comments';

        Test.startTest();
        try {
            RI_VoiceAIAdapter.sendWebhook(payload);
            System.assert(false, 'Expected VoiceAIException to be thrown');
        } catch (RI_VoiceAIAdapter.VoiceAIException e) {
            System.assert(e.getMessage().contains('Error'), 'Expected error message in exception');
        }
        Test.stopTest();
    }

    @isTest
    static void testSendWebhookNullPayload() {
        Test.startTest();
        try {
            RI_VoiceAIAdapter.sendWebhook(null);
            System.assert(false, 'Expected VoiceAIException to be thrown');
        } catch (RI_VoiceAIAdapter.VoiceAIException e) {
            System.assert(e.getMessage().contains('Payload cannot be null'), 'Expected error message in exception');
        }
        Test.stopTest();
    }
}
