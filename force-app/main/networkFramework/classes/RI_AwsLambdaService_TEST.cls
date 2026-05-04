@IsTest
public with sharing class RI_AwsLambdaService_TEST {
    private static final String FN_NAME = 'CommissionDisbursement';

    private static AWS_Lambda_Config__mdt buildConfig(String invocationType) {
        AWS_Lambda_Config__mdt cfg = new AWS_Lambda_Config__mdt();
        cfg.Function_Name__c = FN_NAME;
        cfg.Named_Credential__c = 'callout:AWS_Lambda';
        cfg.Invocation_Type__c = invocationType;
        cfg.Timeout_Ms__c = 30000;
        return cfg;
    }

    private class MockResponder implements HttpCalloutMock {
        private final Integer statusCode;
        private final String body;

        public MockResponder(Integer statusCode, String body) {
            this.statusCode = statusCode;
            this.body = body;
        }

        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(this.statusCode);
            response.setBody(this.body == null ? '' : this.body);
            response.setHeader('x-amzn-RequestId', 'req-abc-123');
            return response;
        }
    }

    @IsTest
    static void invokeAsyncReturnsSuccessOn202() {
        RI_AwsLambdaService.setConfigForTest(buildConfig('Event'));
        Test.setMock(HttpCalloutMock.class, new MockResponder(202, ''));

        Test.startTest();
        RI_AwsLambdaService.InvokeResult result = RI_AwsLambdaService.invoke(FN_NAME, new Map<String, Object>());
        Test.stopTest();

        System.assertEquals(true, result.success, 'Async 202 should be success');
        System.assertEquals(202, result.statusCode);
        System.assertEquals('req-abc-123', result.requestId);
        System.assertEquals(null, result.errorMessage);
    }

    @IsTest
    static void invokeSyncReturnsSuccessOn200() {
        RI_AwsLambdaService.setConfigForTest(buildConfig('RequestResponse'));
        Test.setMock(HttpCalloutMock.class, new MockResponder(200, '{"ok":true}'));

        Test.startTest();
        RI_AwsLambdaService.InvokeResult result = RI_AwsLambdaService.invoke(FN_NAME, null);
        Test.stopTest();

        System.assertEquals(true, result.success);
        System.assertEquals(200, result.statusCode);
        System.assertEquals('{"ok":true}', result.responseBody);
    }

    @IsTest
    static void invokeAsyncReturnsFailureOn500() {
        RI_AwsLambdaService.setConfigForTest(buildConfig('Event'));
        Test.setMock(HttpCalloutMock.class, new MockResponder(500, '{"error":"boom"}'));

        Test.startTest();
        RI_AwsLambdaService.InvokeResult result = RI_AwsLambdaService.invoke(FN_NAME, null);
        Test.stopTest();

        System.assertEquals(false, result.success);
        System.assertEquals(500, result.statusCode);
        System.assert(
            result.errorMessage != null && result.errorMessage.contains('500'),
            'Error message should include status'
        );
    }

    @IsTest
    static void invokeBlankFunctionNameThrows() {
        Boolean threw = false;
        try {
            RI_AwsLambdaService.invoke('', null);
        } catch (RI_AwsLambdaService.AwsLambdaServiceException e) {
            threw = true;
        }
        System.assert(threw, 'Blank function name should throw');
    }

    @IsTest
    static void invokeUnknownFunctionThrows() {
        Boolean threw = false;
        try {
            RI_AwsLambdaService.invoke('DoesNotExist_' + System.now().getTime(), null);
        } catch (RI_AwsLambdaService.AwsLambdaServiceException e) {
            threw = true;
        }
        System.assert(threw, 'Unknown function name should throw');
    }

    @IsTest
    static void invokeSerializesMapPayload() {
        RI_AwsLambdaService.setConfigForTest(buildConfig('Event'));
        Test.setMock(HttpCalloutMock.class, new MockResponder(202, ''));

        Test.startTest();
        RI_AwsLambdaService.InvokeResult result = RI_AwsLambdaService.invoke(
            FN_NAME,
            new Map<String, Object>{ 'key' => 'value' }
        );
        Test.stopTest();

        System.assertEquals(true, result.success);
    }
}
