@IsTest
private class RI_SubmissionIngestService_TEST {
    @TestSetup
    static void setup() {
        RI_SubmissionApi_TestData.adminUser();
    }

    // ==== Phase 4: external id generation backfill ====

    @IsTest
    static void ingestGeneratesAccountIdWhenOmitted() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-gen-acct', 'placeholder');
            dto.account.accountId = null;

            Test.startTest();
            Map<String, Object> result = RI_SubmissionIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            // Server should backfill dto.account.accountId with a 32-hex token.
            String generatedExternalId = dto.account.accountId;
            System.assertNotEquals(null, generatedExternalId, 'server should backfill external accountId');
            System.assert(generatedExternalId.length() >= 16, 'generated id should be a 32-hex token');
            System.assertEquals(
                1,
                [SELECT COUNT() FROM Account WHERE Legacy_AccountId__c = :generatedExternalId],
                'generated accountId should match exactly one account'
            );
            // The result map exposes the SF Id under `accountId` (internal use).
            System.assertNotEquals(null, result.get('accountId'));
            System.assertEquals('processing', result.get('ingestStatus'));
        }
    }

    @IsTest
    static void ingestPreservesCallerSuppliedAccountId() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission(
                'sub-callerid',
                'caller-supplied-1'
            );

            Test.startTest();
            RI_SubmissionIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            List<Account> accts = [
                SELECT Legacy_AccountId__c
                FROM Account
                WHERE Legacy_AccountId__c = 'caller-supplied-1'
            ];
            System.assertEquals(1, accts.size(), 'caller-supplied accountId must be preserved verbatim');
        }
    }

    @IsTest
    static void ingestGeneratesIdsForAllOmittedEntities() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-allgen', 'acct-allgen');
            dto.account.accountId = null;
            dto.contacts[0].contactId = null;
            dto.policies[0].policyId = null;
            dto.policies[0].drivers[0].driverId = null;
            dto.policies[0].vehicles[0].vehicleId = null;
            dto.policies[0].coverages[0].coverageId = null;

            Test.startTest();
            RI_SubmissionIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            // After ingest, the DTO should be backfilled with server-generated
            // 32-char hex tokens (no type prefix).
            System.assert(String.isNotBlank(dto.account.accountId), 'account.accountId should be backfilled');
            System.assert(String.isNotBlank(dto.contacts[0].contactId), 'contactId should be backfilled');
            System.assert(String.isNotBlank(dto.policies[0].policyId), 'policyId should be backfilled');
            System.assert(String.isNotBlank(dto.policies[0].drivers[0].driverId), 'driverId should be backfilled');
            System.assert(String.isNotBlank(dto.policies[0].vehicles[0].vehicleId), 'vehicleId should be backfilled');
            System.assert(
                String.isNotBlank(dto.policies[0].coverages[0].coverageId),
                'coverageId should be backfilled'
            );
        }
    }

    // ==== Phase 5: duplicate summary persistence ====

    @IsTest
    static void duplicateSummaryWrittenForNewAccountAndContacts() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-dups', 'acct-dups');

            Test.startTest();
            RI_SubmissionIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            Submission__c env = [
                SELECT Duplicate_Summary_JSON__c
                FROM Submission__c
                WHERE Submission_External_Id__c = 'sub-dups'
                LIMIT 1
            ];
            System.assert(String.isNotBlank(env.Duplicate_Summary_JSON__c), 'duplicate summary should be persisted');
            System.assert(env.Duplicate_Summary_JSON__c.contains('"account"'), 'should include account outcome');
            System.assert(
                env.Duplicate_Summary_JSON__c.contains('"outcome":"created"'),
                'first ingest should record created outcomes: ' + env.Duplicate_Summary_JSON__c
            );
        }
    }

    @IsTest
    static void naturalKeyMatchReusesExistingAccount() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            // Pre-existing account by the same email+phone
            Account existing = new Account(
                Name = 'Existing',
                Legacy_AccountId__c = 'acct-pre-existing',
                VRNA__Email__c = 'natkey@example.com',
                Phone = '5550009999',
                Creation_Source__c = 'Wholesale'
            );
            insert existing;

            // Submission with no accountId but matching natural key
            RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-natkey', 'placeholder');
            dto.account.accountId = null;
            dto.account.email = 'natkey@example.com';
            dto.account.phone = '5550009999';

            Test.startTest();
            Map<String, Object> result = RI_SubmissionIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            // Existing account should be reused, not a new one created
            Integer accountCount = [SELECT COUNT() FROM Account WHERE VRNA__Email__c = 'natkey@example.com'];
            System.assertEquals(1, accountCount, 'natural-key match should reuse existing account, not create new');

            Submission__c env = [
                SELECT Duplicate_Summary_JSON__c
                FROM Submission__c
                WHERE Submission_External_Id__c = 'sub-natkey'
                LIMIT 1
            ];
            System.assert(
                env.Duplicate_Summary_JSON__c.contains('"matchedBy":"email_phone"'),
                'summary should record email_phone match: ' + env.Duplicate_Summary_JSON__c
            );
        }
    }

    // ==== Phase 5: same-envelope duplicate scan ====

    @IsTest
    static void sameEnvelopeVinDupRollsBackEverything() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-vindup', 'acct-vindup');
            RI_SubmissionPolicyDTO.Vehicle v2 = new RI_SubmissionPolicyDTO.Vehicle();
            v2.vehicleId = 'veh-2';
            v2.vin = '1HGCV1F34LA000001'; // same as veh-1
            v2.year = 2024;
            v2.make = 'Honda';
            v2.model = 'Accord';
            v2.usage = 'pleasure';
            v2.ownershipType = 'owned';
            v2.primaryDriverRef = 'CO-1234567890';
            dto.policies[0].vehicles.add(v2);

            try {
                Test.startTest();
                RI_SubmissionIngestService.ingest(dto, JSON.serialize(dto));
                Test.stopTest();
                System.assert(false, 'expected DUPLICATE_IN_REQUEST');
            } catch (RI_SubmissionValidationException ve) {
                System.assertEquals(RI_SubmissionErrorCode.DUPLICATE_IN_REQUEST, ve.getValidationErrors()[0].code);
            }

            // No envelope, no account should have landed (rolled back / never started DML)
            System.assertEquals(0, [SELECT COUNT() FROM Submission__c WHERE Submission_External_Id__c = 'sub-vindup']);
            System.assertEquals(0, [SELECT COUNT() FROM Account WHERE Legacy_AccountId__c = 'acct-vindup']);
        }
    }

    // ==== Phase 6: canonical envelope cache populated at ingest ====

    @IsTest
    static void canonicalEnvelopeIsPersistedAtIngest() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-canon', 'acct-canon');

            Test.startTest();
            RI_SubmissionIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            Submission__c env = [
                SELECT
                    Canonical_Envelope_JSON__c,
                    Raw_Payload_JSON__c,
                    Source__c,
                    Channel__c,
                    Agent_Code__c,
                    API_Version__c
                FROM Submission__c
                WHERE Submission_External_Id__c = 'sub-canon'
                LIMIT 1
            ];
            System.assert(String.isNotBlank(env.Canonical_Envelope_JSON__c), 'canonical envelope should be cached');
            System.assert(String.isNotBlank(env.Raw_Payload_JSON__c), 'raw payload should be cached too');
            // Canonical should be parseable as JSON
            Object parsed = JSON.deserializeUntyped(env.Canonical_Envelope_JSON__c);
            System.assert(parsed instanceof Map<String, Object>, 'canonical should be a JSON object');
            // Should include key submission metadata
            System.assertEquals('agency_height', env.Source__c);
            System.assertEquals('AGT-001', env.Agent_Code__c);
            System.assertEquals('v2.0.0', env.API_Version__c);
        }
    }

    // ==== Idempotent replay still works ====

    @IsTest
    static void idempotentReplayReturnsCachedResult() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            RI_SubmissionDTO dto = RI_SubmissionApi_TestData.buildPersonalAutoSubmission('sub-replay', 'acct-replay');

            Test.startTest();
            RI_SubmissionIngestService.ingest(dto, JSON.serialize(dto));
            // Force the envelope to completed status
            Submission__c env = [SELECT Id FROM Submission__c WHERE Submission_External_Id__c = 'sub-replay' LIMIT 1];
            env.Ingest_Status__c = 'completed';
            update env;

            Map<String, Object> replay = RI_SubmissionIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            System.assertEquals(true, replay.get('cached'), 'replay should return cached: true');
            System.assertEquals('completed', replay.get('ingestStatus'));
        }
    }
}
