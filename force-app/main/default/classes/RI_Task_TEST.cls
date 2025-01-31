/**
 * @description       : Test class for RI_Task
 * @author            : Suman M
 * @group             : 
 * @last modified on  : 12-12-2024
**/
@isTest
private class RI_Task_TEST{
  public static final Id IN_PERSON_MEETING = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('In_Person_Meeting').getRecordTypeId();
  public static final Id TASK_AUDIT_REQUEST = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
			.get('Audit_Request_Task')
			.getRecordTypeId();
  @IsTest
  static void testAfterInsert(){
    Partner__c partner = new Partner__c(Name = 'Test Partner');
    insert partner;

    Task task = new Task(Subject = 'In-Person Meeting', WhatId = partner.Id, Visit_Meeting_Date__c = Date.today(), Status = 'Completed', Outcome__c = 'Good', RecordTypeId = IN_PERSON_MEETING);

    Test.startTest();
    // Insert the Task
    insert task;
    Test.stopTest();

    Partner__c updatedPartner = [SELECT Last_Visited_Date__c, Last_Visit_Outcome__c
                             FROM Partner__c
                             WHERE Id = :partner.Id];
    // Verifying that the Partner's LastVisitedDate and LastVisitOutcome are updated
    System.assertEquals(Date.today(), updatedPartner.Last_Visited_Date__c, 'Task date Date should be equal to Partners Last_Visited_Date__c on Partner');
    System.assertEquals('Good', updatedPartner.Last_Visit_Outcome__c, 'Partner Last_Visit_Outcome__c should be same as the Outcome of the inserted task');
  }

  @IsTest
  static void testAfterUpdate(){
    Partner__c partner = new Partner__c(Name = 'Test Partner');
    insert partner;

    Task task = new Task(Subject = 'In-Person Meeting', WhatId = partner.Id, Visit_Meeting_Date__c = Date.today(), Status = 'Completed', Outcome__c = 'Negative', RecordTypeId = IN_PERSON_MEETING);
    insert task;

    task = [SELECT Id, Visit_Meeting_Date__c, Outcome__c
        FROM Task
        WHERE Id = :task.Id];
    task.Visit_Meeting_Date__c = Date.today().addDays(-2);
    task.Outcome__c = 'Good';

    Test.startTest();
    update task;
    Test.stopTest();

    Partner__c updatedPartner = [SELECT Last_Visited_Date__c, Last_Visit_Outcome__c
                             FROM Partner__c
                             WHERE Id = :partner.Id];
    System.assertEquals(task.Visit_Meeting_Date__c, updatedPartner.Last_Visited_Date__c, 'Task Visit_Meeting_Date__c does not match Partners Last_Visited_Date__c after task update');
    System.assertEquals(task.Outcome__c, updatedPartner.Last_Visit_Outcome__c, 'Task Outcome__c does not match Last_Visit_Outcome__c after task update');
  }

    @isTest
    static void test16HrSLA1CalculationForBeforeWorkHour() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Cross-sell',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 7, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 10, 1, 17, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to 2nd working day');
    }

    @isTest
    static void test16HrSLA1CalculationForDuringWorkHour() {
        // Given: A task scheduled during a working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Cross-sell',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 11, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 10, 2, 11, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to 2nd working day');
    }

    @isTest
    static void test16HrSLA1CalculationForBeforeWeekend() {
        // Given: A task scheduled during a working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Cross-sell',
            CreatedDate = DateTime.newInstance(2024, 9, 27, 11, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 10, 1, 11, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to 2nd working day');
    }

    @isTest
    static void test16HrSLA1CalculationForDuringWeekend() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Cross-sell',
            CreatedDate = DateTime.newInstance(2024, 9, 28, 11, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 10, 1, 11, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to 2nd working day');
    }

    @isTest
    static void test16HrSLA1CalculationForAfterWorkHour() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Cross-sell',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 18, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 10, 2, 17, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to 2nd working day');
    }

    @isTest
    static void test8HrSLA1CalculationForBeforeWorkHour() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Claim',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 7, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 9, 30, 17, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to next working day');
    }

    @isTest
    static void test8HrSLA1CalculationForDuringWorkHour() {
        // Given: A task scheduled during a working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Claim',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 13, 45, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 10, 1, 13, 45, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to next working day');
    }

    @isTest
    static void test8HrSLA1CalculationForAfterWorkHour() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Claim',
            CreatedDate = DateTime.newInstance(2024, 9, 27, 18, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 9, 30, 17, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to next working day');
    }

    @isTest
    static void test8HrSLA1CalculationForSaturday() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Claim',
            CreatedDate = DateTime.newInstance(2024, 9, 28, 18, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 9, 30, 17, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to next working day');
    }

    @isTest
    static void test2HrSLA1CalculationForBeforeWorkHour() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Change Request',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 7, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 9, 30, 11, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to 2hrs from start day');
    }

    @isTest
    static void test2HrSLA1CalculationDuringWorkHour() {
        // Given: A task scheduled during a working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Change Request',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 11, 30, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 9, 30, 13, 30, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to 2hrs from creation time');
    }

    @isTest
    static void test2HrSLA1CalculationForAfterWorkHour() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Change Request',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 18, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 10, 1, 11, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to 2hrs from start of next day');
    }

    @isTest
    static void test2HrSLA1CalculationForSunday() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Change Request',
            CreatedDate = DateTime.newInstance(2024, 9, 29, 7, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 9, 30, 11, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to 2hrs from start of next working day');
    }


    @isTest
    static void test5PMSLA1CalculationBeforeThreePM() {
        // Given: A task scheduled during a working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Billing',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 14, 0, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 9, 30, 17, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to 5pm of the same day');
    }

    @isTest
    static void test5PMSLA1CalculationAfterThreePM() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Billing',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 16, 20, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is retrieved and the SLA_1__c is calculated
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to 2nd working day's end
        DateTime expectedEndTime = DateTime.newInstance(2024, 10, 1, 17, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not set to 5pm of the next day');
    }

    @isTest
    static void testTaskWithoutSLA() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = '',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 16, 20, 0) // 6 PM on a working day
        );
        insert task;
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c null
        System.assertEquals(
          null, 
          retrievedTask.SLA_1__c,
          'SLA is not not null');
    }

    @isTest
    static void testTaskUpdateWithoutSLA() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Billing',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 16, 20, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is updated
        task.Type = 'Quote – New Coverage';
        update task;
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];
        
        // Then: The SLA_1__c null
        System.assertEquals(
          null, 
          retrievedTask.SLA_1__c,
          'SLA is not null');
    }

    @isTest
    static void testTaskTypeUpdate() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Billing',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 16, 20, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is updated to a new type and retrieved
        task.Type = 'Cross-Sell';
        update task;
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to new Type's SLA
        DateTime expectedEndTime = DateTime.newInstance(2024, 10, 2, 16, 20, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not updated as per the new Task Type');
    }

    @isTest
    static void testTaskUpdateWithoutTypeChange() {
        // Given: A task scheduled during a non-working hour
        Task task = new Task(
            Subject = 'Test Task',
            Type = 'Billing',
            CreatedDate = DateTime.newInstance(2024, 9, 30, 16, 20, 0) // 6 PM on a working day
        );
        insert task;

        // When: The task is updated to a new type and retrieved
        task.Priority = 'High';
        update task;
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

        // Then: The SLA_1__c is set to new Type's SLA
        DateTime expectedEndTime = DateTime.newInstance(2024, 10, 1, 17, 0, 0); 
        System.assertEquals(
          expectedEndTime, 
          retrievedTask.SLA_1__c,
          'SLA is not updated as per the new Task Type');
    }

    @isTest
    static void testTaskWithUserInPstTz() {
        Profile p = [SELECT Id FROM Profile WHERE Name='RNG Producer'];
        User u = new User(
            Alias = 'standt',
            Email = 'standarduser@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',  // This sets the timezone to PST
            UserName = 'standarduser' + DateTime.now().getTime() + '@testorg.com'
        );
        insert u;

        System.runAs(u) {
            // Given: A task scheduled during a non-working hour
            Task task = new Task(
                Subject = 'Test Task',
                Type = 'Billing',
                CreatedDate = DateTime.newInstance(2024, 9, 30, 16, 20, 0) // 6 PM on a working day
            );
            insert task;

            // When: The task is updated to a new type and retrieved
            task.Priority = 'High';
            update task;
            Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :task.Id];

            // Then: The SLA_1__c is set to new Type's SLA
            DateTime expectedEndTime = DateTime.newInstance(2024, 10, 1, 17, 0, 0); 
            System.assertEquals(
            expectedEndTime, 
            retrievedTask.SLA_1__c,
            'SLA is not updated as per the new Task Type');
        }
    }

    @isTest
    static void testValidateComplianceActionItemsWithOverlap() {
        // Create a Task with overlapping items in Applicable and Inapplicable lists
        Task task = new Task(
            Applicable_Items_List__c = 'Item1;Item2;Item3',
            Inapplicable_Items_List__c = 'Item3;Item4;Item5'
        );

        List<Task> tasks = new List<Task>{ task };

        Test.startTest();
        RI_Task taskHandler = new RI_Task(tasks, null);
        taskHandler.validateComplianceActionItems(tasks);
        Test.stopTest();

        // Assert that an error is added due to overlapping items
        System.assertEquals(1, task.getErrors().size(), 'Task should have one error');
        System.assert(task.getErrors()[0].getMessage().contains('The same compliance action item cannot be selected as both applicable and inapplicable. Overlap: Item3'), 'Task error message should indicate overlap for Item3');
    }

    @isTest
    static void testValidateComplianceActionItemsEmptyLists() {
        // Create a task with empty Applicable_Items_List__c and Inapplicable_Items_List__c
        Task task = new Task(
            Applicable_Items_List__c = '',
            Inapplicable_Items_List__c = ''
        );

        List<Task> tasks = new List<Task>{ task };

        Test.startTest();
        RI_Task riTask = new RI_Task(tasks, null);
        riTask.validateComplianceActionItems(tasks);
        Test.stopTest();

        // Assert that no error is added to the task
        System.assertEquals(0, task.getErrors().size(), 'No error should be added when both lists are empty');
    }

    @isTest
    static void testValidateComplianceActionItemsNoOverlapMultipleItems() {
        // Create a task with multiple items in Applicable_Items_List__c and no overlap with Inapplicable_Items_List__c
        Task task = new Task(
            Applicable_Items_List__c = 'Item1;Item2;Item3',
            Inapplicable_Items_List__c = 'Item4;Item5'
        );

        List<Task> tasks = new List<Task>{ task };

        Test.startTest();
        RI_Task riTask = new RI_Task(tasks, null);
        riTask.validateComplianceActionItems(tasks);
        Test.stopTest();

        // Assert that no error is added to the task
        System.assertEquals(0, task.getErrors().size(), 'No error should be added when there is no overlap between the lists');
    }
 
    @testSetup
    private static void setupTestData(){
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }       
        // Create users
        User producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'producerUser@renegadeinsurance.com';
        producerUser.Email = 'producerUser@renegadeinsurance.com';
        producerUser.Id = null;

        User accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
        accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Id = null;
        accountManagerUser.VRNA__Account_Manager__c = true;

        insert new List<User>{producerUser, accountManagerUser};
        
        // Create Account
        Account testAccount = RI_TestUtility.createAccount('testAccount');
        testAccount.RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
        testAccount.VRNA__First_Name__c = 'TestAccount';
        testAccount.VRNA__Last_Name__c = 'One';
        testAccount.VRNA__Email__c = 'testaccount.one@renegadeinsurance.com';
        testAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        testAccount.VRNA__Primary_Producer__c = producerUser.Id;
        insert testAccount;
        
        // Create Policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        testPolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
        testPolicy.VRNA__Primary_Producer__c = producerUser.Id;
        testPolicy.VRNA__Expiration_Date__c = System.today().addDays(15);
        insert testPolicy;
        
        // Create Task and set the output parameter
        Task testTask = RI_TestUtility.createTask(testPolicy.Id);
        testTask.Assignee_Change_Date__c = DateTime.now();
        testTask.OwnerId = producerUser.Id;
        testTask.RecordTypeId = TASK_AUDIT_REQUEST;
        insert testTask;
	}
	@isTest
	static void testAssigneeChangeDateOnInsert(){
        Task testTask = [SELECT Id, Assignee_Change_Date__c FROM Task LIMIT 1];
        Task newInsertedTask = [SELECT Id, Assignee_Change_Date__c FROM Task WHERE Id = :testTask.Id];
        String assigneeChangeDateString = newInsertedTask.Assignee_Change_Date__c.format('yyyy-MM-dd HH:mm');
        System.assertEquals(DateTime.now().format('yyyy-MM-dd HH:mm'), assigneeChangeDateString, 'Assignee date is equal to createdDate of task');
        System.assertNotEquals(assigneeChangeDateString, DateTime.now().addMinutes(1).format('yyyy-MM-dd HH:mm'), 'Assignee date is changed');
	}
	@isTest
	static void testAssigneeChangeDateOnUpdate(){
        Task testTask = [SELECT Id, Assignee_Change_Date__c, OwnerId FROM Task LIMIT 1];  
        User accountManagerUser = [SELECT Id FROM User WHERE Username = 'accountManagerUser@renegadeinsurance.com' LIMIT 1];
        testTask.OwnerId = accountManagerUser.Id;
    
        Test.startTest();
        update testTask;
        Test.stopTest();

        Task updatedTask = [SELECT Id, Assignee_Change_Date__c FROM Task WHERE Id = :testTask.Id];
        String updatedChangeDateString = updatedTask.Assignee_Change_Date__c.format('yyyy-MM-dd HH:mm');
        System.assertEquals(DateTime.now().format('yyyy-MM-dd HH:mm'), updatedChangeDateString, 'Assignee date should be updated to current time after update');
        System.assertNotEquals(updatedChangeDateString, DateTime.now().addMinutes(1).format('yyyy-MM-dd HH:mm'), 'Assignee date should not match future time');
}


  // TODO: Veruna not allowing Task Delete so commenting this out
  // static testMethod void testAfterDelete() {
  //   List<Task> tasksToInsert = new List<Task>();
  //   Partner__c partner = new Partner__c(Name = 'Test Partner');
  //   insert partner;
  //   Task task1 = new Task(
  //     Subject = 'In-Person Meeting',
  //     WhatId = partner.Id,
  //     Visit_Meeting_Date__c = Date.today().addDays(-2),
  //     Status = 'Completed',
  //     Outcome__c = 'Negative',
  //     RecordTypeId = IN_PERSON_MEETING
  //   );
  //   Task task2 = new Task(
  //     Subject = 'In-Person Meeting',
  //     WhatId = partner.Id,
  //     Visit_Meeting_Date__c = Date.today(),
  //     Status = 'Completed',
  //     Outcome__c = 'Good',
  //     RecordTypeId = IN_PERSON_MEETING
  //   );
  //   tasksToInsert.add(task1);
  //   tasksToInsert.add(task2);
  //   Test.startTest();
  //   insert tasksToInsert;
  // delete task2;
  // Test.stopTest();
  // Partner__c updatedPartner = [
  //   SELECT Last_Visited_Date__c, Last_Visit_Outcome__c
  //   FROM Partner__c
  //   WHERE Id = :partner.Id
  // ];
  // System.assertEquals(
  //   task1.Visit_Meeting_Date__c,
  //   updatedPartner.Last_Visited_Date__c,
  //   'Last_Visited_Date__c should be udpated to the other available related Task Visit date when the task with latest date is deleted'
  // );
  // System.assertEquals(
  //   task1.Outcome__c,
  //   updatedPartner.Last_Visit_Outcome__c,
  //   'Task Outcome__c should be updated to the other available related Task Outcome when the task with latest date is deleted'
  // );
  // }
}