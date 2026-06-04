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
            String callerEmail = dto.account.email;
            setRestContext('POST', BASE_PATH, bodyFor(dto));

            Test.startTest();
            RI_CapRestApi.handlePost();
            Test.stopTest();

            System.assertEquals(206, RestContext.response.statusCode, 'expected partial-success accepted response');
            // CAP discards caller-supplied accountId ('acc-a') — locate the new
            // account via the natural-key field instead.
            List<Account> accts = [SELECT Id FROM Account WHERE VRNA__Email__c = :callerEmail];
            System.assertEquals(1, accts.size());
            List<Submission__c> envelopes = [
                SELECT Id, Natural_Key_Hash__c, Status__c
                FROM Submission__c
                WHERE Account__c = :accts[0].Id
            ];
            System.assertEquals(1, envelopes.size());
            System.assert(String.isNotBlank(envelopes[0].Natural_Key_Hash__c), 'hash should be persisted');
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
    static void getListFiltersByIsActive() {
        // Two accounts: one with an active policy, one with an inactive policy.
        // Envelope-narrowing semantics — isActive=true returns only the account
        // that has a matching policy.
        Account acctActive = new Account(Name = 'Active Acct', Legacy_AccountId__c = 'acc-active-1');
        Account acctInactive = new Account(Name = 'Inactive Acct', Legacy_AccountId__c = 'acc-inactive-1');
        insert new List<Account>{ acctActive, acctInactive };
        insert new List<VRNA__Policy__c>{
            new VRNA__Policy__c(
                VRNA__Account__c = acctActive.Id,
                Legacy_PolicyId__c = 'pol-active-1',
                VRNA__Status__c = 'Active',
                Active_Policy__c = true
            ),
            new VRNA__Policy__c(
                VRNA__Account__c = acctInactive.Id,
                Legacy_PolicyId__c = 'pol-inactive-1',
                VRNA__Status__c = 'Cancelled',
                Active_Policy__c = false
            )
        };
        setRestContext('GET', BASE_PATH + '/list', null);
        RestContext.request.params.put('isActive', 'true');
        RI_CapRestApi.handleGet();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains(acctActive.Id), 'envelope for active account should appear: ' + body);
        System.assert(!body.contains(acctInactive.Id), 'envelope for inactive-only account should not appear');
    }

    @IsTest
    static void postSearchFiltersByIsActive() {
        // POST /api/v2/cap/search accepts isActive as a typed boolean in the body.
        Account acctActive = new Account(Name = 'Search Active', Legacy_AccountId__c = 'acc-search-active');
        Account acctInactive = new Account(Name = 'Search Inactive', Legacy_AccountId__c = 'acc-search-inactive');
        insert new List<Account>{ acctActive, acctInactive };
        insert new List<VRNA__Policy__c>{
            new VRNA__Policy__c(
                VRNA__Account__c = acctActive.Id,
                Legacy_PolicyId__c = 'pol-search-active-1',
                VRNA__Status__c = 'Active',
                Active_Policy__c = true
            ),
            new VRNA__Policy__c(
                VRNA__Account__c = acctInactive.Id,
                Legacy_PolicyId__c = 'pol-search-inactive-1',
                VRNA__Status__c = 'Cancelled',
                Active_Policy__c = false
            )
        };
        setRestContext('POST', BASE_PATH + '/search', '{"isActive":true}');
        RI_CapRestApi.handlePost();
        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains(acctActive.Id), 'active-policy account should appear: ' + body);
        System.assert(!body.contains(acctInactive.Id), 'inactive-only account should not appear');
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
    static void postWithoutAccountIdCreatesAccount() {
        // CAP discards caller-supplied IDs (server-owns-identity). When the
        // caller omits accountId, the server creates a fresh Account whose
        // identity is the Salesforce Id (not a Legacy_AccountId__c value).
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-genid', 'placeholder');
            dto.account.accountId = null;
            String callerEmail = dto.account.email;
            setRestContext('POST', BASE_PATH, bodyFor(dto));

            Test.startTest();
            RI_CapRestApi.handlePost();
            Test.stopTest();

            System.assertEquals(206, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            Map<String, Object> envelope = (Map<String, Object>) JSON.deserializeUntyped(body);
            Map<String, Object> data = (Map<String, Object>) envelope.get('data');
            System.assertNotEquals(null, data, 'response should include data block: ' + body);
            // SF Account Id is at the top level of the data block (set by
            // buildSubmissionDetail → `result.put('accountId', env.Account__c)`).
            String sfAccountId = (String) data.get('accountId');
            System.assert(
                String.isNotBlank(sfAccountId),
                'response should include the SF Account Id at data.accountId: ' + body
            );
            // Round-trip via SF Id and confirm CAP did NOT populate Legacy_AccountId__c.
            Account acct = [SELECT Id, Legacy_AccountId__c, VRNA__Email__c FROM Account WHERE Id = :sfAccountId];
            System.assertEquals(callerEmail, acct.VRNA__Email__c);
            System.assertEquals(null, acct.Legacy_AccountId__c, 'CAP must not populate Legacy_AccountId__c');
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

    // ------------------------------------------------------------------
    // Phase D — POST response is the same shape as GET
    // ------------------------------------------------------------------

    @IsTest
    static void postResponseEchoesSubmissionDetail() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-echo', 'acc-echo');
            setRestContext('POST', BASE_PATH, bodyFor(dto));

            Test.startTest();
            RI_CapRestApi.handlePost();
            Test.stopTest();

            String body = RestContext.response.responseBody.toString();
            Map<String, Object> envelope = (Map<String, Object>) JSON.deserializeUntyped(body);
            // Standard apiResponse wrapper: { statusCode, message, data: {...} }.
            // The submission detail lives under `data.submission`.
            Map<String, Object> data = (Map<String, Object>) envelope.get('data');
            System.assertNotEquals(null, data, 'response body should have a data block: ' + body);
            Map<String, Object> submission = (Map<String, Object>) data.get('submission');
            System.assertNotEquals(null, submission, 'data should include submission block: ' + body);

            // POST response carries the same submission detail GET returns.
            System.assert(submission.containsKey('submissionId'), 'submission should include submissionId: ' + body);
            System.assertEquals(
                'agency_height',
                submission.get('source'),
                'source from request body should echo back in response'
            );
            System.assertEquals(
                'AGT-001',
                submission.get('agentCode'),
                'agentCode from request body should echo back in response'
            );
            // Per-call signals from the ingest layer are at the data root.
            System.assert(data.containsKey('idempotent'), 'response should carry idempotent flag: ' + body);
        }
    }

    // ------------------------------------------------------------------
    // Phase B — GET surfaces the underwriting map
    // ------------------------------------------------------------------

    @IsTest
    static void getResponseIncludesUnderwritingMap() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account acct = new Account(Name = 'UW Echo Acct', Legacy_AccountId__c = 'acc-uw-echo');
            insert acct;

            // Build an underwriting disclosure + attributes off the same path
            // production uses.
            Map<String, Object> uw = new Map<String, Object>{ 'priorLossOrClaim5yr' => true, 'lapseDays' => 7 };
            Id disclosureId = RI_CapUnderwritingService.persist(uw, acct.Id);
            System.assertNotEquals(null, disclosureId, 'disclosure should persist');

            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-uw-echo',
                Status__c = 'completed',
                Account__c = acct.Id,
                Underwriting__c = disclosureId
            );
            insert env;

            setRestContext('GET', BASE_PATH + '/acc-uw-echo', null);
            Test.startTest();
            RI_CapRestApi.handleGet();
            Test.stopTest();

            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            Map<String, Object> envelope = (Map<String, Object>) JSON.deserializeUntyped(body);
            // Standard apiResponse wrapper — unwrap `data` before reading payload keys.
            Map<String, Object> data = (Map<String, Object>) envelope.get('data');
            System.assertNotEquals(null, data, 'response body should have a data block: ' + body);

            System.assert(data.containsKey('underwriting'), 'GET response should include underwriting block: ' + body);
            Map<String, Object> uwOut = (Map<String, Object>) data.get('underwriting');
            System.assertEquals('true', uwOut.get('priorLossOrClaim5yr'), 'underwriting attribute should round-trip');
            System.assertEquals(
                '7',
                uwOut.get('lapseDays'),
                'underwriting numeric attribute should round-trip as text'
            );
        }
    }

    // ------------------------------------------------------------------
    // Phase C — GET surfaces callback delivery history
    // ------------------------------------------------------------------

    @IsTest
    static void getResponseIncludesCallbacks() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account acct = new Account(Name = 'CB Echo Acct', Legacy_AccountId__c = 'acc-cb-echo');
            insert acct;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-cb-echo',
                Status__c = 'completed',
                Account__c = acct.Id
            );
            insert env;

            // New generic-callback model: one RI_Callback__c row per parent;
            // retries mutate the same row in place. Insert one row in `failed`
            // state with the latest attempt count to mirror what production
            // would persist after a couple of retry cycles.
            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
                URL__c = 'https://example.com/cb',
                Status__c = 'failed',
                Attempt_Number__c = 2,
                HTTP_Status_Code__c = 503,
                Error_Message__c = 'service unavailable'
            );
            insert cb;
            cb = [SELECT Id, Name FROM RI_Callback__c WHERE Id = :cb.Id];
            env.Callback_Name__c = cb.Name;
            update env;

            setRestContext('GET', BASE_PATH + '/acc-cb-echo', null);
            Test.startTest();
            RI_CapRestApi.handleGet();
            Test.stopTest();

            System.assertEquals(200, RestContext.response.statusCode);
            String body = RestContext.response.responseBody.toString();
            Map<String, Object> envelope = (Map<String, Object>) JSON.deserializeUntyped(body);
            // Standard apiResponse wrapper — unwrap `data` before reading payload keys.
            Map<String, Object> data = (Map<String, Object>) envelope.get('data');
            System.assertNotEquals(null, data, 'response body should have a data block: ' + body);

            System.assert(data.containsKey('callbacks'), 'GET response should include callbacks array: ' + body);
            List<Object> callbacks = (List<Object>) data.get('callbacks');
            // New model: one callback row per parent (retries mutate in place,
            // not append new rows). The projection returns a 1-entry list.
            System.assertEquals(1, callbacks.size(), 'one callback row per parent in the new model');
            Map<String, Object> entry = (Map<String, Object>) callbacks[0];
            System.assertEquals(2, entry.get('attemptNumber'), 'latest attempt count reflected');
            System.assertEquals('failed', entry.get('status'));
            System.assertEquals(RI_CallbackEvents.SUBMISSION_CREATED, entry.get('eventType'));
            // Heavy payload fields must NOT be surfaced.
            System.assert(
                !entry.containsKey('requestPayload'),
                'requestPayload should never be surfaced in GET response'
            );
            System.assert(!entry.containsKey('responseBody'), 'responseBody should never be surfaced in GET response');
        }
    }

    // ------------------------------------------------------------------
    // GET /api/v2/cap/submissions/{id}
    //   {id} accepts Submission__c.Id OR External_Submission_Id__c (xSubmissionId).
    // ------------------------------------------------------------------

    @IsTest
    static void getSubmissionsBySfIdReturnsEnvelope() {
        Account acct = new Account(Name = 'Sub-GET SF', Legacy_AccountId__c = 'acc-subget-sfid');
        insert acct;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-subget-sfid',
            Status__c = 'completed',
            Account__c = acct.Id,
            External_Submission_Id__c = 'AH-SUBGET-SFID',
            Policy_Outcomes_JSON__c = '[{"policyIndex":0,"status":"ok"}]'
        );
        insert env;

        setRestContext('GET', BASE_PATH + '/submissions/' + env.Id, null);
        RI_CapRestApi.handleGet();

        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        // Same envelope shape as the accountId GET.
        System.assert(body.contains('"submissionId":"' + env.Id + '"'), body);
        System.assert(body.contains('"status":"completed"'), body);
    }

    @IsTest
    static void getSubmissionsByExternalIdReturnsEnvelope() {
        Account acct = new Account(Name = 'Sub-GET Ext', Legacy_AccountId__c = 'acc-subget-ext');
        insert acct;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-subget-ext',
            Status__c = 'completed',
            Account__c = acct.Id,
            External_Submission_Id__c = 'AH-SUBGET-EXT-001',
            Policy_Outcomes_JSON__c = '[{"policyIndex":0,"status":"ok"}]'
        );
        insert env;

        setRestContext('GET', BASE_PATH + '/submissions/AH-SUBGET-EXT-001', null);
        RI_CapRestApi.handleGet();

        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        // Resolved via External_Submission_Id__c — same SF Id returned.
        System.assert(body.contains('"submissionId":"' + env.Id + '"'), body);
        System.assert(body.contains('"status":"completed"'), body);
    }

    @IsTest
    static void getSubmissionsUnknownIdReturns404() {
        setRestContext('GET', BASE_PATH + '/submissions/no-such-id', null);
        RI_CapRestApi.handleGet();
        System.assertEquals(404, RestContext.response.statusCode);
    }

    @IsTest
    static void getSubmissionsDuplicateExternalIdReturnsMostRecent() {
        // Same xSubmissionId on two envelopes — the GET resolver uses
        // ORDER BY CreatedDate DESC LIMIT 2, so the most recently created
        // wins. Mirrors the accountId GET's "latest snapshot" semantics.
        Account acct = new Account(Name = 'Sub-GET Dup', Legacy_AccountId__c = 'acc-subget-dup');
        insert acct;

        Submission__c older = new Submission__c(
            Natural_Key_Hash__c = 'hash-subget-dup-1',
            Status__c = 'completed',
            Account__c = acct.Id,
            External_Submission_Id__c = 'AH-SUBGET-DUP',
            Policy_Outcomes_JSON__c = '[{"policyIndex":0,"status":"ok"}]'
        );
        insert older;

        Submission__c newer = new Submission__c(
            Natural_Key_Hash__c = 'hash-subget-dup-2',
            Status__c = 'completed',
            Account__c = acct.Id,
            External_Submission_Id__c = 'AH-SUBGET-DUP',
            Policy_Outcomes_JSON__c = '[{"policyIndex":0,"status":"ok"}]'
        );
        insert newer;

        // Sequential inserts in the same transaction can share a millisecond
        // CreatedDate — ORDER BY CreatedDate DESC then becomes ambiguous and
        // the SOQL engine can return either row. Force-set distinct
        // CreatedDate values so the assertion is deterministic.
        Test.setCreatedDate(older.Id, Datetime.now().addMinutes(-10));
        Test.setCreatedDate(newer.Id, Datetime.now());

        setRestContext('GET', BASE_PATH + '/submissions/AH-SUBGET-DUP', null);
        RI_CapRestApi.handleGet();

        System.assertEquals(200, RestContext.response.statusCode);
        String body = RestContext.response.responseBody.toString();
        System.assert(body.contains('"submissionId":"' + newer.Id + '"'), 'expected newer id, body=' + body);
    }
}
