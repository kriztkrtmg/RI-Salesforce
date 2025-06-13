@isTest
private class RI_TinyUrlService_TEST {
    @TestSetup
    static void setup() {
        // Create custom setting
        RI_Tiny_URL__c settings = new RI_Tiny_URL__c(
            URL__c = 'https://api.tinyurl.com/create',
            API_Token__c = 'test-token'
        );
        insert settings;
    }

    @isTest
    static void testCreateShortUrl() {
        // Set up mock response
        Test.setMock(HttpCalloutMock.class, new TinyUrlMockHttpResponse());

        Test.startTest();
        RI_TinyUrlService.TinyUrlResponse response = RI_TinyUrlService.createShortUrl(
            'https://customer.renegadeinsurance.com/app/renewal-summary/a0WPY000005Ve4N2AS',
            'rngds.info',
            'RenewalSummary'
        );
        Test.stopTest();

        // Verify the response
        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals('https://rngds.info/abc123', response.tiny_url, 'Short URL should match expected format');
    }

    @isTest
    static void testCreateShortUrlError() {
        // Set up mock response for error case
        Test.setMock(HttpCalloutMock.class, new TinyUrlErrorMockHttpResponse());

        Test.startTest();
        try {
            RI_TinyUrlService.createShortUrl(
                'https://customer.renegadeinsurance.com/app/renewal-summary/a0WPY000005Ve4N2AS',
                'rngds.info',
                'RenewalSummary'
            );
            System.assert(false, 'Should have thrown an exception');
        } catch (RI_TinyUrlService.TinyUrlException e) {
            System.assert(e.getMessage().contains('Error creating short URL'), 'Should throw TinyUrlException');
        }
        Test.stopTest();
    }

    @isTest
    static void testMissingSettings() {
        // Delete the custom setting
        delete [SELECT Id FROM RI_Tiny_URL__c LIMIT 1];

        Test.startTest();
        try {
            RI_TinyUrlService.createShortUrl(
                'https://customer.renegadeinsurance.com/app/renewal-summary/a0WPY000005Ve4N2AS',
                'rngds.info',
                'RenewalSummary'
            );
            System.assert(false, 'Should have thrown an exception');
        } catch (RI_TinyUrlService.TinyUrlException e) {
            System.assert(
                e.getMessage().contains('settings are not configured properly'),
                'Should throw TinyUrlException for missing settings'
            );
        }
        Test.stopTest();
    }

    // Mock HTTP Response for successful call
    private class TinyUrlMockHttpResponse implements HttpCalloutMock {
        /**
         * @description Respond to the HTTP request
         * @param req The HTTP request
         * @return The HTTP response
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(
                '{"data":{"domain":"rngds.info","alias":"abc123","tiny_url":"https://rngds.info/abc123","url":"https://customer.renegadeinsurance.com/app/renewal-summary/a0WPY000005Ve4N2AS"},"code":0,"errors":[]}'
            );
            res.setStatusCode(200);
            return res;
        }
    }

    // Mock HTTP Response for error case
    private class TinyUrlErrorMockHttpResponse implements HttpCalloutMock {
        /**
         * @description Respond to the HTTP request
         * @param req The HTTP request
         * @return The HTTP response
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"data":null,"code":1,"errors":["Invalid URL"]}');
            res.setStatusCode(400);
            return res;
        }
    }
}
