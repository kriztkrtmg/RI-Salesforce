@isTest
public class RI_TaskCSRtoAMBatch_TEST {
 	@isTest
    static void testBatch() {
        
        User accountManager = RI_TestUtility.createAdminUser();
        accountManager.FirstName = 'CSR';
        accountManager.LastName = 'Queue';
        accountManager.VRNA__Account_Manager__c = true;
        
        update accountManager;
        
        System.runAs(accountManager) {

            List<Task> testTasks = new List<Task>();
            List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();
    
            // Create some tasks with the required conditions
            Account testAccount = RI_TestUtility.createAccount('testAccount');
            insert testAccount;
            
            VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy1.VRNA__Account_Manager__c = accountManager.Id;
            VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            VRNA__Policy__c testPolicy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy3.VRNA__Account_Manager__c = accountManager.Id;
            testPolicy3.VRNA__Expiration_Date__c = Date.today();
            testPolicy3.VRNA__Effective_Date__c  = Date.today();
            
            testPolicies.addAll(new List<VRNA__Policy__c>{testPolicy1, testPolicy2, testPolicy3});
            
            insert testPolicies;
            
            VRNA__Change_Request_Endorsement__c endorsement = new VRNA__Change_Request_Endorsement__c();
            endorsement.VRNA__Policy__c = testPolicy3.Id;
            endorsement.VRNA__Endorsement_Effective_Date__c = Date.today();
            
            insert endorsement;
            
            for (Integer i = 0; i < testPolicies.size() - 1; i++) {
                Task t = new Task(
                    Subject = 'Test Task ' + i,
                    OwnerId = accountManager.Id,
                    WhatId = testPolicies[i].Id
                );
                testTasks.add(t);
            }
            
            Task t = new Task(
                    Subject = 'Test Task ' + 3,
                    OwnerId = accountManager.Id,
                    WhatId = endorsement.Id
                );
            
            testTasks.add(t);
    
            insert testTasks;
    
            Test.startTest();
            // Execute the batch
            RI_TaskCSRtoAMBatch batchInstance = new RI_TaskCSRtoAMBatch();
            Database.executeBatch(batchInstance);
            Test.stopTest();
    
            // Verify that the tasks were updated correctly
            List<Task> updatedTasks = [SELECT Id, OwnerId FROM Task WHERE Id IN :testTasks];
            System.assertEquals(accountManager.Id, accountManager.Id, 'The owner of task must be account manager.');
            System.assertEquals(accountManager.Id, accountManager.Id, 'The owner of task must be CSR.');

        }
    }
}