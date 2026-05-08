@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
private class RI_AgencyCrudRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/agencies';

    @TestSetup
    static void setup() {
        User admin = RI_SubmissionApi_TestData.adminUser();
        System.runAs(admin) {
            insert new List<Agency__c>{
                new Agency__c(
                    Name = 'Existing Agency 1',
                    External_Agency_Id__c = 'agc-list-1',
                    Agency_Status__c = 'Active',
                    Agency_Type__c = 'Retail'
                ),
                new Agency__c(
                    Name = 'Existing Agency 2',
                    External_Agency_Id__c = 'agc-list-2',
                    Agency_Status__c = 'Suspended',
                    Agency_Type__c = 'Franchise'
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
    static void postCreatesAgencyReturns201() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            String body =
                '{"externalAgencyId":"agc-new-1","name":"New Retail Agency",' +
                '"agencyStatus":"Onboarding","agencyType":"Retail",' +
                '"dbaName":"NRA","agencyOwnerEmail":"owner@example.com"}';
            setRest('POST', BASE_PATH, body, null);
            RI_AgencyRestApi.handlePost();
            System.assertEquals(201, RestContext.response.statusCode);
            Agency__c a = [
                SELECT Name, External_Agency_Id__c, Agency_Status__c, Agency_Type__c, DBA_Name__c
                FROM Agency__c
                WHERE External_Agency_Id__c = 'agc-new-1'
            ];
            System.assertEquals('New Retail Agency', a.Name);
            System.assertEquals('Onboarding', a.Agency_Status__c);
            System.assertEquals('NRA', a.DBA_Name__c);
        }
    }

    @IsTest
    static void postDuplicateExternalIdReturns409() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            String body =
                '{"externalAgencyId":"agc-list-1","name":"Dup",' + '"agencyStatus":"Active","agencyType":"Retail"}';
            setRest('POST', BASE_PATH, body, null);
            RI_AgencyRestApi.handlePost();
            System.assertEquals(409, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postMissingRequiredReturns400() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            String body = '{"externalAgencyId":"agc-incomplete","name":"NoStatus"}';
            setRest('POST', BASE_PATH, body, null);
            RI_AgencyRestApi.handlePost();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void postEmptyBodyReturns400() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('POST', BASE_PATH, '', null);
            RI_AgencyRestApi.handlePost();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getReadByExternalIdReturns200() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/agc-list-1', null, null);
            RI_AgencyRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(body.contains('agc-list-1'), 'Body should include externalAgencyId');
            System.assert(!body.contains('"id":"a0'), 'Body should not expose Salesforce Id');
        }
    }

    @IsTest
    static void getReadUnknownReturns404() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/no-such-agency', null, null);
            RI_AgencyRestApi.handleGet();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getListFiltersByStatus() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH, null, new Map<String, String>{ 'agencyStatus' => 'Suspended' });
            RI_AgencyRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(body.contains('agc-list-2'), 'Suspended agency must appear');
            System.assert(!body.contains('agc-list-1'), 'Active agency must be filtered out');
        }
    }

    @IsTest
    static void patchUpdatesAndReturns200() {
        // Tier__c is a restricted picklist with values {1, 2, 3, 4}.
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            String body = '{"dbaName":"Updated DBA","tier":"1"}';
            setRest('PATCH', BASE_PATH + '/agc-list-1', body, null);
            RI_AgencyRestApi.handlePatch();
            System.assertEquals(200, RestContext.response.statusCode);
            Agency__c a = [
                SELECT DBA_Name__c, Tier__c, Agency_Status__c
                FROM Agency__c
                WHERE External_Agency_Id__c = 'agc-list-1'
            ];
            System.assertEquals('Updated DBA', a.DBA_Name__c);
            System.assertEquals('1', a.Tier__c);
            System.assertEquals('Active', a.Agency_Status__c, 'PATCH must not change unspecified fields');
        }
    }

    @IsTest
    static void patchUnknownReturns404() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('PATCH', BASE_PATH + '/missing', '{"dbaName":"X"}', null);
            RI_AgencyRestApi.handlePatch();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void deleteSoftDeletesAndReturns200() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/agc-list-1', null, null);
            RI_AgencyRestApi.handleDelete();
            System.assertEquals(200, RestContext.response.statusCode);
            Agency__c a = [SELECT Agency_Status__c FROM Agency__c WHERE External_Agency_Id__c = 'agc-list-1'];
            System.assertEquals('Closed', a.Agency_Status__c);
        }
    }

    @IsTest
    static void deleteUnknownReturns404() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH + '/missing', null, null);
            RI_AgencyRestApi.handleDelete();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void deleteMissingIdReturns400() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('DELETE', BASE_PATH, null, null);
            RI_AgencyRestApi.handleDelete();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getListClampsLimit() {
        System.assertEquals(RI_AgencyService.MAX_LIMIT, RI_AgencyService.clampLimit(500));
        System.assertEquals(RI_AgencyService.DEFAULT_LIMIT, RI_AgencyService.clampLimit(null));
    }
}
