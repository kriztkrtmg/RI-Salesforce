@isTest
public class RI_TaskSaveCancellation_Test {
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
        
        // Create Task and set the output parameter
        testTask = RI_TestUtility.createTask(testPolicy.Id);
        testTask.Assignee_Change_Date__c = Date.Today().addDays(-5);
        testTask.OwnerId = producerUser.Id;
        testTask.RecordTypeId = TASK_SAVE_CANCELLATION;
        testTask.WhatId = testPolicy.Id;
        insert testTask;
	}
	@isTest
    static void testExecuteMethod() {
    	List<Task> tasks = [SELECT Id, OwnerId, WhatId FROM Task LIMIT 1];
    	System.assertNotEquals(0, tasks.size(), 'There should be at least one Task record inserted during setup.');
    	Task testTask = tasks[0];
        
    	Test.startTest();
   	 	String jobId = System.schedule('RI_TaskSaveCancellation_Job', '0 50 8 * * ?', new RI_TaskSaveCancellation());
    	Test.stopTest();
    }
    @isTest
	static void testNoTasksToProcess() {
    	Task testTask = [SELECT Id FROM Task LIMIT 1];
    	delete testTask;
    	Test.startTest();
    	RI_TaskSaveCancellation.processTasksWithPolicyDetails();
    	Test.stopTest();
    	List<Task> tasksAfterProcessing = [SELECT Id FROM Task];
    	System.assertEquals(0, tasksAfterProcessing.size(), 'No tasks should be processed.');
	}
 	@isTest
	static void testTasksNotReadyForReassignment() {
        Task testTask = [SELECT Id,OwnerId, Assignee_Change_Date__c FROM Task LIMIT 1];
    	testTask.Assignee_Change_Date__c = Date.today().addDays(1);
    	update testTask;

    	Test.startTest();
    	RI_TaskSaveCancellation.processTasksWithPolicyDetails();
    	Test.stopTest();
        
    	Task updatedTask = [SELECT OwnerId FROM Task LIMIT 1];
    	System.assertEquals(testTask.OwnerId, updatedTask.OwnerId, 'Task should not be reassigned as the reassignment date has not been reached.');
		}
    
    @isTest
    static void testExceptionHandling() {
        Task testTask = [SELECT Id, OwnerId FROM Task LIMIT 1];
        testTask.OwnerId = '005000000000000AAA';  
        try {
            update testTask;
        } catch (DmlException e) {
            System.debug('DML Exception caught: ' + e.getMessage());
            
        }
        Test.startTest();
        RI_TaskSaveCancellation.processTasksWithPolicyDetails();
        Test.stopTest();
        System.debug('Exception should be caught and logged.');
    }
    @isTest
	static void testGetNextWorkingDate() {
    	Date startDate = Date.newInstance(2023, 10, 6); // Friday
    	Integer daysToAdd = 3;

    	Test.startTest();
   	 	Date nextWorkingDate = RI_TaskSaveCancellation.getNextWorkingDate(startDate, daysToAdd);
    	Test.stopTest();

    	System.assertEquals(Date.newInstance(2023, 10, 11), nextWorkingDate, 'Next working date should skip weekends.');
}
	@isTest
	static void testExtractPolicyIds() {
    	List<Task> tasks = [SELECT Id, WhatId FROM Task];
    	Test.startTest();
    	Set<Id> policyIds = RI_TaskSaveCancellation.extractPolicyIds(tasks);
    	Test.stopTest();
    	System.assertEquals(1, policyIds.size(), 'Policy IDs should be correctly extracted from tasks.');
}
    @isTest
	static void testGetPolicyDetails() {
    	Set<Id> policyIds = new Set<Id>();
    	VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
    	policyIds.add(policy.Id);
    	Test.startTest();
    	Map<Id, VRNA__Policy__c> policyMap = RI_TaskSaveCancellation.getPolicyDetails(policyIds);
    	Test.stopTest();
    	System.assertEquals(1, policyMap.size(), 'Policy details should be correctly retrieved.');
}
    @isTest
	static void testGetTasksForReassignment() {
        Task testTask = [SELECT Id, WhatId, OwnerId, Status, Assignee_Change_Date__c 
                         FROM Task 
                         WHERE RecordTypeId = :TASK_SAVE_CANCELLATION 
                         LIMIT 1];
    
        VRNA__Policy__c testPolicy = [SELECT Id, VRNA__Primary_Producer__c, VRNA__Account_Manager__c 
                                       FROM VRNA__Policy__c 
                                       WHERE Id = :testTask.WhatId 
                                       LIMIT 1];
        Date assigneeChangeDate = System.today().addDays(-5); 
        testTask.Assignee_Change_Date__c = assigneeChangeDate;
        update testTask;
        Date expectedReassignmentDate = RI_TaskSaveCancellation.getNextWorkingDate(assigneeChangeDate, 3);
        System.assert(System.today() >= expectedReassignmentDate, 'Today should be after reassignment date.');
    
        List<Task> tasks = [SELECT Id, WhatId, OwnerId, Status, Assignee_Change_Date__c 
                            FROM Task WHERE Id = :testTask.Id];
    
        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ testPolicy.Id => testPolicy };
    
        Test.startTest();
        List<Task> tasksToUpdate = RI_TaskSaveCancellation.getTasksForReassignment(tasks, policyMap);
        Test.stopTest();
        System.assertEquals(1, tasksToUpdate.size(), 'One task should be eligible for reassignment.');
        System.assertEquals(testPolicy.VRNA__Account_Manager__c, tasksToUpdate[0].OwnerId, 'Task owner should be reassigned to Account Manager.');
}
	@isTest
	static void testUpdateReassignedTasks() {
    	Task testTask = [SELECT Id, WhatId, OwnerId, Status, Assignee_Change_Date__c 
                     FROM Task 
                     WHERE RecordTypeId = :TASK_SAVE_CANCELLATION 
                     LIMIT 1];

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
    
        List<Task> tasks = [SELECT Id, WhatId, OwnerId, Status, Assignee_Change_Date__c 
                            FROM Task WHERE Id = :testTask.Id];
    
        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>{ testPolicy.Id => testPolicy };
    
        List<Task> tasksToUpdate;
        Test.startTest();
        tasksToUpdate = RI_TaskSaveCancellation.getTasksForReassignment(tasks, policyMap);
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
        System.debug('Validated: No tasks required reassignment.');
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