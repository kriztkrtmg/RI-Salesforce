/**
 * @description Tests for RI_SubmissionPolicyStatusSelector — the bulk
 *              fetcher for RI_Submission_Policy_Status__c link rows.
 */
@IsTest
private class RI_SubmissionPolicyStatusSelector_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static Submission__c insertEnv() {
        Account a = new Account(
            Name = 'Sel Acct',
            VRNA__First_Name__c = 'Sel',
            VRNA__Last_Name__c = 'Test',
            VRNA__Email__c = 'sel@example.com',
            Phone = '5555550221'
        );
        insert a;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-sel-' + Crypto.getRandomLong(),
            Status__c = 'completed',
            Source__c = 'agency_height',
            Channel__c = 'API',
            Account__c = a.Id,
            Policy_Outcomes_JSON__c = '[]'
        );
        insert env;
        return env;
    }

    private static VRNA__Policy__c insertPolicy(Id accountId) {
        VRNA__Policy__c p = new VRNA__Policy__c(
            VRNA__Account__c = accountId,
            VRNA__Stop_Validation__c = true,
            VRNA__Primary_Producer__c = UserInfo.getUserId(),
            VRNA__Policy_Number__c = 'POL-SEL-' + Crypto.getRandomLong(),
            VRNA__Status__c = 'Pre-Qualification'
        );
        insert p;
        return p;
    }

    @IsTest
    static void byIdsReturnsRowsWithParentSubmissionProjected() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = insertEnv();
            VRNA__Policy__c p = insertPolicy(env.Account__c);
            RI_Submission_Policy_Status__c link = new RI_Submission_Policy_Status__c(
                Submission__c = env.Id,
                Policy__c = p.Id,
                External_Submission_Id__c = 'AH-XSUB-T1',
                External_Policy_Id__c = 'AH-POL-T1',
                Status__c = 'Unclaimed'
            );
            insert link;

            List<RI_Submission_Policy_Status__c> result = RI_SubmissionPolicyStatusSelector.byIds(
                new Set<Id>{ link.Id }
            );
            System.assertEquals(1, result.size());
            System.assertNotEquals(null, result[0].Submission__r, 'parent submission should be projected');
        }
    }

    @IsTest
    static void bySubmissionIdReturnsAllChildren() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = insertEnv();
            VRNA__Policy__c p1 = insertPolicy(env.Account__c);
            VRNA__Policy__c p2 = insertPolicy(env.Account__c);
            insert new List<RI_Submission_Policy_Status__c>{
                new RI_Submission_Policy_Status__c(Submission__c = env.Id, Policy__c = p1.Id, Status__c = 'Unclaimed'),
                new RI_Submission_Policy_Status__c(Submission__c = env.Id, Policy__c = p2.Id, Status__c = 'Unclaimed')
            };

            List<RI_Submission_Policy_Status__c> result = RI_SubmissionPolicyStatusSelector.bySubmissionId(env.Id);
            System.assertEquals(2, result.size());
        }
    }

    @IsTest
    static void byPolicyIdsMatchesViaPolicyLookup() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = insertEnv();
            VRNA__Policy__c p = insertPolicy(env.Account__c);
            insert new RI_Submission_Policy_Status__c(Submission__c = env.Id, Policy__c = p.Id, Status__c = 'Claimed');

            List<RI_Submission_Policy_Status__c> result = RI_SubmissionPolicyStatusSelector.byPolicyIds(
                new Set<Id>{ p.Id }
            );
            System.assertEquals(1, result.size());
            System.assertEquals('Claimed', result[0].Status__c);
        }
    }

    @IsTest
    static void emptyInputsReturnEmptyLists() {
        System.assertEquals(0, RI_SubmissionPolicyStatusSelector.byIds(null).size());
        System.assertEquals(0, RI_SubmissionPolicyStatusSelector.byIds(new Set<Id>()).size());
        System.assertEquals(0, RI_SubmissionPolicyStatusSelector.bySubmissionId(null).size());
        System.assertEquals(0, RI_SubmissionPolicyStatusSelector.byPolicyIds(null).size());
        System.assertEquals(0, RI_SubmissionPolicyStatusSelector.byPolicyIds(new Set<Id>()).size());
    }
}
