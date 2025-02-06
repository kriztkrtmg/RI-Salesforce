@isTest
public class RI_TaskSaveCancellation_TEST {
    public static final Id TASK_SAVE_CANCELLATION = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('Save_Cancellation')
        .getRecordTypeId();
    
    static Task testTask;
    static VRNA__Policy__c testPolicy;
    static Account testAccount;
    static User producerUser;
    static User accountManagerUser;
    
    @testSetup
    private static void setupTestData(){
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }       
        // Create users
        producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'producerUser@renegadeinsurance.com';
        producerUser.Email = 'producerUser@renegadeinsurance.com';
        producerUser.Id = null;
        
        accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
        accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Id = null;
        accountManagerUser.VRNA__Account_Manager__c = true;
        
        insert new List<User>{producerUser, accountManagerUser};
            
            AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;
        
        AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
        insert bank;
        
        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
        ledger.Name = 'Renegade Insurance LLC';
        insert ledger;
        
        AcctSeed__Accounting_Variable__c accountingVariable = new AcctSeed__Accounting_Variable__c(
            Name = 'Platform - Renegade Insurance LLC',
            AcctSeed__Active__c = true,
            AcctSeed__Type__c = 'GL Account Variable 1');
        insert accountingVariable;
        
        Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
        insert billingCompany;
        
        testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.Agency__c = 'Renegade Insurance LLC';
        testAccount.Branch__c = 'Platform';
        testAccount.RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
        testAccount.VRNA__First_Name__c = 'TestAccount';
        testAccount.VRNA__Last_Name__c = 'One';
        testAccount.VRNA__Email__c = 'testaccount.one@renegadeinsurance.com';
        testAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        testAccount.VRNA__Primary_Producer__c = producerUser.Id;
        insert testAccount;
        
        // Create Policy
        testPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
        testPolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
        testPolicy.VRNA__Primary_Producer__c = producerUser.Id;
        testPolicy.VRNA__Expiration_Date__c = System.today().addDays(15);
        testPolicy.VRNA__Initial_Premium_Amount__c = 5200;
        testPolicy.VRNA__Department__c = 'Personal';
        testPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        testPolicy.VRNA__Branch__c = 'Platform';
        testPolicy.VRNA__House__c = false;
        insert testPolicy;
    }
    
    @isTest
    static void testNoTasksToProcess() {
        Test.startTest();
        RI_TaskSaveCancellation.processTasksWithPolicyDetails();
        Test.stopTest();
        Id policyId = [SELECT Id from VRNA__Policy__c WHERE VRNA__Branch__c='Platform' LIMIT 1].Id;
        
        List<Task> tasksAfterProcessing = [SELECT Id FROM Task WHERE WhatId=:policyId AND RecordType.DeveloperName=:TASK_SAVE_CANCELLATION];
        System.assertEquals(0, tasksAfterProcessing.size(), 'No tasks should be processed.');
    }
    
    @IsTest
    private static Task createTask() {
        Id policyId = [SELECT Id from VRNA__Policy__c WHERE VRNA__Branch__c='Platform' LIMIT 1].Id;
        Id producerUserId = [SELECT Id FROM User WHERE Email='producerUser@renegadeinsurance.com' LIMIT 1].Id;
        
        testTask = RI_TestUtility.createTask(policyId);
        testTask.Assignee_Change_Date__c = Date.Today().addDays(-5);
        testTask.OwnerId = producerUserId;
        testTask.RecordTypeId = TASK_SAVE_CANCELLATION;
        testTask.WhatId = policyId;
        insert testTask;
        Task insertedTask = [SELECT Id, OwnerId, RecordTypeId FROM Task WHERE Id = :testTask.Id];
        System.assertEquals(insertedTask.RecordTypeId, TASK_SAVE_CANCELLATION, 'RecordTypeId should match expected value');
        return testTask;
    }
    
    @isTest
    static void testTasksNotReadyForReassignment() {
        Task testTask = createTask();
        testTask.Assignee_Change_Date__c = Date.today().addDays(1);
        update testTask;
        
        Test.startTest();
        RI_TaskSaveCancellation.processTasksWithPolicyDetails();
        Test.stopTest();
        
        Task updatedTask = [SELECT OwnerId FROM Task LIMIT 1];
        System.assertEquals(testTask.OwnerId, updatedTask.OwnerId, 'Task should not be reassigned as the reassignment date has not been reached.');
    }
    @isTest
    static void testGetNextWorkingDate() {
        Date startDate = Date.newInstance(2023, 10, 8); // Sunday
        Integer daysToAdd = 3;
        Integer negativeDaysToAdd = -2;
        
        Test.startTest();
        Date nextWorkingDate = RI_TaskSaveCancellation.getNextWorkingDate(startDate, daysToAdd);
        Date unchangedDate = RI_TaskSaveCancellation.getNextWorkingDate(startDate, negativeDaysToAdd);
        Test.stopTest();
        System.assertEquals(Date.newInstance(2023, 10, 12), nextWorkingDate, 'Next working date should skip weekends.');
        System.assertEquals(startDate, unchangedDate, 'If daysToAdd is negative, the start date should be returned unchanged.');
    }
    @isTest
    static void testExtractPolicyIds() {
        Task createdTask = createTask();
        Test.startTest();
        Set<Id> policyIds = RI_TaskSaveCancellation.extractPolicyIds(new List<Task>{createdTask});
        Test.stopTest();
        System.assert(policyIds.contains(createdTask.WhatId), 'Policy IDs should be correctly extracted from tasks.');
    }
    @isTest
    static void testGetPolicyDetails() {
        Id policyId = [SELECT Id from VRNA__Policy__c WHERE VRNA__Branch__c='Platform' LIMIT 1].Id;
        
        Test.startTest();
        Map<Id, VRNA__Policy__c> policyMap = RI_TaskSaveCancellation.getPolicyDetails(new Set<Id>{policyId});
        Test.stopTest();
        System.assertEquals(1, policyMap.size(), 'Policy details should be correctly retrieved.');
    }
    
    @isTest
    static void testGetTasksForReassignment() {
        Task createdTask = createTask();
        
        VRNA__Policy__c testPolicy = [SELECT Id, VRNA__Primary_Producer__c, VRNA__Account_Manager__c 
                                      FROM VRNA__Policy__c 
                                      WHERE Id = :createdTask.WhatId 
                                      LIMIT 1];
        Date assigneeChangeDate = System.today().addDays(-5); 
        createdTask.Assignee_Change_Date__c = assigneeChangeDate;
        update createdTask;
        Date expectedReassignmentDate = RI_TaskSaveCancellation.getNextWorkingDate(assigneeChangeDate, 3);
        System.assert(System.today() >= expectedReassignmentDate, 'Reassignment date should be a today or past date.');
        
        Task updatedTask = [SELECT Id, WhatId, OwnerId, Status, Assignee_Change_Date__c 
                            FROM Task WHERE Id = :createdTask.Id LIMIT 1];
        
        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ testPolicy.Id => testPolicy };
            
            Test.startTest();
        List<Task> tasksToUpdate = RI_TaskSaveCancellation.getTasksForReassignment(new List<Task>{updatedTask}, policyMap);
        Test.stopTest();
        System.assertEquals(1, tasksToUpdate.size(), 'Task should be eligible for reassignment.');
        System.assertEquals(testPolicy.VRNA__Account_Manager__c, tasksToUpdate[0].OwnerId, 'Task owner should be reassigned to Account Manager.');
    }
    @isTest
    static void testUpdateReassignedTasks() {
        Task testTask = createTask();
        VRNA__Policy__c testPolicy = [SELECT Id, VRNA__Primary_Producer__c, VRNA__Account_Manager__c 
                                      FROM VRNA__Policy__c 
                                      WHERE Id = :testTask.WhatId 
                                      LIMIT 1];
        
        Date assigneeChangeDate = System.today().addDays(-5); 
        testTask.Assignee_Change_Date__c = assigneeChangeDate;
        testTask.Status = 'In Progress'; 
        update testTask;
        
        Date expectedReassignmentDate = RI_TaskSaveCancellation.getNextWorkingDate(assigneeChangeDate, 3);
        System.assert(System.today() >= expectedReassignmentDate, 'Today should be after reassignment date.');
        
        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ testPolicy.Id => testPolicy };
            
            List<Task> tasksToUpdate;
        Test.startTest();
        tasksToUpdate = RI_TaskSaveCancellation.getTasksForReassignment(new List<Task>{testTask}, policyMap);
        System.assertEquals(1, tasksToUpdate.size(), 'At least one task should be eligible for reassignment.');
        RI_TaskSaveCancellation.updateReassignedTasks(tasksToUpdate);
        Test.stopTest();
        
        Task updatedTask = [SELECT Id, OwnerId FROM Task WHERE Id = :testTask.Id];
        System.assertEquals(testPolicy.VRNA__Account_Manager__c, updatedTask.OwnerId, 'Task should be reassigned to Account Manager.');
    }
    @isTest
    static void testUpdateReassignedTasksWithNoTasks() {
        List<Task> emptyTaskList = new List<Task>();
        Test.startTest();
        RI_TaskSaveCancellation.updateReassignedTasks(emptyTaskList);
        Test.stopTest();
        System.assertEquals(0, emptyTaskList.size(), 'No tasks should be reassigned.');
    }
    @isTest
    static void testGetPolicyDetailsWithEmptyPolicyIds() {
        Task testTask = new Task(
            Subject = 'Test Task',
            Status = 'In Progress',
            RecordTypeId = TASK_SAVE_CANCELLATION
        );
        insert testTask;
        
        List<Task> tasks = [SELECT Id, WhatId FROM Task WHERE Id = :testTask.Id];
        Set<Id> policyIds = RI_TaskSaveCancellation.extractPolicyIds(tasks);
        
        Test.startTest();
        Map<Id, VRNA__Policy__c> policyMap = RI_TaskSaveCancellation.getPolicyDetails(policyIds);
        Test.stopTest();
        System.assertEquals(0, policyMap.size(), 'Policy map should be empty when policyIds is empty.');
    }
}