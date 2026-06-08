@IsTest
private class RI_CapSupportRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/cap/support';

    /**
     * Local HTTP mock — the synchronous retry path needs to complete a
     * callout for the success scenario.
     */
    private class FixedResponseMock implements HttpCalloutMock {
        private final Integer code;
        private final String responseBody;

        public FixedResponseMock(Integer code, String body) {
            this.code = code;
            this.responseBody = body;
        }

        public HttpResponse respond(HttpRequest req) {
            HttpResponse r = new HttpResponse();
            r.setStatusCode(code);
            r.setStatus(code >= 200 && code < 300 ? 'OK' : 'Error');
            r.setBody(responseBody == null ? '' : responseBody);
            return r;
        }
    }

    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static void setRestContext(String method, String uri, String body) {
        RestRequest req = new RestRequest();
        req.httpMethod = method;
        req.requestURI = uri;
        if (body != null) {
            req.requestBody = Blob.valueOf(body);
        }
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    // ====== route parser ======

    @IsTest
    static void retryRouteParserMatchesBothShapes() {
        // SF Policy Id form
        System.assertEquals(
            'a0W7z000000abcdEAA',
            RI_CapSupportRestApi.extractRetryPolicyId('policies/a0W7z000000abcdEAA/callback/retry')
        );
        // xPolicyId form
        System.assertEquals(
            'AH-POL-2026-9999',
            RI_CapSupportRestApi.extractRetryPolicyId('policies/AH-POL-2026-9999/callback/retry')
        );
        // Non-matching paths
        System.assertEquals(null, RI_CapSupportRestApi.extractRetryPolicyId(null));
        System.assertEquals(null, RI_CapSupportRestApi.extractRetryPolicyId(''));
        System.assertEquals(null, RI_CapSupportRestApi.extractRetryPolicyId('policies//callback/retry'));
        System.assertEquals(null, RI_CapSupportRestApi.extractRetryPolicyId('policies/a/b/callback/retry'));
        System.assertEquals(null, RI_CapSupportRestApi.extractRetryPolicyId('something/else'));
    }

    @IsTest
    static void unknownSupportRouteReturns404() {
        setRestContext('POST', BASE_PATH + '/no-such-route', '');
        RI_CapSupportRestApi.handlePost();
        System.assertEquals(404, RestContext.response.statusCode);
    }

    // ====== retry endpoint ======

    @IsTest
    static void retryReturns404ForUnknownPolicy() {
        setRestContext('POST', BASE_PATH + '/policies/no-such-policy-id/callback/retry', '');
        RI_CapSupportRestApi.handlePost();
        System.assertEquals(404, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('No CAP policy link'), body);
    }

    @IsTest
    static void retryReturns400WhenSubmissionHasNoCallback() {
        Account acct = new Account(Name = 'Retry NoCb', Legacy_AccountId__c = 'acc-retry-nocb');
        insert acct;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-retry-nocb',
            Status__c = 'completed',
            Account__c = acct.Id,
            Policy_Outcomes_JSON__c = '[]'
            // Callback_Name__c intentionally null
        );
        insert env;
        VRNA__Policy__c pol = new VRNA__Policy__c(VRNA__Account__c = acct.Id);
        insert pol;
        insert new RI_Submission_Policy_Status__c(
            Submission__c = env.Id,
            Policy__c = pol.Id,
            External_Policy_Id__c = 'AH-RETRY-NOCB-001',
            Status__c = 'Unclaimed'
        );

        setRestContext('POST', BASE_PATH + '/policies/' + pol.Id + '/callback/retry', '');
        RI_CapSupportRestApi.handlePost();
        System.assertEquals(400, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('no callback registered'), body);
    }

    @IsTest
    static void retryReturns409WhenAlreadyDeliveredWithoutForce() {
        Account acct = new Account(Name = 'Retry Delivered', Legacy_AccountId__c = 'acc-retry-delivered');
        insert acct;
        RI_Callback__c cb = new RI_Callback__c(
            Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
            URL__c = 'https://example.com/webhook',
            Status__c = 'delivered',
            Attempt_Number__c = 1,
            Delivered_At__c = Datetime.now()
        );
        insert cb;
        cb = [SELECT Id, Name FROM RI_Callback__c WHERE Id = :cb.Id];
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-retry-delivered',
            Status__c = 'completed',
            Account__c = acct.Id,
            Callback_Name__c = cb.Name,
            Policy_Outcomes_JSON__c = '[]'
        );
        insert env;
        VRNA__Policy__c pol = new VRNA__Policy__c(VRNA__Account__c = acct.Id);
        insert pol;
        insert new RI_Submission_Policy_Status__c(
            Submission__c = env.Id,
            Policy__c = pol.Id,
            External_Policy_Id__c = 'AH-RETRY-DELIVERED-001',
            Status__c = 'Unclaimed'
        );

        setRestContext('POST', BASE_PATH + '/policies/AH-RETRY-DELIVERED-001/callback/retry', '');
        RI_CapSupportRestApi.handlePost();
        System.assertEquals(409, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('already delivered'), body);
    }

    @IsTest
    static void retrySuccessfullyDispatchesFailedCallback() {
        seedCallbackResolver();
        Account acct = new Account(
            Name = 'Retry OK',
            Legacy_AccountId__c = 'acc-retry-ok',
            VRNA__First_Name__c = 'R',
            VRNA__Last_Name__c = 'O',
            VRNA__Email__c = 'ro@example.com',
            Phone = '5555550110'
        );
        insert acct;
        RI_Callback__c cb = new RI_Callback__c(
            Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
            URL__c = 'https://example.com/webhook',
            Status__c = 'failed',
            Attempt_Number__c = 5,
            HTTP_Status_Code__c = 503,
            Next_Retry_At__c = Datetime.now().addMinutes(30),
            Error_Message__c = 'HTTP 503: prior failure'
        );
        insert cb;
        cb = [SELECT Id, Name FROM RI_Callback__c WHERE Id = :cb.Id];
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-retry-ok',
            Status__c = 'completed',
            Source__c = 'Agency_Height_Test',
            Account__c = acct.Id,
            Callback_Name__c = cb.Name,
            Policy_Outcomes_JSON__c = '[]'
        );
        insert env;
        VRNA__Policy__c pol = new VRNA__Policy__c(VRNA__Account__c = acct.Id);
        insert pol;
        insert new RI_Submission_Policy_Status__c(
            Submission__c = env.Id,
            Policy__c = pol.Id,
            External_Policy_Id__c = 'AH-RETRY-OK-001',
            Status__c = 'Unclaimed'
        );

        RI_Auth0TokenService.setMockToken('Agency_Height_Test', 'mock-jwt-retry');
        Test.setMock(HttpCalloutMock.class, new FixedResponseMock(200, '{"ok":true}'));

        setRestContext('POST', BASE_PATH + '/policies/AH-RETRY-OK-001/callback/retry', '');
        Test.startTest();
        RI_CapSupportRestApi.handlePost();
        Test.stopTest();

        RI_Auth0TokenService.clearMockTokens();

        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('"status":"delivered"'), body);
        System.assert(body.contains('"httpStatusCode":200'), body);
        System.assert(body.contains('"callbackName":"' + cb.Name + '"'), body);

        RI_Callback__c after = [
            SELECT Status__c, HTTP_Status_Code__c, Delivered_At__c, Error_Message__c
            FROM RI_Callback__c
            WHERE Id = :cb.Id
        ];
        System.assertEquals('delivered', after.Status__c);
        System.assertEquals(200, after.HTTP_Status_Code__c);
        System.assertNotEquals(null, after.Delivered_At__c);
        System.assertEquals(null, after.Error_Message__c);
    }

    private static void seedCallbackResolver() {
        RI_CallbackEventHandlerResolver.overrideCache(
            new Map<String, RI_Callback_Event_Handler__mdt>{
                RI_CallbackEvents.SUBMISSION_CREATED => new RI_Callback_Event_Handler__mdt(
                    DeveloperName = RI_CallbackEvents.SUBMISSION_CREATED.replace('.', '_'),
                    MasterLabel = RI_CallbackEvents.SUBMISSION_CREATED,
                    Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
                    Handler_Class__c = 'RI_SubmissionCreateCallbackHandler',
                    Active__c = true
                )
            }
        );
    }
}
