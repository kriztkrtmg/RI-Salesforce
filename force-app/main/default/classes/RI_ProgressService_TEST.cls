/**
 * @description Test class for RI_ProgressService
 */
@IsTest
private class RI_ProgressService_TEST {
    private static final String PROGRESS_JSON =
        '{"data":{' +
        '"contextObjectId":"ctx123",' +
        '"factTransactionId":"ft456",' +
        '"completionPercentage":50.5,' +
        '"totalQuestions":10,' +
        '"totalAnswered":5,' +
        '"currentHeaderName":"Contact Info"' +
        '}}';

    private static final String AUTH_JSON = '{"access_token":"test-token","expires_in":36000}';

    private class ProgressAndAuthMock implements HttpCalloutMock {
        /** @description respond */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            String endpoint = req != null && req.getEndpoint() != null ? req.getEndpoint() : '';
            if (endpoint.contains('progress') || endpoint.contains('precis')) {
                res.setBody(PROGRESS_JSON);
            } else {
                res.setBody(AUTH_JSON);
            }
            return res;
        }
    }

    @TestSetup
    static void setup() {
        Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c(
            Name = 'Renegade_Org_Settings',
            Renegade_Base_URL__c = 'https://api.test.renegade.com'
        );
        insert settings;
    }

    @IsTest
    static void getProgressByOpportunityIdNullReturnsNull() {
        Test.startTest();
        RI_ProgressService.ProgressInfo result = RI_ProgressService.getProgressByOpportunityId(null);
        Test.stopTest();
        System.assertEquals(null, result, 'null opportunityId should return null');
    }

    @IsTest
    static void getProgressByOpportunityIdValidResponseReturnsProgressInfo() {
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(null, null, false);
        policy.VRNA__Policy_Type__c = 'Homeowners';
        insert policy;

        Test.setMock(HttpCalloutMock.class, new ProgressAndAuthMock());

        Test.startTest();
        RI_ProgressService.ProgressInfo result = RI_ProgressService.getProgressByOpportunityId(policy.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'result should not be null when API returns data');
        System.assertEquals('ctx123', result.contextObjectId, 'contextObjectId');
        System.assertEquals('ft456', result.factTransactionId, 'factTransactionId');
        System.assertEquals(50.5, result.completionPercentage, 'completionPercentage');
        System.assertEquals(10, result.totalQuestions, 'totalQuestions');
        System.assertEquals(5, result.totalAnswered, 'totalAnswered');
        System.assertEquals('Contact Info', result.currentHeaderName, 'currentHeaderName');
    }

    @IsTest
    static void getProgressByOpportunityIdEmptyBodyReturnsNull() {
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(null, null, false);
        insert policy;

        HttpResponse authRes = RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock();
        HttpResponse emptyRes = new HttpResponse();
        emptyRes.setStatusCode(200);
        emptyRes.setBody('');
        RI_RenegadeCalloutServiceMockImpl multiMock = new RI_RenegadeCalloutServiceMockImpl(authRes);
        multiMock.addResponse(emptyRes);
        Test.setMock(HttpCalloutMock.class, multiMock);

        Test.startTest();
        RI_ProgressService.ProgressInfo result = RI_ProgressService.getProgressByOpportunityId(policy.Id);
        Test.stopTest();

        System.assertEquals(null, result, 'empty response body should return null');
    }
}
