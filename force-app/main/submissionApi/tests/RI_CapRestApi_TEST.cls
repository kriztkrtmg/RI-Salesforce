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
            List<Submission__c> envelopes = [
                SELECT Id, Submission_External_Id__c, Ingest_Status__c
                FROM Submission__c
                WHERE Submission_External_Id__c = 'sub-a'
            ];
            System.assertEquals(1, envelopes.size());
            List<Account> accts = [SELECT Id FROM Account WHERE Legacy_AccountId__c = 'acc-a'];
            System.assertEquals(1, accts.size());
        }
    }

    @IsTest
    static void postReplayReturnsCached() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-b', 'acc-b');
            setRestContext('POST', BASE_PATH, bodyFor(dto));
            Test.startTest();
            RI_CapRestApi.handlePost();
            Test.stopTest();

            // Force cached branch: mark envelope completed then replay.
            Submission__c env = [SELECT Id FROM Submission__c WHERE Submission_External_Id__c = 'sub-b' LIMIT 1];
            env.Ingest_Status__c = 'completed';
            update env;

            setRestContext('POST', BASE_PATH, bodyFor(dto));
            RI_CapRestApi.handlePost();
            System.assertEquals(200, RestContext.response.statusCode, 'replay should be OK (200)');
            String responseBody = RestContext.response.responseBody.toString();
            System.assert(responseBody.contains('"cached":true'), responseBody);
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
            Submission_External_Id__c = 'sub-x',
            Ingest_Status__c = 'completed',
            Account__c = acct.Id,
            Policy_Outcomes_JSON__c = '[{"policyIndex":0,"status":"ok"}]'
        );
        insert env;

        setRestContext('GET', BASE_PATH + '/acc-cap-get', null);
        RI_CapRestApi.handleGet();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('"ingestStatus":"completed"'), body);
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
        String body = '{"submission":{"submissionId":"sub-fail","source":"api","agentCode":"A1"},"contacts":[],"policies":[]}';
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

    // ==== Phase 6: GET reshape with canonical envelope replay ====

    @IsTest
    static void getReplaysCanonicalEnvelopeAccount() {
        Account acct = new Account(Name = 'Replay Acct', Legacy_AccountId__c = 'acc-replay');
        insert acct;
        Submission__c env = new Submission__c(
            Submission_External_Id__c = 'sub-replay',
            Ingest_Status__c = 'completed',
            Source__c = 'api',
            Channel__c = 'web',
            Agent_Code__c = 'AGT-Z',
            API_Version__c = 'v2.0.0',
            Account__c = acct.Id,
            Policy_Outcomes_JSON__c = '[{"policyIndex":0,"status":"ok"}]',
            Canonical_Envelope_JSON__c = '{"submission":{"submissionId":"sub-replay","source":"api","agentCode":"AGT-Z"},"account":{"accountId":"acc-replay","firstName":"James","lastName":"Richardson"},"contacts":[{"contactId":"ctc-1","firstName":"James","lastName":"Richardson","isPrimary":true}],"policies":[{"policyId":"pol-r1","lineOfBusiness":"personal_auto"}]}',
            Duplicate_Summary_JSON__c = '{"account":{"externalId":"acc-replay","outcome":"created","matchedBy":"generated"},"contacts":[]}'
        );
        insert env;

        setRestContext('GET', BASE_PATH + '/acc-replay', null);
        RI_CapRestApi.handleGet();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        // Replay shape: submission/account/contacts/policies should be present
        System.assert(body.contains('"dataSource":"cached"'), 'expected dataSource cached: ' + body);
        System.assert(body.contains('"account"'), 'should replay account block: ' + body);
        System.assert(body.contains('"contacts"'), 'should replay contacts block: ' + body);
        System.assert(body.contains('"policies"'), 'should replay policies block: ' + body);
        System.assert(body.contains('"policyOutcomes"'), 'should include policyOutcomes parallel array: ' + body);
        System.assert(body.contains('"duplicates"'), 'should surface duplicates summary: ' + body);
        System.assert(body.contains('"source":"api"'), 'should include envelope metadata: ' + body);
    }

    @IsTest
    static void getReshapeUsesReconstructedDataSourceWhenNoCache() {
        Account acct = new Account(Name = 'No Cache Acct', Legacy_AccountId__c = 'acc-noc');
        insert acct;
        Submission__c env = new Submission__c(
            Submission_External_Id__c = 'sub-noc',
            Ingest_Status__c = 'processing',
            Source__c = 'api',
            Channel__c = 'web',
            Account__c = acct.Id,
            Policy_Outcomes_JSON__c = '[]'
            // intentionally no Canonical_Envelope_JSON__c
        );
        insert env;

        setRestContext('GET', BASE_PATH + '/acc-noc', null);
        RI_CapRestApi.handleGet();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('"dataSource":"reconstructed"'), 'expected reconstructed when no cache: ' + body);
    }

    @IsTest
    static void getReshapeFallsBackToRawPayloadWhenNoCanonicalCache() {
        Account acct = new Account(Name = 'Raw Acct', Legacy_AccountId__c = 'acc-raw');
        insert acct;
        Submission__c env = new Submission__c(
            Submission_External_Id__c = 'sub-raw',
            Ingest_Status__c = 'failed',
            Account__c = acct.Id,
            Raw_Payload_JSON__c = '{"submission":{"submissionId":"sub-raw"},"account":{"firstName":"Rawly"}}',
            Policy_Outcomes_JSON__c = '[]'
        );
        insert env;

        setRestContext('GET', BASE_PATH + '/acc-raw', null);
        RI_CapRestApi.handleGet();
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('"dataSource":"reconstructed"'), body);
        System.assert(body.contains('"rawPayload"'), 'should surface raw payload as fallback: ' + body);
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
}
