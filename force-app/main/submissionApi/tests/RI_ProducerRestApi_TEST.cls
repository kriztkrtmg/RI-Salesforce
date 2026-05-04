@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
private class RI_ProducerRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/producers';

    @TestSetup
    static void setup() {
        // Provision a producer User. Done in a runAs block to avoid mixed-DML issues
        // when this setup runs inside a transaction that does other DML.
        User runner = RI_SubmissionApi_TestData.adminUser();
        System.runAs(runner) {
            Profile sysAdmin = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
            insert new User(
                Username = 'producer.test@renegadeinsurance.com.test',
                Email = 'producer.test@renegadeinsurance.com',
                LastName = 'Producer',
                FirstName = 'Test',
                Alias = 'prdtest',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                ProfileId = sysAdmin.Id,
                VRNA__Producer__c = true,
                IsActive = true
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
    static void getReadByUsernameReturns200() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/producer.test@renegadeinsurance.com.test', null);
            RI_ProducerRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                body.contains('producer.test@renegadeinsurance.com.test'),
                'Body should include the producer username'
            );
            System.assert(!body.contains('"id":"005'), 'Body should not expose Salesforce User Id');
        }
    }

    @IsTest
    static void getReadUnknownReturns404() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/no-such-user@example.com', null);
            RI_ProducerRestApi.handleGet();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getListReturnsProducers() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH, new Map<String, String>{ 'limit' => '50' });
            RI_ProducerRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                body.contains('producer.test@renegadeinsurance.com.test'),
                'List should include the seeded producer'
            );
        }
    }

    @IsTest
    static void getListActiveOnlyExcludesInactive() {
        // Mark the seeded producer inactive, then verify activeOnly excludes them.
        User runner = RI_SubmissionApi_TestData.adminUser();
        System.runAs(runner) {
            User u = [
                SELECT Id, IsActive
                FROM User
                WHERE Username = 'producer.test@renegadeinsurance.com.test'
                LIMIT 1
            ];
            u.IsActive = false;
            update u;
        }
        System.runAs(runner) {
            setRest('GET', BASE_PATH, new Map<String, String>{ 'activeOnly' => 'true' });
            RI_ProducerRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                !body.contains('producer.test@renegadeinsurance.com.test'),
                'Inactive producer must be filtered out'
            );
        }
    }

    @IsTest
    static void getListClampsLimit() {
        System.assertEquals(RI_ProducerService.MAX_LIMIT, RI_ProducerService.clampLimit(500));
        System.assertEquals(RI_ProducerService.DEFAULT_LIMIT, RI_ProducerService.clampLimit(null));
    }
}
