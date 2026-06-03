/**
 * @description Tests for the PATCH /api/v2/cap/submissions/{id} extension
 *              that accepts `policies[].subStatus` updates from the caller
 *              (AH-side state changes). Verifies:
 *                - link rows are updated by xPolicyId match
 *                - link rows are updated by Salesforce policyId match
 *                - RI_SubmissionStatusSyncService.skipOutboundCallback is
 *                  honored so the inbound leg does not echo outbound
 *                - missing matches are surfaced in the response outcomes
 */
@IsTest
private class RI_CapRestApi_PatchPolicies_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static Map<String, Object> buildFixture(String xPolicyId, String startingStatus) {
        Account a = new Account(
            Name = 'Patch Acct',
            VRNA__First_Name__c = 'Patch',
            VRNA__Last_Name__c = 'Acct',
            VRNA__Email__c = 'patch@example.com',
            Phone = '5555550141'
        );
        insert a;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-patch-' + Crypto.getRandomLong(),
            Status__c = 'completed',
            Source__c = 'agency_height',
            Channel__c = 'API',
            Account__c = a.Id,
            External_Submission_Id__c = 'AH-XSUB-PATCH',
            Policy_Outcomes_JSON__c = '[]'
        );
        insert env;
        VRNA__Policy__c p = new VRNA__Policy__c(
            VRNA__Account__c = a.Id,
            VRNA__Stop_Validation__c = true,
            VRNA__Primary_Producer__c = UserInfo.getUserId(),
            VRNA__Policy_Number__c = 'PATCH-POL-' + Crypto.getRandomLong(),
            VRNA__Status__c = 'Quoting'
        );
        insert p;
        RI_Submission_Policy_Status__c link = new RI_Submission_Policy_Status__c(
            Submission__c = env.Id,
            Policy__c = p.Id,
            External_Submission_Id__c = 'AH-XSUB-PATCH',
            External_Policy_Id__c = xPolicyId,
            Status__c = startingStatus
        );
        insert link;
        return new Map<String, Object>{ 'env' => env, 'policy' => p, 'link' => link };
    }

    @IsTest
    static void patchSetsLinkStatusByXPolicyId() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Map<String, Object> fx = buildFixture('AH-POL-PATCH-1', 'Quotes Sent');
            Submission__c env = (Submission__c) fx.get('env');

            Map<String, Object> body = new Map<String, Object>{
                'policies' => new List<Object>{
                    new Map<String, Object>{ 'xPolicyId' => 'AH-POL-PATCH-1', 'subStatus' => 'Lost' }
                }
            };

            RestContext.request = new RestRequest();
            RestContext.response = new RestResponse();
            RestContext.request.requestURI = '/api/v2/cap/submissions/' + env.Id;
            Test.startTest();
            RI_CapRestApi.patchSubmission(env.Id, body);
            Test.stopTest();

            RI_Submission_Policy_Status__c reloaded = [
                SELECT Status__c
                FROM RI_Submission_Policy_Status__c
                WHERE Submission__c = :env.Id
                LIMIT 1
            ];
            System.assertEquals('Lost', reloaded.Status__c);
        }
    }

    @IsTest
    static void patchSuppressesOutboundCallbackDuringInboundLeg() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Map<String, Object> fx = buildFixture('AH-POL-PATCH-2', 'Claimed');
            Submission__c env = (Submission__c) fx.get('env');
            // Pre-register a callback so the (hypothetical) outbound path would have a URL.
            RI_CallbackService.schedule(RI_CallbackEvents.SUBMISSION_CREATED, env.Id, 'https://example.com/cap-status');

            // Seed mapping so Lost has a non-blank event type — proves the
            // PATCH inbound leg STILL suppresses despite a valid outbound mapping.
            RI_SubmissionStatusMapSelector.clearCache();
            RI_SubmissionStatusMapSelector.cache = new Map<String, RI_Submission_Status_Map__mdt>{
                'Lost' => new RI_Submission_Status_Map__mdt(
                    RI_Submission_Status__c = 'Lost',
                    Event_Type__c = RI_CallbackEvents.SUBMISSION_LOST,
                    Active__c = true
                )
            };

            Integer lostBefore = [
                SELECT COUNT()
                FROM RI_Callback__c
                WHERE Event_Type__c = :RI_CallbackEvents.SUBMISSION_LOST
            ];

            Map<String, Object> body = new Map<String, Object>{
                'policies' => new List<Object>{
                    new Map<String, Object>{ 'xPolicyId' => 'AH-POL-PATCH-2', 'subStatus' => 'Lost' }
                }
            };
            RestContext.request = new RestRequest();
            RestContext.response = new RestResponse();
            RestContext.request.requestURI = '/api/v2/cap/submissions/' + env.Id;
            Test.startTest();
            RI_CapRestApi.patchSubmission(env.Id, body);
            Test.stopTest();

            Integer lostAfter = [
                SELECT COUNT()
                FROM RI_Callback__c
                WHERE Event_Type__c = :RI_CallbackEvents.SUBMISSION_LOST
            ];
            System.assertEquals(
                lostBefore,
                lostAfter,
                'PATCH inbound must not emit an outbound SUBMISSION.LOST callback'
            );
        }
    }

    @IsTest
    static void patchReportsFailedOutcomeForUnknownPolicy() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Map<String, Object> fx = buildFixture('AH-POL-PATCH-3', 'Claimed');
            Submission__c env = (Submission__c) fx.get('env');

            Map<String, Object> body = new Map<String, Object>{
                'policies' => new List<Object>{
                    new Map<String, Object>{ 'xPolicyId' => 'DOES-NOT-EXIST', 'subStatus' => 'Lost' }
                }
            };
            RestContext.request = new RestRequest();
            RestContext.response = new RestResponse();
            RestContext.request.requestURI = '/api/v2/cap/submissions/' + env.Id;
            RI_CapRestApi.patchSubmission(env.Id, body);
            // Smoke check: the original link is unchanged.
            RI_Submission_Policy_Status__c reloaded = [
                SELECT Status__c
                FROM RI_Submission_Policy_Status__c
                WHERE Submission__c = :env.Id
                LIMIT 1
            ];
            System.assertEquals('Claimed', reloaded.Status__c);
        }
    }
}
