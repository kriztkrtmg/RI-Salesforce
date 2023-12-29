@isTest
public class RI_TaskCSRtoAMBatch_TEST {
 	@isTest
    static void testBatch() {
        
        User csrUser = RI_TestUtility.createAdminUser();
        csrUser.FirstName = 'CSR';
        csrUser.LastName = 'Queue';
        csrUser.VRNA__Account_Manager__c = true;
        
        update csrUser;
        
        System.runAs(csrUser) {
            
            List<Profile> adminProfiles = [SELECT Id
                                       FROM Profile
                                       WHERE Name = 'System Administrator'];
            
            User accountManager = RI_TestUtility.createUser('Account', 'Owner', adminProfiles[0].Id);
            accountManager.VRNA__Account_Manager__c = true;
            accountManager.Id = null;
        	insert accountManager;

            List<Task> testTasks = new List<Task>();
            List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();
    
            // Create some tasks with the required conditions
            Account testAccount = RI_TestUtility.createAccount('testAccount');
            insert testAccount;
            
            VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy1.VRNA__Account_Manager__c = accountManager.Id;
            VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy2.VRNA__Account_Manager__c = accountManager.Id;
            VRNA__Policy__c testPolicy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy3.VRNA__Account_Manager__c = accountManager.Id;
            
            testPolicies.addAll(new List<VRNA__Policy__c>{testPolicy1, testPolicy2, testPolicy3});
            
            insert testPolicies;
            
            for (Integer i = 0; i < testPolicies.size(); i++) {
                Task t = new Task(
                    Subject = 'Test Task ' + i,
                    OwnerId = csrUser.Id,
                    WhatId = testPolicies[i].Id
                );
                testTasks.add(t);
            }
    
            insert testTasks;
    
            Test.startTest();
            // Execute the batch
            RI_TaskCSRtoAMBatch batchInstance = new RI_TaskCSRtoAMBatch();
            Database.executeBatch(batchInstance);
            Test.stopTest();
    
            // Verify that the tasks were updated correctly
            List<Task> updatedTasks = [SELECT Id, OwnerId FROM Task WHERE Id IN :testTasks];
            System.assertEquals(accountManager.Id, updatedTasks[0].OwnerId, 'The owner of task must be account manager.');

    
        }
    }
}