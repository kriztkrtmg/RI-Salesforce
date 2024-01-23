@isTest
public class RI_Policy_UpdateBranchName_TEST {
	@isTest
    static void testBatch() {
        User csrUser = RI_TestUtility.createAdminUser();
        
        System.runAs(csrUser) {
                
            // Create some certificates with the required conditions
            Account testAccount = RI_TestUtility.createAccount('testAccount');
            insert testAccount;
            
			VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            insert testPolicy;
            
            Test.startTest();
            // Execute the batch
            RI_Policy_UpdateBranchName batchInstance = new RI_Policy_UpdateBranchName(new Map<Id, String>{testPolicy.Id => 'Florida United Insurance'});
            Database.executeBatch(batchInstance);
            Test.stopTest();
    
            // Verify that the description of operstions were updated correctly
            VRNA__Policy__c updatedPolicy = [SELECT Id, VRNA__Agency__c, VRNA__Branch__c FROM VRNA__Policy__c WHERE Id =: testPolicy.Id];
            System.assertEquals(updatedPolicy.VRNA__Agency__c, 'Renegade Insurance', 'Success Updating Agency Name');
            System.assertEquals(updatedPolicy.VRNA__Branch__c, 'Florida United Insurance', 'Success Updating Branch Name');
    
        }
    }
}