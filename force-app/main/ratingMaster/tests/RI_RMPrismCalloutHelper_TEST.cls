@IsTest
private class RI_RMPrismCalloutHelper_TEST {
    @TestSetup
    static void seed() {
        RI_RMTestDataFactory.upsertOrgSettings();
    }

    @IsTest
    static void sendQuoteSuccessReturnsbody() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/', 200, RI_RMTestDataFactory.prismSuccessJson('tx-1'));
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        String body = RI_RMPrismCalloutHelper.sendQuote('{"a":1}');
        Test.stopTest();
        System.assert(body.contains('tx-1'));
    }

    @IsTest
    static void getQuoteResultSuccessReturnsbody() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/result/', 200, RI_RMTestDataFactory.prismResultJson());
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        String body = RI_RMPrismCalloutHelper.getQuoteResult('tx-1');
        Test.stopTest();
        System.assert(body.contains('SUCCEEDED'));
    }

    @IsTest
    static void getQuoteResultStatusSuccessReturnsbody() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/result/status/', 200, '[]');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        String body = RI_RMPrismCalloutHelper.getQuoteResultStatus('tx-1');
        Test.stopTest();
        System.assertEquals('[]', body);
    }

    @IsTest
    static void httpFailureThrowsserviceexception() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/', 500, '{"err":"x"}');
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        try {
            RI_RMPrismCalloutHelper.sendQuote('{}');
            System.assert(false, 'expected throw');
        } catch (RI_ServiceException e) {
            System.assert(e.getMessage().contains('prism-next'));
        }
        Test.stopTest();
    }
}
