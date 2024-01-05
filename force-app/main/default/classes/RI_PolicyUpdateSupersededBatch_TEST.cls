@isTest
public class RI_PolicyUpdateSupersededBatch_TEST {
	@isTest
    static void testBatch() {
        
        User csrUser = RI_TestUtility.createAdminUser();
        
        System.runAs(csrUser) {
                
            // Create some policies with the required conditions
            Account testAccount = RI_TestUtility.createAccount('testAccount');
            insert testAccount;
            
            VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            insert testPolicy1;
            
            VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy2.VRNA__Prior_Expired_Policy__c = testPolicy1.Id;
            insert testPolicy2;
                            
            Test.startTest();
            // Execute the batch
            RI_PolicyUpdateSupersededBatch batchInstance = new RI_PolicyUpdateSupersededBatch(new List<Id>{testPolicy1.Id, testPolicy2.Id});
            Database.executeBatch(batchInstance);
            Test.stopTest();
    
            // Verify that the policy Superseded by were updated correctly
            List<VRNA__Policy__c> updatedPolicies = [SELECT Id, VRNA__Superseded_By__c FROM VRNA__Policy__c];
            System.assertEquals(testPolicy2.Id, updatedPolicies[0].VRNA__Superseded_By__c, 'The policy Superseded by should be updated.');
    
        }
    }
}