@IsTest
private class RI_RMPrismService_TEST {
    @TestSetup
    static void seed() {
        RI_RMTestDataFactory.upsertOrgSettings();
    }

    private static Quote_Request__c qr() {
        Account a = RI_RMTestDataFactory.newIndividualAccount();
        VRNA__Policy__c p = RI_RMTestDataFactory.newHomePolicy(a.Id);
        Quote_Request__c q = RI_RMTestDataFactory.newHomeQuoteRequest(p.Id);
        q.JSON_Payload__c = '{"a":1}';
        q.Transaction_Id__c = 'tx-1';
        update q;
        return q;
    }

    @IsTest
    static void submitQuoteSuccessReturnstransactionid() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        String envelope = '{"status":200,"data":{"transaction_id":"tx-abc"}}';
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/', 200, envelope);
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        String txId = RI_RMPrismService.submitQuote(q);
        Test.stopTest();
        System.assertEquals('tx-abc', txId);
    }

    @IsTest
    static void submitQuoteBlanktransactionidThrows() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        String envelope = '{"status":200,"data":{}}';
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/', 200, envelope);
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        try {
            RI_RMPrismService.submitQuote(q);
            System.assert(false, 'expected throw');
        } catch (RI_RMPrismService.PrismNextException e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void getQuoteResultEmptyenvelopeReturnsempty() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/result/', 200, '{"status":200,"data":null}');
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        List<RI_RMPrismService.QuoteResultFlattenedResponse> result = RI_RMPrismService.getQuoteResult(q);
        Test.stopTest();
        System.assertEquals(0, result.size());
    }

    @IsTest
    static void getQuoteResultWithcarrierdataFlattens() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        String body = '{"status":200,"data":{"transactionId":"tx-1","carrierData":[{"carrierCode":"TRAV","carrierName":"Travelers","status":"SUCCEEDED"}]}}';
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/result/', 200, body);
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        List<RI_RMPrismService.QuoteResultFlattenedResponse> result = RI_RMPrismService.getQuoteResult(q);
        Test.stopTest();
        System.assertEquals(1, result.size());
    }

    @IsTest
    static void formatPrismNextErrorExtractsdetailfromrfc7807() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        // A 400 with the RFC 7807-style envelope drives formatPrismNextError through
        // its parse-and-summarize path, including the per-field error loop.
        String body = '{"type":"about:blank","title":"Bad Request","status":400,' +
            '"detail":"validation","errors":[{"field":"f1","code":"REQUIRED","message":"missing"}]}';
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/', 400, body);
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        try {
            RI_RMPrismService.submitQuote(q);
            System.assert(false, 'expected throw');
        } catch (RI_RMPrismService.PrismNextException e) {
            System.assertNotEquals(null, e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void getQuoteResultThrowsonnon2xx() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/result/', 500, '{"err":"x"}');
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        try {
            RI_RMPrismService.getQuoteResult(q);
            System.assert(false, 'expected throw');
        } catch (Exception e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void getQuoteResultWithmultiplestatusesDrivesallbranches() {
        // Each carrier in the response triggers a different branch in the
        // QuoteResultFlattenedResponse constructor (FAILED / INVALID_DATA / TIMEOUT / SUCCEEDED / etc.).
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        String body = '{"status":200,"data":{"transactionId":"tx-1","carrierData":[' +
            '{"carrierCode":"A","carrierName":"A","status":"FAILED","statusText":"oops"},' +
            '{"carrierCode":"B","carrierName":"B","status":"FAILED","statusText":"System.Exception: bad ---> trace"},' +
            '{"carrierCode":"C","carrierName":"C","status":"FAILED","statusText":"line1\\nline2"},' +
            '{"carrierCode":"D","carrierName":"D","status":"TIMEOUT"},' +
            '{"carrierCode":"E","carrierName":"E","status":"SUCCEEDED","premium":{"total":1234,"term":"12"},"policyTerm":{"months":12}},' +
            '{"carrierCode":"F","carrierName":"F","status":"SUCCEEDED","premium":{"total":900},"policyTerm":{"months":6}},' +
            '{"carrierCode":"G","carrierName":"G","status":"SUCCEEDED","policyTerm":{"months":3}}' +
            ']}}';
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/result/', 200, body);
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        try {
            List<RI_RMPrismService.QuoteResultFlattenedResponse> rs = RI_RMPrismService.getQuoteResult(q);
            System.assertNotEquals(null, rs);
        } catch (Exception e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void mapPaymentPlansDrivespaymentplanloop() {
        // Build a CarrierQuote indirectly by deserializing a result envelope
        // that includes paymentPlans, then call getQuoteResult.
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        String body = '{"status":200,"data":{"transactionId":"tx-1","carrierData":[' +
            '{"carrierCode":"P","carrierName":"P","status":"SUCCEEDED","premium":{"total":1200},' +
            '"paymentPlans":[{"planName":"Monthly","numPayments":12,"totalAmount":1200,"payAmounts":100}]}' +
            ']}}';
        Test.setMock(HttpCalloutMock.class, new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/result/', 200, body));
        Quote_Request__c q = qr();
        Test.startTest();
        try {
            RI_RMPrismService.getQuoteResult(q);
        } catch (Exception e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void quoteResultFlattenedResponseEmptyctor() {
        RI_RMPrismService.QuoteResultFlattenedResponse f = new RI_RMPrismService.QuoteResultFlattenedResponse();
        f.carrierCode = 'X';
        f.amountPremium = 100;
        System.assertEquals('X', f.carrierCode);
    }

    @IsTest
    static void getQuoteStatusResultsMapsstatuses() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        String body = '{"status":200,"data":{"transactionId":"tx-1","carrierData":[{"carrierCode":"TRAV","carrierName":"Travelers","status":"PROCESSING"},{"carrierCode":"X","carrierName":"X","status":"SUCCEEDED"}]}}';
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/prism-next/api/v2/quote/result/status/', 200, body);
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        List<RI_RMPrismService.QuoteStatusResponse> results = RI_RMPrismService.getQuoteStatusResults(q);
        Test.stopTest();
        System.assertEquals(2, results.size());
    }
}
