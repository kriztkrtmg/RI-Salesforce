/**
 * @description Test class for RI_MCP_ReceptionistAPI REST endpoint.
 *              Covers POST /lookup with phone only, phone + policyNumber,
 *              phone + name, missing phone, empty body, and unsupported path.
 * @group       MCP API
 */
@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCP_ReceptionistAPI_TEST {
    private static final String BASE_URI = '/services/apexrest/api/v2/mcp/receptionist/';

    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('Receptionist Test');
        acc.Phone = '5559001234';
        acc.VRNA__Email__c = 'receptionist@test.com';
        acc.VRNA__First_Name__c = 'Jane';
        acc.VRNA__Last_Name__c = 'Smith';
        acc.BillingPostalCode = '30301';
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Policy_Number__c = 'REC-TEST-001';
        insert policy;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helpers
    // ─────────────────────────────────────────────────────────────────────────

    private static void setupPostContext(String uri, String body) {
        RestRequest req = new RestRequest();
        req.requestURI = uri;
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(body);
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    private static void setupNullBodyContext(String uri) {
        RestRequest req = new RestRequest();
        req.requestURI = uri;
        req.httpMethod = 'POST';
        req.requestBody = null;
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — phone only — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_phoneOnly_returns200() {
        String body = '{"phone":"5559001234"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'POST /lookup with phone only should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — phone + policyNumber — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_phoneAndPolicyNumber_returns200() {
        String body = '{"phone":"5559001234","policyNumber":"REC-TEST-001"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(
            200,
            RestContext.response.statusCode,
            'POST /lookup with phone + policyNumber should return 200'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — phone + first and last name — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_phoneAndName_returns200() {
        String body = '{"phone":"5559001234","firstName":"Jane","lastName":"Smith"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'POST /lookup with phone + name should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — phone + email — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_phoneAndEmail_returns200() {
        String body = '{"phone":"5559001234","email":"receptionist@test.com"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'POST /lookup with phone + email should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — phone + zipCode disambiguation — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_phoneAndZipCode_returns200() {
        String body = '{"phone":"5559001234","zipCode":"30301"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(
            200,
            RestContext.response.statusCode,
            'POST /lookup with phone + zipCode should return 200'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — missing phone field — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_missingPhone_returns400() {
        String body = '{"firstName":"Jane","lastName":"Smith"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST /lookup with missing phone should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — null body — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_nullBody_returns400() {
        setupNullBodyContext(BASE_URI + 'lookup');

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST /lookup with null body should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST — unsupported path — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPost_unsupportedPath_returns400() {
        String body = '{"phone":"5559001234"}';
        setupPostContext(BASE_URI + 'search', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'POST to unsupported path should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — exercises callPurpose branches of transferTargets
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostLookup_callPurposeSales_returns200() {
        String body = '{"phone":"5559001234","callPurpose":"sales"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
    }

    @isTest
    static void testPostLookup_callPurposeClaims_returns200() {
        String body = '{"phone":"5559001234","callPurpose":"claims"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
    }

    @isTest
    static void testPostLookup_unknownPhoneReturnsZeroMatches() {
        String body = '{"phone":"5559999999"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        System.assert(
            RestContext.response.responseBody.toString().contains('"matchCount":0'),
            'Phone with no matching account should return matchCount=0'
        );
    }

    @isTest
    static void testPostLookup_lobAndCarrierFilters_returns200() {
        String body = '{"phone":"5559001234","lob":"auto","carrierName":"Progressive"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
    }

    @isTest
    static void testPostLookup_dobFilter_returns200() {
        // Both parseable and unparseable DOB paths.
        String body = '{"phone":"5559001234","dateOfBirth":"1985-06-15"}';
        setupPostContext(BASE_URI + 'lookup', body);
        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();
        System.assertEquals(200, RestContext.response.statusCode);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /lookup — response surfaces account-level Account Manager and contacts
    // ─────────────────────────────────────────────────────────────────────────

    // ─────────────────────────────────────────────────────────────────────────
    // POST /task — assign to User-like role (Account Manager) — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostTask_assignToAccountManager_returns200() {
        Account acc = [SELECT Id FROM Account WHERE VRNA__Email__c = 'receptionist@test.com' LIMIT 1];
        String body =
            '{' +
            '"assigneeType":"AccountManager",' +
            '"assigneeId":"' +
            UserInfo.getUserId() +
            '",' +
            '"accountId":"' +
            acc.Id +
            '",' +
            '"whatId":"' +
            acc.Id +
            '",' +
            '"subject":"Missed forwarded call",' +
            '"description":"VAPI forwarded call not answered.",' +
            '"activityDate":"2026-06-01",' +
            '"type":"Call"' +
            '}';
        setupPostContext(BASE_URI + 'task', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(
            200,
            RestContext.response.statusCode,
            'POST /task should return 200 for valid User assignee'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /task — assign to Contact, falls back to Account Manager — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostTask_assignToContact_returns200() {
        Account acc = [SELECT Id FROM Account WHERE VRNA__Email__c = 'receptionist@test.com' LIMIT 1];
        acc.VRNA__Account_Manager__c = UserInfo.getUserId();
        update acc;
        Contact c = new Contact(AccountId = acc.Id, FirstName = 'Forwarded', LastName = 'Caller', Phone = '5559001234');
        insert c;

        String body =
            '{' +
            '"assigneeType":"Contact",' +
            '"assigneeId":"' +
            c.Id +
            '",' +
            '"accountId":"' +
            acc.Id +
            '",' +
            '"subject":"Missed forwarded call",' +
            '"activityDate":"2026-06-15"' +
            '}';
        setupPostContext(BASE_URI + 'task', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'POST /task with Contact assignee should return 200');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /task — missing required field — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostTask_missingAssignee_returns400() {
        String body = '{"subject":"Missed forwarded call","activityDate":"2026-06-01"}';
        setupPostContext(BASE_URI + 'task', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Missing assignee should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /task — invalid JSON body — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostTask_invalidJson_returns400() {
        String body = '{not valid json';
        setupPostContext(BASE_URI + 'task', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Invalid JSON should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /task — null body — 400
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostTask_nullBody_returns400() {
        setupNullBodyContext(BASE_URI + 'task');

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'Null body should return 400');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /task — phone-only payload resolves assignee + account — 200
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostTask_phoneResolution_returns200() {
        Account acc = [SELECT Id, Phone FROM Account WHERE VRNA__Email__c = 'receptionist@test.com' LIMIT 1];
        acc.VRNA__Account_Manager__c = UserInfo.getUserId();
        update acc;

        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        u.Phone = '5557009999';
        update u;

        String body =
            '{' +
            '"callerPhone":"' +
            acc.Phone +
            '",' +
            '"forwardedToPhone":"5557009999",' +
            '"subject":"Missed forwarded call (phone-resolved)",' +
            '"activityDate":"2026-06-01"' +
            '}';
        setupPostContext(BASE_URI + 'task', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Phone-only payload should return 200');
        System.assert(
            RestContext.response.responseBody.toString().contains('Receptionist task created successfully.'),
            'Response should confirm task creation'
        );
    }

    @isTest
    static void testPostLookup_responseIncludesAccountManagerAndContacts() {
        Account acc = [SELECT Id FROM Account WHERE VRNA__Email__c = 'receptionist@test.com' LIMIT 1];
        // Assign an active Account Manager so the accountManager block is populated.
        acc.VRNA__Account_Manager__c = UserInfo.getUserId();
        update acc;
        insert new Contact(
            AccountId = acc.Id,
            FirstName = 'Spouse',
            LastName = 'Smith',
            Email = 'spouse@test.com',
            Phone = '5559009999',
            MobilePhone = '5559008888',
            HomePhone = '5559007777',
            Title = 'Co-insured',
            MailingStreet = '742 Evergreen',
            MailingCity = 'Atlanta',
            // State/Country omitted — orgs with DCL (State and Country Picklist) enforcement
            // require *Code variants. The mailingAddress block presence is what we assert.
            MailingPostalCode = '30301'
        );

        String body = '{"phone":"5559001234"}';
        setupPostContext(BASE_URI + 'lookup', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        String responseJson = RestContext.response.responseBody.toString();
        System.assert(
            responseJson.contains('"accountManager"'),
            'Account block should include an accountManager when Account.VRNA__Account_Manager__c is set'
        );
        System.assert(responseJson.contains('"contacts"'), 'Account block should include a contacts array');
        System.assert(responseJson.contains('spouse@test.com'), 'Contact email should be present in the response');
        System.assert(
            responseJson.contains('"mobilePhone":"5559008888"'),
            'Contact mobilePhone should be present in the response'
        );
        System.assert(responseJson.contains('"mailingAddress"'), 'Contact mailingAddress block should be present');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST /task — dedupe path end-to-end: second call appends to existing Task
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testPostTask_dedupeEndToEnd_appendsDescriptionReturns200() {
        Account acc = [SELECT Id FROM Account WHERE VRNA__Email__c = 'receptionist@test.com' LIMIT 1];
        acc.VRNA__Account_Manager__c = UserInfo.getUserId();
        update acc;

        // Assign a known phone to the running User so forwardedToPhone resolution works.
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        u.Phone = '5557008888';
        update u;

        // Seed an open Task on this Account with Type = 'Call' so the second call dedupes.
        Task seed = new Task(
            WhatId = acc.Id,
            Subject = 'First missed call',
            Description = 'Seeded description.',
            ActivityDate = Date.today(),
            Type = 'Call',
            Status = 'Not Started',
            Priority = 'Normal'
        );
        insert seed;

        Integer tasksBefore = [SELECT COUNT() FROM Task WHERE WhatId = :acc.Id];

        // Second call — same account (resolved via callerPhone), same type.
        String body =
            '{"callerPhone":"5559001234",' +
            '"forwardedToPhone":"5557008888",' +
            '"subject":"Missed forwarded call — second",' +
            '"activityDate":"2026-06-15",' +
            '"type":"Call",' +
            '"description":"Caller called again."}';
        setupPostContext(BASE_URI + 'task', body);

        Test.startTest();
        RI_MCP_ReceptionistAPI.doPost();
        Test.stopTest();

        // No new Task should have been created.
        Integer tasksAfter = [SELECT COUNT() FROM Task WHERE WhatId = :acc.Id];
        System.assertEquals(tasksBefore, tasksAfter, 'Dedupe: no new Task inserted on second call');

        // The endpoint should still return 200.
        System.assertEquals(200, RestContext.response.statusCode, 'Dedupe path should return 200');
        System.assert(
            RestContext.response.responseBody.toString().contains('Receptionist task created successfully.'),
            'Response message should remain the same on dedupe'
        );

        // The seeded Task description should have the appended block.
        Task updated = [SELECT Description FROM Task WHERE Id = :seed.Id LIMIT 1];
        System.assert(updated.Description.contains('Seeded description.'), 'Original description preserved');
        System.assert(updated.Description.contains('Forwarded-call follow-up'), 'Appended marker present');
        System.assert(updated.Description.contains('Caller called again.'), 'New note appended');
    }
}
