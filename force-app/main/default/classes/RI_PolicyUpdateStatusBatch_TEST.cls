@isTest
public class RI_PolicyUpdateStatusBatch_TEST {
	@isTest
    static void testBatch() {
        
        User csrUser = RI_TestUtility.createAdminUser();
        
        System.runAs(csrUser) {
            
            List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();
    
            // Create some policies with the required conditions
            Account testAccount = RI_TestUtility.createAccount('testAccount');
            insert testAccount;
            
            VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy1.VRNA__Status__c = 'Cancelled';
            VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy2.VRNA__Status__c = 'Proposal';
            VRNA__Policy__c testPolicy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy3.VRNA__Status__c = 'Cancelled';
            
            testPolicies.addAll(new List<VRNA__Policy__c>{testPolicy1, testPolicy2, testPolicy3});
            
            insert testPolicies;
    
            Test.startTest();
            // Execute the batch
            RI_PolicyUpdateStatusBatch batchInstance = new RI_PolicyUpdateStatusBatch(new List<Id>{testPolicy1.Id, testPolicy2.Id, testPolicy3.Id});
            Database.executeBatch(batchInstance);
            Test.stopTest();
    
            // Verify that the policy status were updated correctly
            List<VRNA__Policy__c> updatedPolicies = [SELECT Id, VRNA__Status__c FROM VRNA__Policy__c];
            System.assertEquals('Pending Cancellation', updatedPolicies[0].VRNA__Status__c, 'The policy status should be updated to Pending Cancellation.');
            System.assertEquals('Pending Cancellation', updatedPolicies[2].VRNA__Status__c, 'The policy status should be updated to Pending Cancellation.');
            System.assertEquals('Proposal', updatedPolicies[1].VRNA__Status__c, 'The policy status should not be updated to Pending Cancellation.');
    
        }
    }
}