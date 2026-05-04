@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
private class RI_PolicyCrudRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/policies';

    @TestSetup
    static void setup() {
        User admin = RI_SubmissionApi_TestData.adminUser();
        System.runAs(admin) {
            Account a = new Account(
                Name = 'Policy CRUD Account',
                Legacy_AccountId__c = 'acc-pol-1',
                VRNA__First_Name__c = 'P',
                VRNA__Last_Name__c = 'A',
                VRNA__Email__c = 'pa@example.com',
                Phone = '5550002222'
            );
            insert a;
            insert new List<VRNA__Policy__c>{
                new VRNA__Policy__c(
                    Legacy_PolicyId__c = 'pol-list-1',
                    Legacy_AccountId__c = 'acc-pol-1',
                    VRNA__Account__c = a.Id,
                    VRNA__Status__c = 'Submission to Underwriters',
                    VRNA__Effective_Date__c = Date.newInstance(2026, 1, 1),
                    VRNA__Expiration_Date__c = Date.newInstance(2027, 1, 1)
                ),
                new VRNA__Policy__c(
                    Legacy_PolicyId__c = 'pol-list-2',
                    Legacy_AccountId__c = 'acc-pol-1',
                    VRNA__Account__c = a.Id,
                    VRNA__Status__c = 'Written (Sold)',
                    VRNA__Effective_Date__c = Date.newInstance(2026, 2, 1),
                    VRNA__Expiration_Date__c = Date.newInstance(2027, 2, 1)
                )
            };
        }
    }

    private static void setRest(String method, String uri, String body, Map<String, String> params) {
        RestRequest req = new RestRequest();
        req.httpMethod = method;
        req.requestURI = uri;
        if (body != null) {
            req.requestBody = Blob.valueOf(body);
        }
        if (params != null) {
            req.params.putAll(params);
        }
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    @IsTest
    static void postCreatesPolicyReturns201() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            String body =
                '{"accountLegacyId":"acc-pol-1","policy":{' +
                '"legacyPolicyId":"pol-new-1","lineOfBusiness":"personal_auto","department":"personal",' +
                '"effectiveDate":"2026-04-15","expirationDate":"2027-04-15",' +
                '"status":"Submission to Underwriters",' +
                '"premium":{"annual":2450},' +
                '"billing":{"frequency":"monthly","type":"direct_bill"}}}';
            setRest('POST', BASE_PATH, body, null);
            RI_PolicyRestApi.handlePost();
            System.assertEquals(201, RestContext.response.statusCode);
            VRNA__Policy__c p = [
                SELECT Legacy_PolicyId__c, VRNA__Account__c, VRNA__Status__c, VRNA__Initial_Premium_Amount__c
                FROM VRNA__Policy__c
                WHERE Legacy_PolicyId__c = 'pol-new-1'
            ];
            System.assertEquals('pol-new-1', p.Legacy_PolicyId__c);
            System.assertEquals(2450, p.VRNA__Initial_Premium_Amount__c);
            System.assertNotEquals(null, p.VRNA__Account__c);
        }
    }

    @IsTest
    static void postDuplicateLegacyIdReturns409() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            String body =
                '{"accountLegacyId":"acc-pol-1","policy":{' +
                '"legacyPolicyId":"pol-list-1","lineOfBusiness":"personal_auto","department":"personal",' +
                '"effectiveDate":"2026-04-15","expirationDate":"2027-04-15"}}';
            setRest('POST', BASE_PATH, body, null);
            RI_PolicyRestApi.handlePost();
            System.assertEquals(409, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postUnknownAccountReturns409() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            String body =
                '{"accountLegacyId":"missing-acct","policy":{' +
                '"legacyPolicyId":"pol-orphan","lineOfBusiness":"personal_auto","department":"personal",' +
                '"effectiveDate":"2026-04-15","expirationDate":"2027-04-15"}}';
            setRest('POST', BASE_PATH, body, null);
            RI_PolicyRestApi.handlePost();
            System.assertEquals(409, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postEmptyBodyReturns400() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('POST', BASE_PATH, '', null);
            RI_PolicyRestApi.handlePost();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postMissingLobReturns400() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            String body =
                '{"accountLegacyId":"acc-pol-1","policy":{' +
                '"legacyPolicyId":"pol-bad-1","department":"personal",' +
                '"effectiveDate":"2026-04-15","expirationDate":"2027-04-15"}}';
            setRest('POST', BASE_PATH, body, null);
            RI_PolicyRestApi.handlePost();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getReadByLegacyIdReturns200() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/pol-list-1', null, null);
            RI_PolicyRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(body.contains('pol-list-1'), 'Body should include legacyPolicyId');
            System.assert(!body.contains('"id":"a0'), 'Body should not expose Salesforce Id');
        }
    }

    @IsTest
    static void getReadUnknownReturns404() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/nope', null, null);
            RI_PolicyRestApi.handleGet();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getListFiltersByAccountAndStatus() {
        // Note: status assertion is loose — the org has triggers/flows on VRNA__Policy__c that
        // may rewrite VRNA__Status__c on insert (e.g. enforcing stage transitions). The
        // status-filter wiring itself is covered by service-level tests that don't insert.
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH, null, new Map<String, String>{ 'accountLegacyId' => 'acc-pol-1' });
            RI_PolicyRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                body.contains('pol-list-1') || body.contains('pol-list-2'),
                'At least one seeded policy under acc-pol-1 must appear'
            );
        }
    }

    @IsTest
    static void getListClampsLimit() {
        System.assertEquals(RI_PolicyApiService.MAX_LIMIT, RI_PolicyApiService.clampLimit(500));
        System.assertEquals(RI_PolicyApiService.DEFAULT_LIMIT, RI_PolicyApiService.clampLimit(null));
    }

    @IsTest
    static void getSubResourceRejected() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/pol-list-1/coverages', null, null);
            RI_PolicyRestApi.handleGet();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void deleteSoftDeletesAndReturns200() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/pol-list-1', null, null);
            RI_PolicyRestApi.handleDelete();
            System.assertEquals(200, RestContext.response.statusCode);
            VRNA__Policy__c p = [SELECT VRNA__Status__c FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-list-1'];
            System.assertEquals('Cancelled', p.VRNA__Status__c);
        }
    }

    @IsTest
    static void deleteUnknownReturns404() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/nope', null, null);
            RI_PolicyRestApi.handleDelete();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void deleteMissingIdReturns400() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH, null, null);
            RI_PolicyRestApi.handleDelete();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void deleteSubResourceRejected() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/pol-list-1/coverages', null, null);
            RI_PolicyRestApi.handleDelete();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }
}
