@isTest
private class RI_TaskComplianceAuditBatch_TEST {

    @isTest
    static void testRITaskComplianceAuditBatch() {
        
        User adminUser = RI_TestUtility.createAdminUser();
        
        System.runAs(adminUser){
             // Create test data - Queue and Users
            User currentTestUser = [Select id
                                    from User
                                    where id = :UserInfo.getUserId()];
            Id profileId = [SELECT Id
                            FROM Profile
                            WHERE Name = 'Standard Platform User'].Id;
            Group queueGroup = new Group(Name = 'Compliance Team', Type = 'Queue');
            insert queueGroup;
            User user1 = RI_TestUtility.createUser('User', 'A', profileId);
            user1.Id = null;
            insert user1;
            
            System.runAs(currentTestUser){
                QueuesObject testQueue = new QueueSObject(QueueID = queueGroup.id, SobjectType = 'Task');
                insert testQueue;
            }
            
            // Create test data
            Account personalAccount = RI_TestUtility.createAccount('Test');
            insert personalAccount;
            
            Account commercialAccount = RI_TestUtility.createAccount('Test');
            commercialAccount.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Business_Account_Suspect_Prospect').getRecordTypeId();
            insert commercialAccount;
            
            VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(personalAccount.Id, null, false);
            policy1.VRNA__Policy_Type__c = 'Personal Auto';
            policy1.Id = null;
            policy1.OwnerId = user1.Id;
            insert policy1;
            
            VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(personalAccount.Id, null, false);
            policy2.VRNA__Policy_Type__c = 'Homeowners';
            policy2.Id = null;
            policy2.OwnerId = user1.Id;        
            insert policy2;
        
            
            VRNA__Policy__c policy3 = RI_TestUtility.createPolicy(personalAccount.Id, null, false);
            policy3.VRNA__Policy_Type__c = 'Flood';
            policy3.Id = null;
            policy3.OwnerId = user1.Id;
            insert policy3;

    		VRNA__Policy__c policy4 = RI_TestUtility.createPolicy(commercialAccount.Id, null, false);
            policy4.VRNA__Policy_Type__c = 'Business Automobile';
            policy4.Id = null;
            policy4.OwnerId = user1.Id;
            policy4.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName().get('Prospective_P_C').getRecordTypeId();
            insert policy4;
            
            VRNA__Policy__c policy5 = RI_TestUtility.createPolicy(commercialAccount.Id, null, false);
            policy5.VRNA__Policy_Type__c = 'Term Life';
            policy5.Id = null;
            policy5.OwnerId = user1.Id;
            policy5.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName().get('Prospective_P_C').getRecordTypeId();
            insert policy5;
            
            Task task1 = new Task();
            task1.WhatId = policy1.Id;
            task1.OwnerId = queueGroup.Id;
            insert task1;
            
            Task task2 = new Task();
            task2.WhatId = policy2.Id;
            task2.OwnerId = queueGroup.Id;
            insert task2;
            
            Task task3 = new Task();
            task3.WhatId = policy3.Id;
            task3.OwnerId = queueGroup.Id;
            insert task3;
            
            Task task4 = new Task();
            task4.WhatId = policy4.Id;
            task4.OwnerId = queueGroup.Id;
            insert task4;
            
            Task task5 = new Task();
            task5.WhatId = policy5.Id;
            task5.OwnerId = queueGroup.Id;
            insert task5;
    
            // Start the batch
            Test.startTest();
            RI_TaskComplianceAuditBatch batch = new RI_TaskComplianceAuditBatch();
            Database.executeBatch(batch);
            Test.stopTest();
    
            // Verify the results
            task1 = [Select RecordTypeId from Task where id = :task1.Id];
            task2 = [Select RecordTypeId from Task where id = :task2.Id];
            task3 = [Select RecordTypeId from Task where id = :task3.Id];
            task4 = [Select RecordTypeId from Task where id = :task4.Id];
            task5 = [Select RecordTypeId from Task where id = :task5.Id];
            
            System.assertEquals(Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('Compliance_Audit_Personal_Auto').getRecordTypeId(), task1.RecordTypeId);
            System.assertEquals(Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('Compliance_Audit_Personal_Homeowners').getRecordTypeId(), task2.RecordTypeId);
            System.assertEquals(null, task3.RecordTypeId);
            System.assertEquals(Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('Compliance_Audit_Trucking').getRecordTypeId(), task4.RecordTypeId);
            System.assertEquals(Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('Compliance_Audit_Commercial').getRecordTypeId(), task5.RecordTypeId);

        }
    }
}