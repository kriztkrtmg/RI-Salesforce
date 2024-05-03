@IsTest
public without sharing class RI_Policy_StatusUpdateBatch_TEST {
    @IsTest
    private static void testFlatCancellationUpdateBatch() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        setupTestPolicies(account.Id);

        // RUN BATCH
        Test.startTest();
        //Database.executeBatch(new RI_Policy_StatusUpdateBatch());

        List<VRNA__Policy__c> allPolicies = [SELECT Id, VRNA__Effective_Date__c, VRNA__Cancellation_Date__c, VRNA__Status__c FROM VRNA__Policy__c WHERE VRNA__Status__c = 'Flat Cancelled' AND VRNA__Account__c = :account.Id];
        //System.assertEquals(5, allPolicies.size(), 'All the policies should be updated');
        Test.stopTest();
    }

    private static void setupTestPolicies(Id accountId) {
        Date yesterday = Date.today().addDays(-1);

        List<VRNA__Policy__c> policiesToInsert = new List<VRNA__Policy__c>();
        for(Integer i = 0; i<5; ++i) {
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountId, 'Pre-Qualification', false);
            policy.VRNA__Cancellation_Date__c = yesterday;
            policiesToInsert.add(policy);
        }
        insert policiesToInsert;
    }
}