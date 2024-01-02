@isTest
public class RI_PolicyUpdateAgentOfRecordBatch_TEST {
    @isTest
    static void testBatch() {
        
        User csrUser = RI_TestUtility.createAdminUser();
        
        System.runAs(csrUser) {
            
            List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();
    
            // Create some policies with the required conditions
            Account testAccount = RI_TestUtility.createAccount('testAccount');
            insert testAccount;
            
            VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy1.Agent_of_Record__c = 'Mid-Term AOR';
            VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            VRNA__Policy__c testPolicy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy3.Agent_of_Record__c = 'Renewal AOR';
            
            testPolicies.addAll(new List<VRNA__Policy__c>{testPolicy1, testPolicy2, testPolicy3});
            
            insert testPolicies;
    
            Test.startTest();
            // Execute the batch
            RI_PolicyUpdateAgentOfRecordBatch batchInstance = new RI_PolicyUpdateAgentOfRecordBatch(new List<Id>{testPolicy1.Id, testPolicy2.Id, testPolicy3.Id});
            Database.executeBatch(batchInstance);
            Test.stopTest();
    
            // Verify that the policy status were updated correctly
            List<VRNA__Policy__c> updatedPolicies = [SELECT Id, Agent_of_Record__c FROM VRNA__Policy__c];
            System.assertEquals('Mid-Term AOR', updatedPolicies[0].Agent_of_Record__c, 'The policy1 agent of record should be updated to Mid-Term AOR.');
            System.assertEquals('Mid-Term AOR', updatedPolicies[2].Agent_of_Record__c, 'The policy3 agent of record be updated to Mid-Term AOR.');
            System.assertEquals('Mid-Term AOR', updatedPolicies[1].Agent_of_Record__c, 'The policy2 agent of record  should not be updated to Mid-Term AOR.');
    
        }
    }

}