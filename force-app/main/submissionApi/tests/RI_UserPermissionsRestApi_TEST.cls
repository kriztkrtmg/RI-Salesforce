@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts')
private class RI_UserPermissionsRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/users';

    @TestSetup
    static void setup() {
        User runner = RI_SubmissionApi_TestData.adminUser();
        System.runAs(runner) {
            Profile sysAdmin = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
            insert new List<User>{
                new User(
                    Username = 'permsubject.test@renegadeinsurance.com.test',
                    Email = 'permsubject.test@renegadeinsurance.com',
                    LastName = 'PermSubject',
                    FirstName = 'Test',
                    Alias = 'pmsubj',
                    TimeZoneSidKey = 'America/Los_Angeles',
                    EmailEncodingKey = 'UTF-8',
                    LanguageLocaleKey = 'en_US',
                    LocaleSidKey = 'en_US',
                    ProfileId = sysAdmin.Id,
                    VRNA__Producer__c = true,
                    IsActive = true
                ),
                // Username with "+" — a common Salesforce sandbox-suffix pattern.
                // Exercising the path-decode logic that previously turned "+" into a space.
                new User(
                    Username = 'jane+sandbox@renegadeinsurance.com.test',
                    Email = 'jane@renegadeinsurance.com',
                    LastName = 'Plus',
                    FirstName = 'Jane',
                    Alias = 'jplus',
                    TimeZoneSidKey = 'America/Los_Angeles',
                    EmailEncodingKey = 'UTF-8',
                    LanguageLocaleKey = 'en_US',
                    LocaleSidKey = 'en_US',
                    ProfileId = sysAdmin.Id,
                    IsActive = true
                )
            };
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

    /**
     * @description Tests run as the admin runner; we can't reliably grant a
     *              custom permission to that user inside a test transaction
     *              without committing metadata, so the service exposes a
     *              @TestVisible flag to bypass the gate. Each test exercises
     *              either the bypass path (most tests) or asserts the gate
     *              actively rejects (forbiddenWhenCustomPermissionMissing).
     */
    private static void disableCallerCheck() {
        RI_UserPermissionsService.callerCheckEnabled = false;
    }

    @IsTest
    static void getSnapshotReturns200WithExpectedShape() {
        disableCallerCheck();
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/permsubject.test@renegadeinsurance.com.test/permissions', null);
            RI_UserPermissionsRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(body.contains('permsubject.test@renegadeinsurance.com.test'), 'Body must include username');
            System.assert(body.contains('"businessFlags"'), 'Body must include businessFlags');
            System.assert(
                body.contains('"isProducer":true'),
                'Producer flag must be reflected from User.VRNA__Producer__c'
            );
            System.assert(body.contains('"objectPermissions"'), 'Body must include objectPermissions');
            System.assert(body.contains('"Account"'), 'Default object filter must surface Account');
            System.assert(!body.contains('create_x'), 'Reserved-word suffixes must not leak in JSON');
            System.assert(!body.contains('delete_x'), 'Reserved-word suffixes must not leak in JSON');
            System.assert(!body.contains('"id":"005'), 'Body must not expose Salesforce User Id');
        }
    }

    @IsTest
    static void getSnapshotRespectsObjectsParam() {
        disableCallerCheck();
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest(
                'GET',
                BASE_PATH + '/permsubject.test@renegadeinsurance.com.test/permissions',
                new Map<String, String>{ 'objects' => 'Account,Contact' }
            );
            RI_UserPermissionsRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(body.contains('"Account"'), 'Account must appear');
            System.assert(body.contains('"Contact"'), 'Contact must appear');
            System.assert(
                !body.contains('"Agency__c"'),
                'Agency__c must not appear when objects= is supplied without it'
            );
        }
    }

    @IsTest
    static void getSnapshotIncludesFlsWhenRequested() {
        disableCallerCheck();
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest(
                'GET',
                BASE_PATH + '/permsubject.test@renegadeinsurance.com.test/permissions',
                new Map<String, String>{ 'includeFls' => 'true', 'objects' => 'Account' }
            );
            RI_UserPermissionsRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(
                body.contains('"fieldPermissions"'),
                'Body must include fieldPermissions when includeFls=true'
            );
        }
    }

    @IsTest
    static void getSnapshotOmitsFlsByDefault() {
        disableCallerCheck();
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/permsubject.test@renegadeinsurance.com.test/permissions', null);
            RI_UserPermissionsRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(!body.contains('"fieldPermissions"'), 'Body must NOT include fieldPermissions by default');
        }
    }

    @IsTest
    static void getSnapshotUnknownUserReturns404() {
        disableCallerCheck();
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/no-such-user@example.com/permissions', null);
            RI_UserPermissionsRestApi.handleGet();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getCheckReturnsAllowedTrueForAdminProfile() {
        disableCallerCheck();
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest(
                'GET',
                BASE_PATH + '/permsubject.test@renegadeinsurance.com.test/permissions/check',
                new Map<String, String>{ 'object' => 'Account', 'action' => 'read' }
            );
            RI_UserPermissionsRestApi.handleGet();
            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            System.assert(body.contains('"allowed":true'), 'System Administrator profile should grant Account read');
        }
    }

    @IsTest
    static void getCheckRequiresParams() {
        disableCallerCheck();
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest(
                'GET',
                BASE_PATH + '/permsubject.test@renegadeinsurance.com.test/permissions/check',
                new Map<String, String>{ 'object' => 'Account' }
            );
            RI_UserPermissionsRestApi.handleGet();
            // RI_MissingParamException maps to 400 via RI_ErrorResponse default.
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getCheckRejectsUnknownAction() {
        disableCallerCheck();
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest(
                'GET',
                BASE_PATH + '/permsubject.test@renegadeinsurance.com.test/permissions/check',
                new Map<String, String>{ 'object' => 'Account', 'action' => 'pillage' }
            );
            RI_UserPermissionsRestApi.handleGet();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getMalformedPathReturns400() {
        disableCallerCheck();
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/someone/wrong-resource', null);
            RI_UserPermissionsRestApi.handleGet();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void getSnapshotHandlesUsernameWithLiteralPlus() {
        disableCallerCheck();
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            // Client sent the username with "+" verbatim in the path (legal per RFC 3986).
            // The previous bug decoded "+" as space and produced a 404.
            setRest('GET', BASE_PATH + '/jane+sandbox@renegadeinsurance.com.test/permissions', null);
            RI_UserPermissionsRestApi.handleGet();
            System.assertEquals(
                200,
                RestContext.response.statusCode,
                'Username with literal "+" must resolve, not 404'
            );
            System.assert(
                RestContext.response.responseBody.toString().contains('jane+sandbox'),
                'Response must echo the original username'
            );
        }
    }

    @IsTest
    static void getSnapshotHandlesUsernameWithPercentEncodedPlus() {
        disableCallerCheck();
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            // RFC-3986-conformant client percent-encodes the "+" as %2B.
            setRest('GET', BASE_PATH + '/jane%2Bsandbox@renegadeinsurance.com.test/permissions', null);
            RI_UserPermissionsRestApi.handleGet();
            System.assertEquals(
                200,
                RestContext.response.statusCode,
                'Percent-encoded "+" (%2B) in username must decode and resolve'
            );
            System.assert(
                RestContext.response.responseBody.toString().contains('jane+sandbox'),
                'Response must echo the decoded username'
            );
        }
    }

    @IsTest
    static void pathUtilDecodesPlusAndPercentEscapes() {
        // Direct unit test on the helper to lock the behavior.
        System.assertEquals('a+b', RI_RestPathUtil.decodePathSegment('a+b'), 'Literal "+" must be preserved');
        System.assertEquals('a+b', RI_RestPathUtil.decodePathSegment('a%2Bb'), 'Percent-encoded "+" must decode');
        System.assertEquals(
            'a@b.com',
            RI_RestPathUtil.decodePathSegment('a%40b.com'),
            'Percent-encoded "@" must decode'
        );
        System.assertEquals(
            'hello world',
            RI_RestPathUtil.decodePathSegment('hello%20world'),
            '%20 must decode to space'
        );
        System.assertEquals(null, RI_RestPathUtil.decodePathSegment(null));
        System.assertEquals('', RI_RestPathUtil.decodePathSegment(''));
    }

    @IsTest
    static void forbiddenWhenCustomPermissionMissing() {
        // Default state: callerCheckEnabled is true. The runner does NOT have
        // the RNG_Read_User_Permissions custom permission unless it's been
        // assigned in the org, so the service should reject.
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            setRest('GET', BASE_PATH + '/permsubject.test@renegadeinsurance.com.test/permissions', null);
            RI_UserPermissionsRestApi.handleGet();
            System.assertEquals(403, RestContext.response.statusCode);
        }
    }
}
