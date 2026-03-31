@IsTest
private class RI_EightByEightCallService_TEST {
    // Successful mock with interactionGuid
    private class EightByEightSuccessMock implements HttpCalloutMock {
        /**
         * @description Mock response for successful call
         * @param req The HTTP request
         * @return The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(JSON.serialize(new Map<String, Object>{ 'interactionGuid' => 'guid123', 'message' => 'OK' }));
            return res;
        }
    }

    // Response missing interactionGuid
    private class EightByEightNoGuidMock implements HttpCalloutMock {
        /**
         * @description Mock response for successful call without interactionGuid
         * @param req The HTTP request
         * @return The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(JSON.serialize(new Map<String, Object>{ 'message' => 'OK' }));
            return res;
        }
    }

    // Error mock with status 500
    private class EightByEightErrorMock implements HttpCalloutMock {
        /**
         * @description Mock response for successful call with status 500
         * @param req The HTTP request
         * @return The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('Internal Server Error');
            return res;
        }
    }

    // Simulated callout exception
    private class EightByEightCalloutExceptionMock implements HttpCalloutMock {
        /**
         * @description Mock response for successful call with callout exception
         * @param req The HTTP request
         * @return The HTTP response
         */
        public HttpResponse respond(HttpRequest req) {
            throw new CalloutException('Mocked callout exception');
        }
    }

    private static RI_CallRequestDTO createSampleRequest() {
        User user = new User();
        Account acc = new Account();
        VRNA__Policy__c policy = new VRNA__Policy__c();

        // Simulate the DTO
        RI_CallRequestDTO dto = new RI_CallRequestDTO();
        dto.accountId = acc.Id;
        dto.callSource = 'Risk Review Call';
        dto.contactNumber = acc.Phone;
        dto.policyId = policy.Id;
        dto.queueId = 'QUEUE123';
        dto.agentId = user.Eightx8_Agent_ID__c;

        return dto;
    }

    @IsTest
    static void testMakeCalloutSuccess() {
        Test.setMock(HttpCalloutMock.class, new EightByEightSuccessMock());

        RI_CallRequestDTO request = createSampleRequest();

        Test.startTest();
        RI_EightByEightCallService.makeCallout(request);
        Test.stopTest();

        // Since it's not a DB test, we don't verify actual inserts here
        // Verify no exception was thrown by confirming Limits.getCallouts() > 0
        System.assert(Limits.getCallouts() > 0, 'At least one callout should have been made during makeCallout');
    }

    @IsTest
    static void testMakeCalloutNoInteractionGuid() {
        Test.setMock(HttpCalloutMock.class, new EightByEightNoGuidMock());

        RI_CallRequestDTO request = createSampleRequest();

        Test.startTest();
        try {
            RI_EightByEightCallService.makeCallout(request);
            System.assert(false, 'Expected AuraHandledException due to missing interactionGuid');
        } catch (AuraHandledException e) {
            System.assertEquals(
                true,
                e.getMessage().contains('Please mark yourself available'),
                'Exception message mismatch : ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testMakeCalloutServerError() {
        Test.setMock(HttpCalloutMock.class, new EightByEightErrorMock());

        RI_CallRequestDTO request = createSampleRequest();

        Test.startTest();
        try {
            RI_EightByEightCallService.makeCallout(request);
            System.assert(false, 'Expected AuraHandledException due to 500 error');
        } catch (AuraHandledException e) {
            System.assertEquals(
                true,
                e.getMessage().contains('Call service unavailable'),
                'Exception message mismatch : ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testMakeCalloutCalloutException() {
        Test.setMock(HttpCalloutMock.class, new EightByEightCalloutExceptionMock());

        RI_CallRequestDTO request = createSampleRequest();

        Test.startTest();
        try {
            RI_EightByEightCallService.makeCallout(request);
            System.assert(false, 'Expected AuraHandledException from CalloutException');
        } catch (AuraHandledException e) {
            System.assertEquals(
                true,
                e.getMessage().contains('Network error while initiating the call'),
                'Exception message mismatch : ' + e.getMessage()
            );
        }
        Test.stopTest();
    }
}
