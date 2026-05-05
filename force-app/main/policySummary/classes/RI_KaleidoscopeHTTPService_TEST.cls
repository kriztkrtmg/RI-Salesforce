/**
 * @description Test class for RI_KaleidoscopeHTTPService.sendWithTokenRefresh.
 * Focuses on the 401 retry behavior — happy-path is already exercised by the scheduler tests
 * (RI_PolicySummaryScheduler_TEST, RI_RenewalSummaryScheduler_TEST).
 */
@IsTest
private class RI_KaleidoscopeHTTPService_TEST {
    private static final String BASE_URL = 'https://test-api.kaleidoscope.com/';
    private static final String DATA_ENDPOINT = BASE_URL + 'api/v1/docuparser/summary';

    private static final String TOKEN_BODY_FIRST = '{"status":200,"message":"ok","timestamp":"2025-01-01T00:00:00Z","data":{"access_token":"first_token","token_type":"bearer"}}';
    private static final String TOKEN_BODY_REFRESH = '{"status":200,"message":"ok","timestamp":"2025-01-01T00:00:00Z","data":{"access_token":"refreshed_token","token_type":"bearer"}}';
    private static final String DATA_BODY_OK = '{"status":200,"message":"ok","data":{"summary_id":"abc","human_summary":"hello"}}';
    private static final String DATA_BODY_401 = '{"error":"unauthorized"}';
    private static final String DATA_BODY_500 = '{"error":"internal"}';

    /**
     * Mock keyed on URL: serves successive token responses for /auth/token, and replays a
     * caller-supplied list of status codes for the data endpoint. Tracks call counts so
     * tests can assert the retry budget is respected.
     */
    private class SequencedMock implements HttpCalloutMock {
        private List<Integer> dataStatuses;
        private Integer dataCallCount = 0;
        private Integer tokenCallCount = 0;

        public SequencedMock(List<Integer> dataStatuses) {
            this.dataStatuses = dataStatuses;
        }

        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            String url = req.getEndpoint();
            if (url.contains('/auth/token')) {
                tokenCallCount++;
                res.setStatusCode(200);
                res.setBody(tokenCallCount == 1 ? TOKEN_BODY_FIRST : TOKEN_BODY_REFRESH);
                return res;
            }
            Integer idx = Math.min(dataCallCount, dataStatuses.size() - 1);
            Integer status = dataStatuses[idx];
            dataCallCount++;
            res.setStatusCode(status);
            res.setBody(status == 200 ? DATA_BODY_OK : (status == 401 ? DATA_BODY_401 : DATA_BODY_500));
            return res;
        }

        public Integer getDataCallCount() {
            return dataCallCount;
        }
        public Integer getTokenCallCount() {
            return tokenCallCount;
        }
    }

    private static RI_Kaleidoscope_Creds__c insertCreds() {
        RI_Kaleidoscope_Creds__c creds = new RI_Kaleidoscope_Creds__c(
            url__c = BASE_URL,
            username__c = 'user',
            password__c = 'pass'
        );
        insert creds;
        return creds;
    }

    @IsTest
    static void retriesOnce_whenFirstCallReturns401_andSecondSucceeds() {
        RI_Kaleidoscope_Creds__c creds = insertCreds();
        SequencedMock mock = new SequencedMock(new List<Integer>{ 401, 200 });
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        HttpResponse res = RI_KaleidoscopeHTTPService.sendWithTokenRefresh(creds, DATA_ENDPOINT, '{}', 30000);
        Test.stopTest();

        System.assertEquals(200, res.getStatusCode(), 'Retry should succeed and final status is 200');
        System.assertEquals(2, mock.getDataCallCount(), 'Data endpoint should be called twice (initial + retry)');
        System.assertEquals(2, mock.getTokenCallCount(), 'Token endpoint hit twice: initial + force refresh');
    }

    @IsTest
    static void retriesExactlyOnce_whenBothCallsReturn401() {
        RI_Kaleidoscope_Creds__c creds = insertCreds();
        SequencedMock mock = new SequencedMock(new List<Integer>{ 401, 401 });
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        HttpResponse res = RI_KaleidoscopeHTTPService.sendWithTokenRefresh(creds, DATA_ENDPOINT, '{}', 30000);
        Test.stopTest();

        System.assertEquals(401, res.getStatusCode(), 'Final response after exhausted retry is the second 401');
        System.assertEquals(
            2,
            mock.getDataCallCount(),
            'Data endpoint should be called exactly twice — no further retries'
        );
    }

    @IsTest
    static void doesNotRetry_whenFirstCallReturnsNon401Failure() {
        RI_Kaleidoscope_Creds__c creds = insertCreds();
        SequencedMock mock = new SequencedMock(new List<Integer>{ 500 });
        Test.setMock(HttpCalloutMock.class, mock);

        Test.startTest();
        HttpResponse res = RI_KaleidoscopeHTTPService.sendWithTokenRefresh(creds, DATA_ENDPOINT, '{}', 30000);
        Test.stopTest();

        System.assertEquals(500, res.getStatusCode(), 'Should return 500 as-is');
        System.assertEquals(1, mock.getDataCallCount(), '500 should not trigger token refresh / retry');
        System.assertEquals(1, mock.getTokenCallCount(), 'Token fetched only once (initial), no refresh');
    }
}
