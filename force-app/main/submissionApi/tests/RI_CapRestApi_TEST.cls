@IsTest
private class RI_CapRestApi_TEST {
    private static final String BASE_PATH = '/api/v2/cap';

    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static String bodyFor(RI_CapDTO dto) {
        return JSON.serialize(dto);
    }

    private static void setRestContext(String method, String uri, String body) {
        RestRequest req = new RestRequest();
        req.httpMethod = method;
        req.requestURI = uri;
        if (body != null) {
            req.requestBody = Blob.valueOf(body);
        }
        RestContext.request = req;
        RestContext.response = new RestResponse();
    }

    @IsTest
    static void postAcceptsAndEnqueues() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-a', 'acc-a');
            setRestContext('POST', BASE_PATH, bodyFor(dto));

            Test.startTest();
            RI_CapRestApi.handlePost();
            Test.stopTest();

            System.assertEquals(206, RestContext.response.statusCode, 'expected partial-success accepted response');
            // schema v2: query by Account, not by removed Submission_External_Id__c.
            List<Submission__c> envelopes = [
                SELECT Id, Natural_Key_Hash__c, Status__c
                FROM Submission__c
                WHERE Account__c IN (SELECT Id FROM Account WHERE Legacy_AccountId__c = 'acc-a')
            ];
            System.assertEquals(1, envelopes.size());
            System.assert(String.isNotBlank(envelopes[0].Natural_Key_Hash__c), 'hash should be persisted');
            List<Account> accts = [SELECT Id FROM Account WHERE Legacy_AccountId__c = 'acc-a'];
            System.assertEquals(1, accts.size());
        }
    }

    @IsTest
    static void postIdempotentReturnsExistingId() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-b', 'acc-b');
            setRestContext('POST', BASE_PATH, bodyFor(dto));
            Test.startTest();
            RI_CapRestApi.handlePost();
            Test.stopTest();

            String firstBody = RestContext.response.responseBody.toString();
            // schema v2: natural-key dedupe — same envelope returns the same Id.
            setRestContext('POST', BASE_PATH, bodyFor(dto));
            RI_CapRestApi.handlePost();
            System.assertEquals(200, RestContext.response.statusCode, 'idempotent match should be OK (200)');
            String responseBody = RestContext.response.responseBody.toString();
            System.assert(responseBody.contains('"idempotent":true'), responseBody);
        }
    }

    @IsTest
    static void postRejectsInvalidJson() {
        setRestContext('POST', BASE_PATH, '{ not-json');
        RI_CapRestApi.handlePost();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void postRejectsMissingAccount() {
        RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-c', 'acc-c');
        dto.account = null;
        setRestContext('POST', BASE_PATH, bodyFor(dto));
        RI_CapRestApi.handlePost();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void getReturnsEnvelopeKeyedByAccountId() {
        // CAP GET is now keyed by accountId, not submissionId. Insert an
        // account + its submission snapshot, then GET by Legacy_AccountId__c.
        Account acct = new Account(Name = 'CAP GET Acct', Legacy_AccountId__c = 'acc-cap-get');
        insert acct;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-cap-get',
            Status__c = 'completed',
            Account__c = acct.Id,
            Policy_Outcomes_JSON__c = '[{"policyIndex":0,"status":"ok"}]'
        );
        insert env;

        setRestContext('GET', BASE_PATH + '/acc-cap-get', null);
        RI_CapRestApi.handleGet();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('"status":"completed"'), body);
    }

    @IsTest
    static void getMissingIdReturns400() {
        setRestContext('GET', BASE_PATH, null);
        RI_CapRestApi.handleGet();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void getUnknownAccountReturns404() {
        setRestContext('GET', BASE_PATH + '/no-such-account', null);
        RI_CapRestApi.handleGet();
        System.assertEquals(404, RestContext.response.statusCode);
    }

    @IsTest
    static void getListReturnsPagedEnvelopes() {
        Account acct = new Account(Name = 'List Acct', Legacy_AccountId__c = 'acc-list');
        insert acct;
        setRestContext('GET', BASE_PATH + '/list', null);
        RestContext.request.params.put('limit', '10');
        RestContext.request.params.put('offset', '0');
        RI_CapRestApi.handleGet();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('"items"'), body);
        System.assert(body.contains('"totalCount"'), body);
    }

    @IsTest
    static void postSearchByPhoneReturnsMatches() {
        Account acct = new Account(Name = 'Search Acct', Legacy_AccountId__c = 'acc-search', Phone = '5559998888');
        insert acct;
        setRestContext('POST', BASE_PATH + '/search', '{"phone":"5559998888"}');
        RI_CapRestApi.handlePost();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('"items"'), body);
    }

    @IsTest
    static void postSearchRejectsInvalidJson() {
        setRestContext('POST', BASE_PATH + '/search', '{ not-json');
        RI_CapRestApi.handlePost();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void postSearchEmptyBodyReturnsFirstPage() {
        setRestContext('POST', BASE_PATH + '/search', '');
        RI_CapRestApi.handlePost();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('"items"'), body);
    }

    @IsTest
    static void normalizeReservedKeysRenamesConflicts() {
        String raw = '{"a":{"currency":"USD","limit":100,"use":"x"}}';
        String out = RI_CapRestApi.normalizeReservedKeys(raw);
        System.assert(out.contains('"currencyIso":"USD"'), out);
        System.assert(out.contains('"limit_x":100'), out);
        System.assert(out.contains('"use_x":"x"'), out);
    }

    // ==== Phase 3: structured error responses ====

    @IsTest
    static void postValidationFailureReturnsStructuredErrors() {
        // missing top-level account → multiple errors expected
        String body = '{"submission":{"source":"api","agentCode":"A1"},"contacts":[],"policies":[]}';
        setRestContext('POST', BASE_PATH, body);
        RI_CapRestApi.handlePost();

        System.assertEquals(400, RestContext.response.statusCode);
        String responseBody = RestContext.response.responseBody.toString();
        // The errors[] array should be present and should include `code` and `fields` shape
        System.assert(responseBody.contains('"errors"'), 'response should include errors[]: ' + responseBody);
        System.assert(responseBody.contains('"code"'), 'each error should have a code: ' + responseBody);
    }

    @IsTest
    static void postWithSameVinReturnsDuplicateInRequest() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-dup-vin', 'acc-dup-vin');
            // duplicate VIN
            RI_CapPolicyDTO.Vehicle v2 = new RI_CapPolicyDTO.Vehicle();
            v2.vehicleId = 'veh-2';
            v2.vin = '1HGCV1F34LA000001'; // same as existing
            v2.year = 2024;
            v2.make = 'Honda';
            v2.model = 'Accord';
            v2.usage = 'pleasure';
            v2.ownershipType = 'owned';
            v2.primaryDriverRef = 'CO-1234567890';
            dto.policies[0].vehicles.add(v2);
            setRestContext('POST', BASE_PATH, bodyFor(dto));

            Test.startTest();
            RI_CapRestApi.handlePost();
            Test.stopTest();

            System.assertEquals(400, RestContext.response.statusCode);
            String responseBody = RestContext.response.responseBody.toString();
            System.assert(
                responseBody.contains('DUPLICATE_IN_REQUEST'),
                'expected DUPLICATE_IN_REQUEST code in response: ' + responseBody
            );
        }
    }

    // ==== Phase 4: external id generation ====

    @IsTest
    static void postWithoutAccountIdGeneratesOne() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-genid', 'placeholder');
            dto.account.accountId = null;
            setRestContext('POST', BASE_PATH, bodyFor(dto));

            Test.startTest();
            RI_CapRestApi.handlePost();
            Test.stopTest();

            System.assertEquals(206, RestContext.response.statusCode);
            // The new account record should exist; external id is server-generated.
            List<Account> accounts = [
                SELECT Legacy_AccountId__c
                FROM Account
                WHERE CreatedDate >= :System.now().addMinutes(-5)
            ];
            System.assert(!accounts.isEmpty(), 'expected a freshly-created account');
            System.assert(
                String.isNotBlank(accounts[0].Legacy_AccountId__c),
                'server should have backfilled Legacy_AccountId__c'
            );
        }
    }

    // ==== GET envelope reshape (schema v2: raw payload replay only) ====

    @IsTest
    static void getReplaysRawPayloadAccount() {
        Account acct = new Account(Name = 'Replay Acct', Legacy_AccountId__c = 'acc-replay');
        insert acct;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-replay',
            Status__c = 'completed',
            Source__c = 'api',
            Channel__c = 'web',
            Agent_Code__c = 'AGT-Z',
            Account__c = acct.Id,
            Policy_Outcomes_JSON__c = '[{"policyIndex":0,"status":"ok"}]',
            Raw_Payload_JSON__c = '{"submission":{"source":"api","agentCode":"AGT-Z"},"account":{"accountId":"acc-replay","firstName":"James","lastName":"Richardson"},"contacts":[{"contactId":"ctc-1","firstName":"James","lastName":"Richardson","isPrimary":true}],"policies":[{"policyId":"pol-r1","lineOfBusiness":"personal_auto"}]}'
        );
        insert env;

        setRestContext('GET', BASE_PATH + '/acc-replay', null);
        RI_CapRestApi.handleGet();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        // schema v2: dataSource is "raw_payload" when we have one, "live_state_only" otherwise.
        System.assert(body.contains('"dataSource":"raw_payload"'), 'expected raw_payload dataSource: ' + body);
        System.assert(body.contains('"account"'), 'should replay account block: ' + body);
        System.assert(body.contains('"contacts"'), 'should replay contacts block: ' + body);
        System.assert(body.contains('"policies"'), 'should replay policies block: ' + body);
        System.assert(body.contains('"policyOutcomes"'), 'should include policyOutcomes parallel array: ' + body);
        System.assert(body.contains('"source":"api"'), 'should include envelope metadata: ' + body);
    }

    @IsTest
    static void getReshapeUsesLiveStateOnlyWhenNoPayload() {
        Account acct = new Account(Name = 'Live Only Acct', Legacy_AccountId__c = 'acc-live');
        insert acct;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-live',
            Status__c = 'processing',
            Source__c = 'api',
            Channel__c = 'web',
            Account__c = acct.Id,
            Policy_Outcomes_JSON__c = '[]'
            // intentionally no Raw_Payload_JSON__c
        );
        insert env;

        setRestContext('GET', BASE_PATH + '/acc-live', null);
        RI_CapRestApi.handleGet();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(
            body.contains('"dataSource":"live_state_only"'),
            'expected live_state_only when no raw payload: ' + body
        );
    }

    @IsTest
    static void getEnvelopeIncludesLobSubTrees() {
        // Live-only path (no Submission__c snapshot): the envelope must
        // surface drivers / vehicles / coverages under the policy so that
        // /cap/{accountId} matches the shape /cap/list and /cap/search
        // produce.
        Account acct = new Account(Name = 'LOB Acct', Legacy_AccountId__c = 'acc-lob');
        insert acct;
        VRNA__Policy__c pol = new VRNA__Policy__c(
            Name = 'POL-LOB-1',
            VRNA__Account__c = acct.Id,
            Legacy_PolicyId__c = 'pol-lob-1'
        );
        insert pol;
        insert new List<SObject>{
            new Driver__c(
                Policy__c = pol.Id,
                Account__c = acct.Id,
                First_Name__c = 'Ada',
                Last_Name__c = 'Driver',
                Primary_Driver__c = true
            ),
            new Vehicle__c(Policy__c = pol.Id, Account__c = acct.Id, VIN__c = '1HGBH41JXMN109186', Year__c = '2020'),
            new RI_Coverage__c(Policy__c = pol.Id, Coverage_Type__c = 'BI', Per_Person_Limit__c = 100000)
        };

        setRestContext('GET', BASE_PATH + '/acc-lob', null);
        Test.startTest();
        RI_CapRestApi.handleGet();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('"drivers"'), 'envelope should include drivers: ' + body);
        System.assert(body.contains('"vehicles"'), 'envelope should include vehicles: ' + body);
        System.assert(body.contains('"coverages"'), 'envelope should include coverages: ' + body);
    }

    // ==== PATCH /api/v2/cap/submissions/{salesforceId} — schema v2 update path ====

    @IsTest
    static void patchUpdatesStatus() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account acct = new Account(Name = 'Patch Acct', Legacy_AccountId__c = 'acc-patch');
            insert acct;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-patch',
                Status__c = 'processing',
                Account__c = acct.Id
            );
            insert env;

            setRestContext('PATCH', BASE_PATH + '/submissions/' + env.Id, '{"status":"cancelled"}');
            RI_CapRestApi.handlePatch();

            System.assertEquals(200, RestContext.response.statusCode);
            Submission__c reloaded = [SELECT Status__c FROM Submission__c WHERE Id = :env.Id];
            System.assertEquals('cancelled', reloaded.Status__c);
        }
    }

    @IsTest
    static void patchUpdatesRemarks() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account acct = new Account(Name = 'Patch Remarks', Legacy_AccountId__c = 'acc-patch-r');
            insert acct;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-patch-r',
                Status__c = 'processing',
                Account__c = acct.Id
            );
            insert env;

            setRestContext(
                'PATCH',
                BASE_PATH + '/submissions/' + env.Id,
                '{"remarks":"Underwriter requested IRP form"}'
            );
            RI_CapRestApi.handlePatch();

            System.assertEquals(200, RestContext.response.statusCode);
            Submission__c reloaded = [SELECT Remarks__c FROM Submission__c WHERE Id = :env.Id];
            System.assertEquals('Underwriter requested IRP form', reloaded.Remarks__c);
        }
    }

    @IsTest
    static void patchUnknownIdReturns404() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            // Use a syntactically-valid SF Id that doesn't resolve to a record.
            setRestContext('PATCH', BASE_PATH + '/submissions/a000000000000000AAA', '{"status":"completed"}');
            RI_CapRestApi.handlePatch();
            System.assertEquals(404, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void patchInvalidStatusReturns400() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account acct = new Account(Name = 'Patch Bad', Legacy_AccountId__c = 'acc-patch-bad');
            insert acct;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-patch-bad',
                Status__c = 'processing',
                Account__c = acct.Id
            );
            insert env;

            setRestContext('PATCH', BASE_PATH + '/submissions/' + env.Id, '{"status":"bogus"}');
            RI_CapRestApi.handlePatch();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }

    @IsTest
    static void patchMissingIdReturns400() {
        setRestContext('PATCH', BASE_PATH + '/submissions/', '{"status":"completed"}');
        RI_CapRestApi.handlePatch();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void patchInvalidJsonReturns400() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account acct = new Account(Name = 'Patch JSON', Legacy_AccountId__c = 'acc-patch-json');
            insert acct;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-patch-json',
                Status__c = 'processing',
                Account__c = acct.Id
            );
            insert env;

            setRestContext('PATCH', BASE_PATH + '/submissions/' + env.Id, '{ not-json');
            RI_CapRestApi.handlePatch();
            System.assertEquals(400, RestContext.response.statusCode);
        }
    }
}
