@IsTest
private class RI_CapWebhookPayloadBuilder_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static Submission__c freshSubmission(String tag, String status) {
        Account a = new Account(Name = 'Hook ' + tag, Legacy_AccountId__c = 'acc-hook-' + tag);
        insert a;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-hook-' + tag,
            Status__c = status,
            Account__c = a.Id,
            Source__c = 'agency_height',
            Channel__c = 'api',
            Agent_Code__c = 'AGT-001',
            Submitted_At__c = Datetime.now(),
            Policy_Outcomes_JSON__c = '[{"policyIndex":0,"status":"ok"}]'
        );
        insert env;
        return env;
    }

    @IsTest
    static void buildReturnsNullForBlankSubmissionId() {
        Test.startTest();
        String body = RI_CapWebhookPayloadBuilder.build(null, 1);
        Test.stopTest();
        System.assertEquals(null, body);
    }

    @IsTest
    static void buildSurfacesCoreEnvelopeFields() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = freshSubmission('completed', 'completed');

            Test.startTest();
            String payload = RI_CapWebhookPayloadBuilder.build(env.Id, 1);
            Test.stopTest();

            System.assertNotEquals(null, payload);
            Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(payload);
            System.assertEquals('submission.completed', body.get('event'));
            System.assertEquals(env.Id, body.get('submissionId'));
            System.assertEquals(env.Account__c, body.get('accountId'));
            System.assertEquals('acc-hook-completed', body.get('legacyAccountId'));
            System.assertEquals('completed', body.get('status'));
            System.assertEquals('agency_height', body.get('source'));
            System.assertEquals('api', body.get('channel'));
            System.assertEquals('AGT-001', body.get('agentCode'));
            System.assertEquals(1, body.get('attemptNumber'));
            // policyOutcomes round-trips as a parsed list, not a string.
            System.assert(
                body.get('policyOutcomes') instanceof List<Object>,
                'policyOutcomes should be parsed JSON, not a raw string'
            );
        }
    }

    @IsTest
    static void eventReflectsStatus() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = freshSubmission('partial', 'partial');
            Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(
                RI_CapWebhookPayloadBuilder.build(env.Id, 2)
            );
            System.assertEquals('submission.partial', body.get('event'));
            System.assertEquals(2, body.get('attemptNumber'));
        }
    }

    @IsTest
    static void nullAttemptDefaultsToOne() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = freshSubmission('default', 'completed');
            Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(
                RI_CapWebhookPayloadBuilder.build(env.Id, null)
            );
            System.assertEquals(1, body.get('attemptNumber'));
        }
    }
}
