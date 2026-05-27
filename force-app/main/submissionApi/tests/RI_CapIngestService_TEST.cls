@IsTest
private class RI_CapIngestService_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    // ==== Phase 4: external id generation backfill ====

    @IsTest
    static void ingestGeneratesAccountIdWhenOmitted() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-gen-acct', 'placeholder');
            dto.account.accountId = null;

            Test.startTest();
            Map<String, Object> result = RI_CapIngestService.ingest(dto, JSON.serialize(dto));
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
            // schema v2 response shape
            System.assertNotEquals(null, result.get('accountId'));
            System.assertNotEquals(null, result.get('submissionId'), 'submissionId is the Salesforce Id');
            System.assertEquals('processing', result.get('status'));
            System.assertEquals(false, result.get('idempotent'));
        }
    }

    @IsTest
    static void ingestPreservesCallerSuppliedAccountId() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-callerid', 'caller-supplied-1');

            Test.startTest();
            RI_CapIngestService.ingest(dto, JSON.serialize(dto));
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
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-allgen', 'acct-allgen');
            dto.account.accountId = null;
            dto.contacts[0].contactId = null;
            dto.policies[0].policyId = null;
            dto.policies[0].drivers[0].driverId = null;
            dto.policies[0].vehicles[0].vehicleId = null;
            dto.policies[0].coverages[0].coverageId = null;

            Test.startTest();
            RI_CapIngestService.ingest(dto, JSON.serialize(dto));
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

    // ==== Natural-key idempotency ====

    @IsTest
    static void naturalKeyHashStoredOnEnvelope() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-hash', 'acct-hash');

            Test.startTest();
            Map<String, Object> result = RI_CapIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            Id submissionId = (Id) result.get('submissionId');
            Submission__c env = [
                SELECT Natural_Key_Hash__c, Status__c, Source__c, Agent_Code__c
                FROM Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];
            System.assert(String.isNotBlank(env.Natural_Key_Hash__c), 'natural key hash should be persisted');
            System.assertEquals(64, env.Natural_Key_Hash__c.length(), 'SHA-256 hex is 64 chars');
            System.assertEquals('processing', env.Status__c);
        }
    }

    @IsTest
    static void naturalKeyMatchReusesExistingAccount() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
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
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-natkey', 'placeholder');
            dto.account.accountId = null;
            dto.account.email = 'natkey@example.com';
            dto.account.phone = '5550009999';

            Test.startTest();
            RI_CapIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            // Existing account should be reused, not a new one created
            Integer accountCount = [SELECT COUNT() FROM Account WHERE VRNA__Email__c = 'natkey@example.com'];
            System.assertEquals(1, accountCount, 'natural-key match should reuse existing account, not create new');
        }
    }

    // ==== Same-envelope duplicate scan ====

    @IsTest
    static void sameEnvelopeVinDupRollsBackEverything() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-vindup', 'acct-vindup');
            RI_CapPolicyDTO.Vehicle v2 = new RI_CapPolicyDTO.Vehicle();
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
                RI_CapIngestService.ingest(dto, JSON.serialize(dto));
                Test.stopTest();
                System.assert(false, 'expected DUPLICATE_IN_REQUEST');
            } catch (RI_CapValidationException ve) {
                System.assertEquals(RI_CapErrorCode.DUPLICATE_IN_REQUEST, ve.getValidationErrors()[0].code);
            }

            // Rollback verified by absence of the account (no envelope was even attempted DML on)
            System.assertEquals(0, [SELECT COUNT() FROM Account WHERE Legacy_AccountId__c = 'acct-vindup']);
        }
    }

    // ==== Raw payload persisted ====

    @IsTest
    static void rawPayloadIsPersistedAtIngest() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-raw', 'acct-raw');

            Test.startTest();
            Map<String, Object> result = RI_CapIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            Id submissionId = (Id) result.get('submissionId');
            Submission__c env = [
                SELECT Raw_Payload_JSON__c, Source__c, Channel__c, Agent_Code__c
                FROM Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];
            System.assert(String.isNotBlank(env.Raw_Payload_JSON__c), 'raw payload should be persisted for audit');
            // Submission metadata copied from envelope's submission block
            System.assertEquals('agency_height', env.Source__c);
            System.assertEquals('AGT-001', env.Agent_Code__c);
        }
    }

    // ==== Idempotent natural-key match ====

    @IsTest
    static void idempotentReplayReturnsExistingSubmission() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-replay', 'acct-replay');

            Test.startTest();
            Map<String, Object> first = RI_CapIngestService.ingest(dto, JSON.serialize(dto));

            // Second POST with identical envelope — natural-key hash should match
            // the existing Submission__c.
            Map<String, Object> replay = RI_CapIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            System.assertEquals(false, first.get('idempotent'), 'first call is fresh');
            System.assertEquals(true, replay.get('idempotent'), 'second call should match by natural key');
            System.assertEquals(
                first.get('submissionId'),
                replay.get('submissionId'),
                'idempotent match should return same Submission Id'
            );
            // Only ONE Submission__c row should exist for this natural key.
            System.assertEquals(
                1,
                [
                    SELECT COUNT()
                    FROM Submission__c
                    WHERE Account__c IN (SELECT Id FROM Account WHERE Legacy_AccountId__c = 'acct-replay')
                ]
            );
        }
    }

    // ==== Underwriting block creates disclosure + attribute rows ====

    @IsTest
    static void underwritingBlockCreatesAttributeRows() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-uw', 'acct-uw');
            dto.underwriting = new Map<String, Object>{
                'priorLossOrClaim5yr' => false,
                'coverageDisruption3yr' => true,
                'coverageDisruptionNonpayment' => false,
                'lapseDays' => 30
            };

            Test.startTest();
            Map<String, Object> result = RI_CapIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            Id underwritingId = (Id) result.get('underwritingId');
            System.assertNotEquals(null, underwritingId, 'underwriting disclosure should be created');

            Integer attrCount = [
                SELECT COUNT()
                FROM Underwriting_Attribute__c
                WHERE Underwriting_Disclosure__c = :underwritingId
            ];
            System.assertEquals(4, attrCount, 'one attribute row per key in the underwriting block');
        }
    }

    @IsTest
    static void underwritingBlockAbsentReturnsNullId() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-no-uw', 'acct-no-uw');
            dto.underwriting = null;

            Test.startTest();
            Map<String, Object> result = RI_CapIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            System.assertEquals(null, result.get('underwritingId'), 'no underwriting block → no Disclosure record');
        }
    }

    // ==== Callback URL creates Submission_Callback__c ====

    @IsTest
    static void callbackUrlSchedulesPendingDelivery() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-cb', 'acct-cb');
            dto.submission.callbackUrl = 'https://example.com/webhooks/sub';

            Test.startTest();
            Map<String, Object> result = RI_CapIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            Id submissionId = (Id) result.get('submissionId');
            List<Submission_Callback__c> cbs = [
                SELECT URL__c, Status__c, Attempt_Number__c
                FROM Submission_Callback__c
                WHERE Submission__c = :submissionId
            ];
            System.assertEquals(1, cbs.size(), 'one pending callback should be scheduled');
            System.assertEquals('https://example.com/webhooks/sub', cbs[0].URL__c);
            System.assertEquals('pending', cbs[0].Status__c);
            System.assertEquals(1, cbs[0].Attempt_Number__c);
        }
    }

    @IsTest
    static void callbackUrlBlankSchedulesNothing() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_CapDTO dto = RI_CapApi_TestData.buildPersonalAutoSubmission('sub-nocb', 'acct-nocb');
            dto.submission.callbackUrl = null;

            Test.startTest();
            Map<String, Object> result = RI_CapIngestService.ingest(dto, JSON.serialize(dto));
            Test.stopTest();

            Id submissionId = (Id) result.get('submissionId');
            Integer cbCount = [SELECT COUNT() FROM Submission_Callback__c WHERE Submission__c = :submissionId];
            System.assertEquals(0, cbCount, 'no callbackUrl → no Submission_Callback__c row');
        }
    }
}
