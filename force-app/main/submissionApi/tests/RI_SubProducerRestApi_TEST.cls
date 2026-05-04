@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
private class RI_SubProducerRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/sub-producers';

    @TestSetup
    static void setup() {
        User runner = RI_SubmissionApi_TestData.adminUser();

        // User insertion is wrapped in runAs to avoid mixed-DML errors when other
        // DML (Account/Agency/Agency_Member__c) runs in the same transaction.
        User subProducerUser;
        System.runAs(runner) {
            Profile sysAdmin = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
            subProducerUser = new User(
                Username = 'subproducer.test@renegadeinsurance.com.test',
                Email = 'subproducer.test@renegadeinsurance.com',
                LastName = 'SubProducer',
                FirstName = 'Test',
                Alias = 'subprtst',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                ProfileId = sysAdmin.Id,
                IsActive = true
            );
            insert subProducerUser;
        }

        System.runAs(runner) {
            Agency__c agency = new Agency__c(
                Name = 'Test Agency for SubProducer',
                External_Agency_Id__c = 'agc-sub-1',
                Agency_Status__c = 'Active',
                Agency_Type__c = 'Retail'
            );
            insert agency;

            // Employee_Record_Account__c is intentionally omitted: it has a tight lookup
            // filter (Employee record type + active employee flag), and the SubProducer
            // service no longer joins through that field. Tests don't need to satisfy
            // the filter for the API surface to work.
            insert new Agency_Member__c(
                User__c = subProducerUser.Id,
                Agency__c = agency.Id,
                Agency_Member_Role__c = 'Producer'
            );
        }
    }

    private static void setRest(String method, String uri, Map<String, String> params) {
        RestRequest req = new RestRequest();
        req.httpMethod = method;
        req.requestURI = uri;
        if (params != null) {
            req.params.putAll(params);
        }
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    @IsTest
    static void getReadByUsernameReturns200WithMemberships() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/subproducer.test@renegadeinsurance.com.test', null);
            RI_SubProducerRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                body.contains('subproducer.test@renegadeinsurance.com.test'),
                'Body must include the username'
            );
            System.assert(body.contains('agc-sub-1'), 'Body must include the joined external agency id');
            System.assert(!body.contains('"id":"005'), 'Body must not expose Salesforce User Id');
        }
    }

    @IsTest
    static void getReadUnknownReturns404() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/no-such-user@example.com', null);
            RI_SubProducerRestApi.handleGet();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getListReturnsMemberships() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH, new Map<String, String>{ 'limit' => '50' });
            RI_SubProducerRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                body.contains('subproducer.test@renegadeinsurance.com.test'),
                'List should include the seeded sub-producer'
            );
        }
    }

    @IsTest
    static void getListFiltersByAgency() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH, new Map<String, String>{ 'externalAgencyId' => 'agc-sub-1' });
            RI_SubProducerRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                body.contains('subproducer.test@renegadeinsurance.com.test'),
                'Member of agc-sub-1 should appear'
            );
        }
    }

    @IsTest
    static void getListFiltersByMissingAgencyReturnsEmpty() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH, new Map<String, String>{ 'externalAgencyId' => 'no-such-agency' });
            RI_SubProducerRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                !body.contains('subproducer.test@renegadeinsurance.com.test'),
                'Filter on a missing agency must return no members'
            );
        }
    }

    @IsTest
    static void getListClampsLimit() {
        System.assertEquals(RI_SubProducerService.MAX_LIMIT, RI_SubProducerService.clampLimit(500));
        System.assertEquals(RI_SubProducerService.DEFAULT_LIMIT, RI_SubProducerService.clampLimit(null));
    }
}
