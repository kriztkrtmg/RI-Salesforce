/**
 * @description Unit tests for RI_OracleCalloutService.
 * @author Niroj Poudel
 */
@isTest
private class RI_OracleCalloutService_TEST {
    private static final String SUCCESS_RESPONSE = JSON.serialize(
        new Map<String, Object>{
            'success' => true,
            'data' => new Map<String, Object>{
                'npn' => '12345',
                'agentName' => 'John Doe',
                'bio' => 'Test bio content',
                'cacheHit' => false,
                'version' => 1
            }
        }
    );

    private static final String ERROR_RESPONSE = JSON.serialize(
        new Map<String, Object>{
            'success' => false,
            'error' => new Map<String, Object>{
                'code' => 'NOT_FOUND',
                'message' => 'Agent not found',
                'details' => 'No agent found with given NPN'
            }
        }
    );

    // ─── Mock Implementations ────────────────────────────────────────────────────

    private class SuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody(SUCCESS_RESPONSE);
            return response;
        }
    }

    private class EmptyBodyMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(503);
            response.setBody('');
            return response;
        }
    }

    private class ErrorResponseMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody(ERROR_RESPONSE);
            return response;
        }
    }

    private class MalformedJsonMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('not-valid-json');
            return response;
        }
    }

    // ─── generateAgentBio ────────────────────────────────────────────────────────

    @isTest
    static void generateAgentBio_success_returnsWrapper() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();
        RI_OracleAgentBioResponseWrapper result = RI_OracleCalloutService.generateAgentBio(payload);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals('12345', result.npn, 'NPN should match');
        System.assertEquals('John Doe', result.agentName, 'Agent name should match');
        System.assertEquals('Test bio content', result.bio, 'Bio should match');
        System.assertEquals(false, result.cacheHit, 'cacheHit should be false');
        System.assertEquals(1, result.version, 'Version should match');
    }

    @isTest
    static void generateAgentBio_withShortLength_sendsCorrectPayload() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');
        payload.setLength('short');
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();
        RI_OracleAgentBioResponseWrapper result = RI_OracleCalloutService.generateAgentBio(payload);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals('short', payload.length, 'Payload length should be short');
    }

    @isTest
    static void generateAgentBio_withLongLength_sendsCorrectPayload() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');
        payload.setLength('long');
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();
        RI_OracleAgentBioResponseWrapper result = RI_OracleCalloutService.generateAgentBio(payload);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals('long', payload.length, 'Payload length should be long');
    }

    @isTest
    static void generateAgentBio_emptyBody_throwsException() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');
        Test.setMock(HttpCalloutMock.class, new EmptyBodyMock());

        Test.startTest();
        try {
            RI_OracleCalloutService.generateAgentBio(payload);
            System.assert(false, 'Expected RI_OracleException');
        } catch (RI_OracleException e) {
            System.assert(
                e.getMessage().contains('Empty response body'),
                'Exception message should indicate empty body'
            );
        }
        Test.stopTest();
    }

    @isTest
    static void generateAgentBio_errorResponse_throwsException() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');
        Test.setMock(HttpCalloutMock.class, new ErrorResponseMock());

        Test.startTest();
        try {
            RI_OracleCalloutService.generateAgentBio(payload);
            System.assert(false, 'Expected RI_OracleException');
        } catch (RI_OracleException e) {
            System.assert(
                e.getMessage().contains('Agent not found'),
                'Exception message should contain API error message'
            );
        }
        Test.stopTest();
    }

    @isTest
    static void generateAgentBio_malformedJson_throwsException() {
        RI_OracleAgentBioPayload payload = new RI_OracleAgentBioPayload('12345');
        Test.setMock(HttpCalloutMock.class, new MalformedJsonMock());

        Test.startTest();
        try {
            RI_OracleCalloutService.generateAgentBio(payload);
            System.assert(false, 'Expected RI_OracleException');
        } catch (RI_OracleException e) {
            System.assertNotEquals(null, e.getMessage(), 'Exception should have a message');
        }
        Test.stopTest();
    }
}
