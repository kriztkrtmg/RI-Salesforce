@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
private class RI_AccountCrudRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/accounts';

    @TestSetup
    static void setup() {
        User admin = RI_SubmissionApi_TestData.adminUser();
        System.runAs(admin) {
            List<Account> seed = new List<Account>{
                new Account(
                    Name = 'Existing Active',
                    Legacy_AccountId__c = 'acc-list-1',
                    VRNA__First_Name__c = 'Active',
                    VRNA__Last_Name__c = 'Customer',
                    VRNA__Email__c = 'active@example.com',
                    Phone = '5550000001',
                    Customer_Status__c = 'Active'
                ),
                new Account(
                    Name = 'Existing Prospect',
                    Legacy_AccountId__c = 'acc-list-2',
                    VRNA__First_Name__c = 'Prospect',
                    VRNA__Last_Name__c = 'Lead',
                    VRNA__Email__c = 'prospect@example.com',
                    Phone = '5550000002',
                    Customer_Status__c = 'Prospect'
                )
            };
            insert seed;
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
    static void postCreatesAndReturns201() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            String body =
                '{"account":{"accountId":"acc-new-1","type":"individual",' +
                '"firstName":"New","lastName":"Customer","email":"new@example.com","phone":"5559990001",' +
                '"mailingAddress":{"street":"1 Way","city":"Denver","state":"CO","postalCode":"80202"}}}';
            setRest('POST', BASE_PATH, body, null);
            RI_AccountRestApi.handlePost();
            System.assertEquals(201, RestContext.response.statusCode);
            System.assertEquals(1, [SELECT COUNT() FROM Account WHERE Legacy_AccountId__c = 'acc-new-1']);
        }
    }

    @IsTest
    static void postDuplicateLegacyIdReturns409() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            String body =
                '{"account":{"accountId":"acc-list-1","type":"individual",' +
                '"firstName":"Dup","lastName":"User","email":"dup@example.com","phone":"5559990002",' +
                '"mailingAddress":{"street":"1 Way","city":"Denver","state":"CO","postalCode":"80202"}}}';
            setRest('POST', BASE_PATH, body, null);
            RI_AccountRestApi.handlePost();
            System.assertEquals(409, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postEmptyBodyReturns400() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('POST', BASE_PATH, '', null);
            RI_AccountRestApi.handlePost();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postCommercialIncludesBusinessFields() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            String body =
                '{"account":{"accountId":"acc-com-1","type":"commercial",' +
                '"firstName":"Acme","lastName":"Inc","email":"ops@acme.com","phone":"5552220001",' +
                '"mailingAddress":{"street":"1 Way","city":"Denver","state":"CO","postalCode":"80202"}},' +
                // entityType omitted: VRNA__Organization_Type__c is a restricted picklist whose
                // valid values are managed-package controlled and vary by org/record-type.
                '"business":{"legalName":"Acme Inc","fein":"12-3456789","dba":"Acme"}}';
            setRest('POST', BASE_PATH, body, null);
            RI_AccountRestApi.handlePost();
            System.assertEquals(201, RestContext.response.statusCode);
            Account a = [
                SELECT Name, VRNA__Federal_TaxID__c, VRNA__D_B_A__c, VRNA__Organization_Type__c
                FROM Account
                WHERE Legacy_AccountId__c = 'acc-com-1'
            ];
            System.assertEquals('Acme Inc', a.Name);
            System.assertEquals('12-3456789', a.VRNA__Federal_TaxID__c);
            System.assertEquals('Acme', a.VRNA__D_B_A__c);
        }
    }

    @IsTest
    static void getReadByLegacyIdReturns200() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/acc-list-1', null, null);
            RI_AccountRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(body.contains('acc-list-1'), 'Body should include accountId');
            System.assert(!body.contains('"id":"001'), 'Body should not expose Salesforce Id');
            // Account read DTO must surface the individual|commercial type
            System.assert(
                body.contains('"type":"individual"') || body.contains('"type":"commercial"'),
                'Body should include account.type: ' + body
            );
        }
    }

    @IsTest
    static void getReadUnknownReturns404() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/does-not-exist', null, null);
            RI_AccountRestApi.handleGet();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getListReturnsItemsAndTotal() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH, null, new Map<String, String>{ 'limit' => '10', 'offset' => '0' });
            RI_AccountRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assert(
                RestContext.response.responseBody.toString().contains('"totalCount"'),
                'list response must include totalCount'
            );
            System.assertNotEquals(null, RestContext.response.headers.get('X-Total-Count'));
        }
    }

    @IsTest
    static void getListFiltersByStatus() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH, null, new Map<String, String>{ 'status' => 'Active' });
            RI_AccountRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(body.contains('acc-list-1'), 'Active account should be present');
            System.assert(!body.contains('acc-list-2'), 'Prospect account should be filtered out');
        }
    }

    @IsTest
    static void getListClampsLimit() {
        Integer clamped = RI_AccountService.clampLimit(500);
        System.assertEquals(RI_AccountService.MAX_LIMIT, clamped);
        System.assertEquals(RI_AccountService.DEFAULT_LIMIT, RI_AccountService.clampLimit(null));
        System.assertEquals(RI_AccountService.DEFAULT_LIMIT, RI_AccountService.clampLimit(0));
    }

    @IsTest
    static void deleteSoftDeletesAndReturns200() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/acc-list-1', null, null);
            RI_AccountRestApi.handleDelete();
            System.assertEquals(200, RestContext.response.statusCode);
            Account a = [SELECT Customer_Status__c FROM Account WHERE Legacy_AccountId__c = 'acc-list-1'];
            System.assertEquals('Inactive', a.Customer_Status__c);
        }
    }

    @IsTest
    static void deleteUnknownReturns404() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/nope', null, null);
            RI_AccountRestApi.handleDelete();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void deleteMissingIdReturns400() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH, null, null);
            RI_AccountRestApi.handleDelete();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }
}
