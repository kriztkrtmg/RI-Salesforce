@isTest
public class RI_PolicyNullPrimaryProducerBatch_TEST {
	@isTest
    static void testBatch() {
        
        User admin = RI_TestUtility.createAdminUser();
        
        System.runAs(admin) {
            List<Profile> adminProfiles = [SELECT Id
                                       FROM Profile
                                       WHERE Name = 'System Administrator'];
            
            User user = RI_TestUtility.createUser('firstName', 'lastName', adminProfiles[0].Id);
            
            user.Id = null;
            
            insert user;
            
            List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();
    
            // Create some policies with the required conditions
            Account testAccount = RI_TestUtility.createAccount('testAccount');
            insert testAccount;
            
            VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy1.VRNA__Primary_Producer__c = admin.Id;
            VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy2.VRNA__Primary_Producer__c = user.Id;
            
            testPolicies.addAll(new List<VRNA__Policy__c>{testPolicy1, testPolicy2});
            
            insert testPolicies;
    
            Test.startTest();
            // Execute the batch
            RI_PolicyNullifyPrimaryProducerBatch batchInstance = new RI_PolicyNullifyPrimaryProducerBatch(new List<Id>{testPolicy1.Id,testPolicy2.Id});
            Database.executeBatch(batchInstance);
            Test.stopTest();
    
            // Verify that the policy Primary Producer were updated correctly
            List<VRNA__Policy__c> updatedPolicies = [SELECT Id, VRNA__Primary_Producer__c, VRNA__House__c FROM VRNA__Policy__c];
            for (VRNA__Policy__c updatedPolicy : updatedPolicies) {
                if (updatedPolicy.Id == testPolicy1.Id) {
                    System.assertEquals(null, updatedPolicy.VRNA__Primary_Producer__c, 'The policy primary producer should be removed.');
                    System.assertEquals(true, updatedPolicy.VRNA__House__c, 'The policy house should be true.');
                } else if (updatedPolicy.Id == testPolicy2.Id) {
                    System.assertEquals(null, updatedPolicy.VRNA__Primary_Producer__c, 'The policy primary producer should be removed.');
                    System.assertEquals(true, updatedPolicy.VRNA__House__c, 'The policy house should be true.');
                }
}
        }
    }
}