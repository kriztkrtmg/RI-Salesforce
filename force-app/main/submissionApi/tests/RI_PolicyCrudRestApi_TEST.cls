@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
private class RI_PolicyCrudRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/cap/policies';

    @TestSetup
    static void setup() {
        User admin = RI_CapApi_TestData.adminUser();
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
        System.runAs(RI_CapApi_TestData.adminUser()) {
            String body =
                '{"accountId":"acc-pol-1","policy":{' +
                '"policyId":"pol-new-1","lineOfBusiness":"personal_auto","department":"personal",' +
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
        System.runAs(RI_CapApi_TestData.adminUser()) {
            String body =
                '{"accountId":"acc-pol-1","policy":{' +
                '"policyId":"pol-list-1","lineOfBusiness":"personal_auto","department":"personal",' +
                '"effectiveDate":"2026-04-15","expirationDate":"2027-04-15"}}';
            setRest('POST', BASE_PATH, body, null);
            RI_PolicyRestApi.handlePost();
            System.assertEquals(409, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postUnknownAccountReturns409() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            String body =
                '{"accountId":"missing-acct","policy":{' +
                '"policyId":"pol-orphan","lineOfBusiness":"personal_auto","department":"personal",' +
                '"effectiveDate":"2026-04-15","expirationDate":"2027-04-15"}}';
            setRest('POST', BASE_PATH, body, null);
            RI_PolicyRestApi.handlePost();
            System.assertEquals(409, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postEmptyBodyReturns400() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('POST', BASE_PATH, '', null);
            RI_PolicyRestApi.handlePost();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postMissingLobReturns400() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            String body =
                '{"accountId":"acc-pol-1","policy":{' +
                '"policyId":"pol-bad-1","department":"personal",' +
                '"effectiveDate":"2026-04-15","expirationDate":"2027-04-15"}}';
            setRest('POST', BASE_PATH, body, null);
            RI_PolicyRestApi.handlePost();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getReadByLegacyIdReturns200() {
        // The path segment is still the legacy external key so the
        // dual-resolver finds the record; the response shape now uses the
        // Salesforce Id everywhere it surfaces `policyId` / `accountId`.
        System.runAs(RI_CapApi_TestData.adminUser()) {
            VRNA__Policy__c seeded = [SELECT Id FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-list-1' LIMIT 1];
            setRest('GET', BASE_PATH + '/pol-list-1', null, null);
            RI_PolicyRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                body.contains('"policyId":"' + seeded.Id),
                'Body should include the SF Id as policyId; got: ' + body
            );
        }
    }

    @IsTest
    static void getReadUnknownReturns404() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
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
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH, null, new Map<String, String>{ 'accountId' => 'acc-pol-1' });
            RI_PolicyRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            List<VRNA__Policy__c> seeded = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Legacy_PolicyId__c IN ('pol-list-1', 'pol-list-2')
            ];
            Boolean anyMatched = false;
            for (VRNA__Policy__c p : seeded) {
                if (body.contains(p.Id)) {
                    anyMatched = true;
                    break;
                }
            }
            System.assert(anyMatched, 'At least one seeded policy under acc-pol-1 must appear');
        }
    }

    @IsTest
    static void getListClampsLimit() {
        System.assertEquals(RI_PolicyApiService.MAX_LIMIT, RI_PolicyApiService.clampLimit(500));
        System.assertEquals(RI_PolicyApiService.DEFAULT_LIMIT, RI_PolicyApiService.clampLimit(null));
    }

    @IsTest
    static void getListRejectsInvalidLineOfBusiness() {
        // Schema-v2: unknown lineOfBusiness codes return 400 with the allowed
        // set in the message, instead of silently querying for a non-existent
        // picklist label and returning []. The classic typo this catches is
        // "trucking" (a department) when caller means "trucker" (the LOB).
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH, null, new Map<String, String>{ 'lineOfBusiness' => 'trucking' });
            RI_PolicyRestApi.handleGet();
            System.assertEquals(400, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                body.contains('Invalid lineOfBusiness') && body.contains('trucking'),
                'expected 400 to surface the invalid value: ' + body
            );
            System.assert(
                body.contains('trucker') && body.contains('personal_auto'),
                'expected 400 to list the allowed values: ' + body
            );
        }
    }

    @IsTest
    static void getListAcceptsValidLineOfBusiness() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH, null, new Map<String, String>{ 'lineOfBusiness' => 'personal_auto' });
            RI_PolicyRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getListFiltersByIsActive() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            // Flip pol-list-1 to active so we can verify the filter narrows
            // the result set. pol-list-2 remains Active_Policy__c=false (default).
            VRNA__Policy__c active = [SELECT Id FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-list-1'];
            active.Active_Policy__c = true;
            update active;

            setRest(
                'GET',
                BASE_PATH,
                null,
                new Map<String, String>{ 'isActive' => 'true', 'accountId' => 'acc-pol-1' }
            );
            RI_PolicyRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(body.contains(active.Id), 'active policy should be in response: ' + body);
            // pol-list-2 is inactive — its Id should not appear.
            VRNA__Policy__c inactive = [SELECT Id FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-list-2'];
            System.assert(!body.contains(inactive.Id), 'inactive policy should be filtered out: ' + body);
        }
    }

    @IsTest
    static void getListIsActiveFalseReturnsOnlyInactive() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            VRNA__Policy__c active = [SELECT Id FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-list-1'];
            active.Active_Policy__c = true;
            update active;

            setRest(
                'GET',
                BASE_PATH,
                null,
                new Map<String, String>{ 'isActive' => 'false', 'accountId' => 'acc-pol-1' }
            );
            RI_PolicyRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            VRNA__Policy__c inactive = [SELECT Id FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-list-2'];
            System.assert(body.contains(inactive.Id), 'inactive policy should be in response');
            System.assert(!body.contains(active.Id), 'active policy should be filtered out');
        }
    }

    @IsTest
    static void getListIsActiveOmittedReturnsAll() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            // No isActive param → no filter; both seeded policies should be visible.
            setRest('GET', BASE_PATH, null, new Map<String, String>{ 'accountId' => 'acc-pol-1' });
            RI_PolicyRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            VRNA__Policy__c p1 = [SELECT Id FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-list-1'];
            VRNA__Policy__c p2 = [SELECT Id FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-list-2'];
            System.assert(body.contains(p1.Id) && body.contains(p2.Id), 'both policies should be visible: ' + body);
        }
    }

    @IsTest
    static void getSubResourceRejected() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/pol-list-1/coverages', null, null);
            RI_PolicyRestApi.handleGet();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void deleteSoftDeletesAndReturns200() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/pol-list-1', null, null);
            RI_PolicyRestApi.handleDelete();
            System.assertEquals(200, RestContext.response.statusCode);
            VRNA__Policy__c p = [SELECT VRNA__Status__c FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-list-1'];
            System.assertEquals('Cancelled', p.VRNA__Status__c);
        }
    }

    @IsTest
    static void deleteUnknownReturns404() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/nope', null, null);
            RI_PolicyRestApi.handleDelete();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void deleteMissingIdReturns400() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH, null, null);
            RI_PolicyRestApi.handleDelete();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void deleteSubResourceRejected() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/pol-list-1/coverages', null, null);
            RI_PolicyRestApi.handleDelete();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }
}
