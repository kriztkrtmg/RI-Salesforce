@isTest
public class RI_PolicyUpdateCCVBatch_TEST {
@isTest
    static void testBatch() {
        
        User csrUser = RI_TestUtility.createAdminUser();
        
        System.runAs(csrUser) {
            
            List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();
    
            // Create some policies with the required conditions
            Account testAccount = RI_TestUtility.createAccount('testAccount');
            insert testAccount;
            
            VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy1.CCV_Policy__c = false;
            VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy2.CCV_Policy__c = true;
            VRNA__Policy__c testPolicy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            
            testPolicies.addAll(new List<VRNA__Policy__c>{testPolicy1, testPolicy2, testPolicy3});
            
            insert testPolicies;
    
            Test.startTest();
            // Execute the batch
            RI_PolicyUpdateCCVBatch batchInstance = new RI_PolicyUpdateCCVBatch(new List<Id>{testPolicy1.Id, testPolicy2.Id, testPolicy3.Id});
            Database.executeBatch(batchInstance);
            Test.stopTest();
    
            // Verify that the policy status were updated correctly
            List<VRNA__Policy__c> updatedPolicies = [SELECT Id, CCV_Policy__c FROM VRNA__Policy__c];
            System.assertEquals(true, updatedPolicies[0].CCV_Policy__c, 'The policy CCV should be true.');
            System.assertEquals(true, updatedPolicies[1].CCV_Policy__c, 'The policy CCV should be true.');
            System.assertEquals(true, updatedPolicies[2].CCV_Policy__c, 'The policy CCV should be true.');
    
        }
    }
}