/**
 * @description Focused tests for the per-policy snapshot payload extension
 *              of RI_SubmissionUpdateCallbackHandler. Covers:
 *                - reverse-lookup of the Submission via Callback_Name__c
 *                - per-policy `policies[]` array sourced from link rows
 *                - `xSubmissionId` denormalized from the first link row
 *                - past-tense event name derivation (SUBMISSION.CLAIMED →
 *                  submission.claimed)
 */
@IsTest
private class RI_StatusEventPayload_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static RI_Callback__c provisionFixtureWithPolicies(
        String eventType,
        String xSubmissionId,
        List<String> xPolicyIds,
        List<String> linkStatuses
    ) {
        Account a = new Account(
            Name = 'PerPolicy Test',
            Legacy_AccountId__c = 'acc-pp-' + eventType.toLowerCase().replace('.', '-'),
            VRNA__First_Name__c = 'Per',
            VRNA__Last_Name__c = 'Policy',
            VRNA__Email__c = 'pp+' + eventType + '@example.com',
            Phone = '5555550133'
        );
        insert a;

        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-pp-' + eventType,
            Status__c = 'completed',
            Source__c = 'agency_height',
            Channel__c = 'API',
            Agent_Code__c = 'AGT-PP',
            Submitted_At__c = Datetime.now(),
            Account__c = a.Id,
            External_Submission_Id__c = xSubmissionId,
            Policy_Outcomes_JSON__c = '[]'
        );
        insert env;

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
        for (Integer i = 0; i < xPolicyIds.size(); i++) {
            policies.add(
                new VRNA__Policy__c(
                    VRNA__Account__c = a.Id,
                    VRNA__Stop_Validation__c = true,
                    VRNA__Primary_Producer__c = UserInfo.getUserId(),
                    VRNA__Policy_Number__c = 'PP-POL-' + Crypto.getRandomLong() + '-' + i,
                    VRNA__Status__c = 'Quoting'
                )
            );
        }
        insert policies;

        List<RI_Submission_Policy_Status__c> links = new List<RI_Submission_Policy_Status__c>();
        for (Integer i = 0; i < policies.size(); i++) {
            links.add(
                new RI_Submission_Policy_Status__c(
                    Submission__c = env.Id,
                    Policy__c = policies[i].Id,
                    External_Submission_Id__c = xSubmissionId,
                    External_Policy_Id__c = xPolicyIds[i],
                    Status__c = linkStatuses[i]
                )
            );
        }
        insert links;

        RI_Callback__c cb = new RI_Callback__c(
            Event_Type__c = eventType,
            URL__c = 'https://example.com/webhook',
            Status__c = 'pending',
            Attempt_Number__c = 1
        );
        insert cb;
        cb = [SELECT Id, Name, Event_Type__c FROM RI_Callback__c WHERE Id = :cb.Id];
        env.Callback_Name__c = cb.Name;
        update env;
        return cb;
    }

    @IsTest
    static void claimedPayloadCarriesPolicySnapshotAndExternals() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_Callback__c cb = provisionFixtureWithPolicies(
                RI_CallbackEvents.SUBMISSION_CLAIMED,
                'AH-XSUB-CLAIMED',
                new List<String>{ 'AH-POL-A', 'AH-POL-B' },
                new List<String>{ 'Claimed', 'Unclaimed' }
            );

            String body = new RI_SubmissionUpdateCallbackHandler().buildPayload(cb, 1);
            System.assertNotEquals(null, body);

            Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(body);
            System.assertEquals(
                'submission.claimed',
                parsed.get('event'),
                'event name should be lowercased SUBMISSION.CLAIMED'
            );
            System.assertEquals(RI_CallbackEvents.SUBMISSION_CLAIMED, parsed.get('eventType'));
            System.assertEquals('AH-XSUB-CLAIMED', parsed.get('xSubmissionId'));

            List<Object> policiesOut = (List<Object>) parsed.get('policies');
            System.assertEquals(2, policiesOut.size());

            // Spot-check first policy.
            Map<String, Object> first = (Map<String, Object>) policiesOut[0];
            System.assertNotEquals(null, first.get('policyId'));
            System.assertNotEquals(null, first.get('xPolicyId'));
            System.assertNotEquals(null, first.get('status'));
            System.assertEquals('Quoting', first.get('policyStatus'));
        }
    }

    @IsTest
    static void boundEventDerivesLowercasedName() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_Callback__c cb = provisionFixtureWithPolicies(
                RI_CallbackEvents.SUBMISSION_BOUND,
                'AH-XSUB-BOUND',
                new List<String>{ 'AH-POL-C' },
                new List<String>{ 'Bound' }
            );

            Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(
                new RI_SubmissionUpdateCallbackHandler().buildPayload(cb, 1)
            );
            System.assertEquals('submission.bound', parsed.get('event'));
            System.assertEquals(RI_CallbackEvents.SUBMISSION_BOUND, parsed.get('eventType'));
        }
    }

    @IsTest
    static void emptyExternalsAreOmittedFromPerPolicyBlock() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_Callback__c cb = provisionFixtureWithPolicies(
                RI_CallbackEvents.SUBMISSION_QUOTE_SENT,
                null, // no xSubmissionId
                new List<String>{ null }, // no xPolicyId
                new List<String>{ 'Quotes Sent' }
            );

            Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(
                new RI_SubmissionUpdateCallbackHandler().buildPayload(cb, 1)
            );
            System.assertEquals(null, parsed.get('xSubmissionId'));
            List<Object> policiesOut = (List<Object>) parsed.get('policies');
            Map<String, Object> only = (Map<String, Object>) policiesOut[0];
            System.assert(!only.containsKey('xPolicyId'), 'xPolicyId should be omitted when null');
        }
    }
}
