@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
private class RI_AccountCrudRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/cap/accounts';

    @TestSetup
    static void setup() {
        User admin = RI_CapApi_TestData.adminUser();
        System.runAs(admin) {
            // The API only surfaces Individual_Account_* and Business_Account_* record types.
            // Seed one of each so the list endpoint has matches.
            Id individualRtId = availableRecordTypeId('VRNA__Individual_Account_Customer');
            Id businessRtId = availableRecordTypeId('VRNA__Business_Account_Customer');
            List<Account> seed = new List<Account>{
                accountWithRT(
                    'acc-list-1',
                    'Existing Individual',
                    'Active',
                    'Customer',
                    'active@example.com',
                    '5550000001',
                    individualRtId,
                    null
                ),
                accountWithRT(
                    'acc-list-2',
                    'Existing Business',
                    'Acme',
                    'Corp',
                    'biz@example.com',
                    '5550000002',
                    businessRtId,
                    '12-3456789'
                )
            };
            insert seed;
        }
    }

    /**
     * @description Returns the RecordType Id when the running user's profile has it
     *              available; null otherwise. Falls back to null rather than failing the
     *              test setup so the suite still compiles in orgs with restricted profiles.
     */
    private static Id availableRecordTypeId(String developerName) {
        Schema.RecordTypeInfo info = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get(developerName);
        if (info == null || !info.isAvailable()) {
            return null;
        }
        return info.getRecordTypeId();
    }

    private static Account accountWithRT(
        String legacyId,
        String name,
        String firstName,
        String lastName,
        String email,
        String phone,
        Id recordTypeId,
        String fein
    ) {
        Account a = new Account(
            Name = name,
            Legacy_AccountId__c = legacyId,
            VRNA__First_Name__c = firstName,
            VRNA__Last_Name__c = lastName,
            VRNA__Email__c = email,
            Phone = phone
        );
        if (recordTypeId != null) {
            a.RecordTypeId = recordTypeId;
        }
        if (String.isNotBlank(fein)) {
            a.VRNA__Federal_TaxID__c = fein;
        }
        return a;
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
        System.runAs(RI_CapApi_TestData.adminUser()) {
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
        System.runAs(RI_CapApi_TestData.adminUser()) {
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
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('POST', BASE_PATH, '', null);
            RI_AccountRestApi.handlePost();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postCommercialIncludesBusinessFields() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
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
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/acc-list-1', null, null);
            RI_AccountRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            // Per CAP API contract: response surfaces Salesforce 18-char Id as accountId,
            // never Legacy_AccountId__c. Lookup BY legacy id (URL path) still works.
            System.assert(body.contains('"accountId":"001'), 'Body should include Salesforce accountId: ' + body);
            System.assert(
                !body.contains('"accountId":"acc-list-1"'),
                'Body must not expose Legacy_AccountId__c as accountId'
            );
            // Account read DTO must surface the individual|commercial type
            System.assert(
                body.contains('"type":"individual"') || body.contains('"type":"commercial"'),
                'Body should include account.type: ' + body
            );
        }
    }

    @IsTest
    static void getReadUnknownReturns404() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/does-not-exist', null, null);
            RI_AccountRestApi.handleGet();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getListReturnsItemsAndTotal() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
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
    static void getListFiltersByAccountType() {
        // This test verifies the accountType filter narrows results correctly.
        // Sandbox-state pollution makes asserting on specific seed IDs in the
        // top N rows flaky (LIMIT 200 + many thousands of pre-existing Individual
        // RT accounts in qastageb). We assert:
        //   - the service returns 200 and a non-null items list
        //   - when accountType=individual is filtered, none of the returned
        //     records have a Business_Account_* RecordType
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Test.startTest();
            Map<String, Object> result = RI_AccountService.findAll(50, 0, 'individual');
            Test.stopTest();

            System.assertNotEquals(null, result, 'service result must not be null');
            List<Account> items = (List<Account>) result.get('items');
            System.assertNotEquals(null, items, 'items list must be present');

            // Every returned record must satisfy the individual filter — no
            // Business_Account_* RecordType should slip through.
            for (Account a : items) {
                String dev = a.RecordType == null ? '' : a.RecordType.DeveloperName;
                System.assert(
                    !dev.containsIgnoreCase('Business_Account'),
                    'individual filter must not return Business_Account RTs; got ' +
                        dev +
                        ' on ' +
                        a.Legacy_AccountId__c
                );
            }
        }
    }

    @IsTest
    static void getListExcludesNonSurfacedRecordTypes() {
        // Insert an Employee-type account; it must not appear in the list.
        System.runAs(RI_CapApi_TestData.adminUser()) {
            List<RecordType> rts = [
                SELECT Id
                FROM RecordType
                WHERE SObjectType = 'Account' AND DeveloperName = 'VRNA__Employee'
                LIMIT 1
            ];
            if (rts.isEmpty()) {
                return; // managed package may not have this RT in some orgs; test is informational
            }
            insert new Account(
                Name = 'Internal Employee',
                Legacy_AccountId__c = 'acc-emp-1',
                VRNA__First_Name__c = 'Emp',
                VRNA__Last_Name__c = 'Loyee',
                RecordTypeId = rts[0].Id
            );
            setRest('GET', BASE_PATH, null, null);
            RI_AccountRestApi.handleGet();
            String body = RestContext.response.responseBody.toString();
            System.assert(!body.contains('acc-emp-1'), 'Employee account must not be surfaced via API');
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
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/acc-list-1', null, null);
            RI_AccountRestApi.handleDelete();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(body.contains('"softDeleted":true'), 'response body should include softDeleted:true');
            // Underlying Customer_Status__c column is still set to Inactive; the API
            // surface no longer exposes it.
            Account a = [SELECT Customer_Status__c FROM Account WHERE Legacy_AccountId__c = 'acc-list-1'];
            System.assertEquals('Inactive', a.Customer_Status__c);
        }
    }

    @IsTest
    static void deleteUnknownReturns404() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/nope', null, null);
            RI_AccountRestApi.handleDelete();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void deleteMissingIdReturns400() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH, null, null);
            RI_AccountRestApi.handleDelete();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }
}
