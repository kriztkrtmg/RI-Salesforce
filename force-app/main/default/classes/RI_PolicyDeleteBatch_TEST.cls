@isTest
private class RI_PolicyDeleteBatch_TEST {

    @isTest
    static void testRI_PolicyDeleteBatch() {
        // Create admin user
        User adminUser = RI_TestUtility.createAdminUser();

        // Run the test as the admin user
        System.runAs(adminUser) {
            
        // Create test data
        Account testAccount = new Account(Name='Test Account');
        insert testAccount;

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
        for (Integer i = 0; i < 5; i++) {
            policies.add(RI_TestUtility.createPolicy(testAccount.Id, null, false));
        }
        insert policies;

        // Retrieve policy IDs for deletion
        List<Id> policyIdsToDelete = new List<Id>();
        for (VRNA__Policy__c policy : policies) {
            policyIdsToDelete.add(policy.Id);
        }
        // Test the batch execution
        Test.startTest();
        // Create batch instance
        RI_PolicyDeleteBatch deletePolicyBatch = new RI_PolicyDeleteBatch(policyIdsToDelete);
        Database.executeBatch(deletePolicyBatch);
        Test.stopTest();
            
        // Verify that policies have been deleted
        List<VRNA__Policy__c> policiesAfterDelete = [SELECT Id FROM VRNA__Policy__c WHERE Id IN :policyIdsToDelete];
        System.assertEquals(0, policiesAfterDelete.size(), 'Policies should be deleted');
        }

    }
}