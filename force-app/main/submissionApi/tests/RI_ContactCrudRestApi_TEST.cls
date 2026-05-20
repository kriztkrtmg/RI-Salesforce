@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
private class RI_ContactCrudRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/cap/contacts';

    @TestSetup
    static void setup() {
        User admin = RI_CapApi_TestData.adminUser();
        System.runAs(admin) {
            Account a = new Account(
                Name = 'Contact CRUD Account',
                Legacy_AccountId__c = 'acc-ctc-1',
                VRNA__First_Name__c = 'C',
                VRNA__Last_Name__c = 'A',
                VRNA__Email__c = 'ca@example.com',
                Phone = '5550001111'
            );
            insert a;
            insert new List<Contact>{
                new Contact(
                    AccountId = a.Id,
                    Legacy_ContactId__c = 'ctc-list-1',
                    Legacy_AccountId__c = 'acc-ctc-1',
                    FirstName = 'Primary',
                    LastName = 'Insured',
                    Email = 'pi@example.com',
                    Contact_Role__c = 'primary_insured',
                    Is_Primary__c = true
                ),
                new Contact(
                    AccountId = a.Id,
                    Legacy_ContactId__c = 'ctc-list-2',
                    Legacy_AccountId__c = 'acc-ctc-1',
                    FirstName = 'Spouse',
                    LastName = 'Insured',
                    Email = 'sp@example.com',
                    Contact_Role__c = 'spouse',
                    Is_Primary__c = false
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
    static void postCreatesAndReturns201() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            String body =
                '{"accountId":"acc-ctc-1","contact":{' +
                '"contactId":"ctc-new-1","firstName":"New","lastName":"Person",' +
                '"email":"new@example.com","role":"primary_insured","isPrimary":true,' +
                '"consent":{"allowTexting":true,"allowEmail":true,"allowVoice":false}}}';
            setRest('POST', BASE_PATH, body, null);
            RI_ContactRestApi.handlePost();
            System.assertEquals(201, RestContext.response.statusCode);
            Contact c = [
                SELECT Legacy_ContactId__c, AccountId, AllowTexting__c, Contact_Role__c
                FROM Contact
                WHERE Legacy_ContactId__c = 'ctc-new-1'
            ];
            System.assertEquals('ctc-new-1', c.Legacy_ContactId__c);
            System.assertEquals(true, c.AllowTexting__c);
            System.assertEquals('primary_insured', c.Contact_Role__c);
        }
    }

    @IsTest
    static void postDuplicateLegacyIdReturns409() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            String body =
                '{"accountId":"acc-ctc-1","contact":{' +
                '"contactId":"ctc-list-1","firstName":"Dup","lastName":"Person",' +
                '"email":"dup@example.com","role":"primary_insured","isPrimary":true}}';
            setRest('POST', BASE_PATH, body, null);
            RI_ContactRestApi.handlePost();
            System.assertEquals(409, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postUnknownAccountReturns409() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            String body =
                '{"accountId":"no-such-acct","contact":{' +
                '"contactId":"ctc-orphan","firstName":"X","lastName":"Y",' +
                '"email":"x@example.com","role":"primary_insured","isPrimary":true}}';
            setRest('POST', BASE_PATH, body, null);
            RI_ContactRestApi.handlePost();
            System.assertEquals(409, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postEmptyBodyReturns400() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('POST', BASE_PATH, '', null);
            RI_ContactRestApi.handlePost();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postMissingNamesReturns400() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            String body = '{"accountId":"acc-ctc-1","contact":{"firstName":"OnlyFirst"}}';
            setRest('POST', BASE_PATH, body, null);
            RI_ContactRestApi.handlePost();
            // RI_MissingParamException maps to 400 via RI_ErrorResponse.
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getReadByLegacyIdReturns200() {
        // The path segment is still the legacy external key so the
        // dual-resolver finds the record; the response shape uses the
        // Salesforce Id everywhere it surfaces `contactId` / `accountId`.
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Contact seeded = [SELECT Id FROM Contact WHERE Legacy_ContactId__c = 'ctc-list-1' LIMIT 1];
            setRest('GET', BASE_PATH + '/ctc-list-1', null, null);
            RI_ContactRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                body.contains('"contactId":"' + seeded.Id),
                'Body should include the SF Id as contactId; got: ' + body
            );
        }
    }

    @IsTest
    static void getReadUnknownReturns404() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/missing', null, null);
            RI_ContactRestApi.handleGet();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getListFiltersByAccount() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            List<Contact> seeded = [
                SELECT Id, Legacy_ContactId__c
                FROM Contact
                WHERE Legacy_ContactId__c IN ('ctc-list-1', 'ctc-list-2')
            ];
            setRest('GET', BASE_PATH, null, new Map<String, String>{ 'accountId' => 'acc-ctc-1' });
            RI_ContactRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            for (Contact c : seeded) {
                System.assert(
                    body.contains(c.Id),
                    'Both seeded contacts must appear; missing: ' + c.Legacy_ContactId__c
                );
            }
        }
    }

    @IsTest
    static void getListFiltersByRole() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Map<String, Id> idByLegacy = new Map<String, Id>();
            for (Contact c : [
                SELECT Id, Legacy_ContactId__c
                FROM Contact
                WHERE Legacy_ContactId__c IN ('ctc-list-1', 'ctc-list-2')
            ]) {
                idByLegacy.put(c.Legacy_ContactId__c, c.Id);
            }
            setRest('GET', BASE_PATH, null, new Map<String, String>{ 'role' => 'spouse' });
            RI_ContactRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(body.contains(idByLegacy.get('ctc-list-2')), 'Spouse contact must appear');
            System.assert(!body.contains(idByLegacy.get('ctc-list-1')), 'Primary contact should be filtered out');
        }
    }

    @IsTest
    static void getListClampsLimit() {
        System.assertEquals(RI_ContactService.MAX_LIMIT, RI_ContactService.clampLimit(500));
        System.assertEquals(RI_ContactService.DEFAULT_LIMIT, RI_ContactService.clampLimit(null));
    }

    @IsTest
    static void deleteRemovesContactReturns200() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/ctc-list-1', null, null);
            RI_ContactRestApi.handleDelete();
            System.assertEquals(200, RestContext.response.statusCode);
            System.assertEquals(0, [SELECT COUNT() FROM Contact WHERE Legacy_ContactId__c = 'ctc-list-1']);
        }
    }

    @IsTest
    static void deleteUnknownReturns404() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/nope', null, null);
            RI_ContactRestApi.handleDelete();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void deleteMissingIdReturns400() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH, null, null);
            RI_ContactRestApi.handleDelete();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }
}
