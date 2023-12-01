@SuppressWarnings( 'PMD.MethodNamingConventions, VariableNamingConventions' )
@isTest
private class RI_UpdatePolicyBatch_TEST {

    @isTest
    static void testBatchExecution() {
                
        Account account_legacy = RI_TestUtility.createAccount('Account legacy');
        insert account_legacy;
        
        Account account_new = new Account(Name='new account');
        account_new.Legacy_AccountId__c = account_legacy.Id;
        insert account_new;

        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];
        User adminUser = RI_TestUtility.createUser('test','test',adminProfiles[0].Id,false);
        adminUser.VRNA__Agency__c = 'test_agency';
        adminUser.VRNA__Branch__c = 'test_branch';
        insert adminUser;
        
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(account_new.Id,'Pre-Qualification',false);
        testPolicy.OwnerId = adminUser.Id;
        testPolicy.VRNA__Agency__c = adminUser.VRNA__Agency__c;
        testPolicy.VRNA__Branch__c = adminUser.VRNA__Branch__c;
        testPolicy.Legacy_AccountId__c = account_legacy.Id;
        insert testPolicy;

        // Start the batch
        Test.startTest();
        RI_UpdatePolicyBatch batchClassInstance = new RI_UpdatePolicyBatch();
        Database.executeBatch(batchClassInstance);
        Test.stopTest();

        // Verify the results
        VRNA__Policy__c updatedPolicy = [SELECT Id, VRNA__Account__c, VRNA__Agency__c, VRNA__Branch__c
                                         FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];
        
        System.assertEquals(account_new.Id, updatedPolicy.VRNA__Account__c, 'Policy should be updated with the correct account');
        System.assertEquals(adminUser.VRNA__Agency__c, updatedPolicy.VRNA__Agency__c, 'Policy should be updated with the correct agency');
        System.assertEquals(adminUser.VRNA__Branch__c, updatedPolicy.VRNA__Branch__c, 'Policy should be updated with the correct branch');
    }
}