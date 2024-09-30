/**
 * @description       : Test class for RI_Task
 * @author            : Suman M
 * @group             : 
 * @last modified on  : 10-01-2024
**/
@isTest
private class RI_Task_TEST{
  public static final Id IN_PERSON_MEETING = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('In_Person_Meeting').getRecordTypeId();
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

    // @isTest
    // static void testSLA1CalculationBeforeWorkingHours() {
    //     // Given
    //     DateTime taskCreatedDateTime = DateTime.newInstance(2024, 9, 29, 7, 30, 0); // 7:30 AM
    //     Decimal slaHours = 8;
    //     Boolean isFivePMTask = false;

    //     // When
    //     DateTime slaDueDate = RI_Task.calculateTaskSL1(taskCreatedDateTime, slaHours, isFivePMTask);

    //     // Then
    //     DateTime expectedSLADueDate = DateTime.newInstance(2024, 9, 29, 17, 0, 0); // 5:00 PM
    //     System.assertEquals(expectedSLADueDate, slaDueDate);
    // }

    // @isTest
    // static void testSLA1CalculationForTaskScheduledAfter3PM() {
    //     // Given
    //     DateTime taskCreatedDateTime = DateTime.newInstance(2024, 9, 30, 16, 0, 0); // 5 PM on a working day
    //     Decimal slaHours = 8;
    //     Boolean isFivePMTask = true;

    //     // When
    //     DateTime slaDueDate = RI_Task.calculateTaskSL1(taskCreatedDateTime, slaHours, isFivePMTask);
       
    //     // Then        
    //     DateTime expectedSLADueDateTime = DateTime.newInstance(2024, 10, 1, 17, 0, 0); // 5 PM on a working day
    //     System.assertEquals(
    //       expectedSLADueDateTime, 
    //       slaDueDate, 
    //       'SLA 1 due date should be set to the next working day at 5 PM');
    // }

    // @isTest
    // static void testSLA1CalculationForFivePMTaskBefore3PM() {
    //     // Given
    //     DateTime taskCreatedDateTime = DateTime.newInstance(2024, 9, 30, 14, 0, 0); // 2:00 PM
    //     Decimal slaHours = 0;
    //     Boolean isFivePMTask = true;

    //     // When
    //     DateTime expectedSLADueDate = DateTime.newInstance(2024, 9, 30, 17, 0, 0); // 5:00 PM
    //     DateTime calculatedSLADueDate = RI_Task.calculateTaskSL1(taskCreatedDateTime, slaHours, isFivePMTask);

    //     // Then
    //     System.assertEquals(
    //       expectedSLADueDate, 
    //       calculatedSLADueDate, 
    //       'SLA 1 calculation is incorrect for a 5 PM task scheduled before 3 PM');
    // }

    // @isTest
    // static void testSLA1CalculationForFivePMTaskAfterThreePM() {
    //     // Given
    //     DateTime taskCreatedDateTime = DateTime.newInstance(2024, 9, 30, 15, 31, 0); // 3:30 PM
    //     Decimal slaHours = 0;
    //     Boolean isFivePMTask = true;

    //     // When
    //     DateTime expectedSLADueDate = DateTime.newInstance(2024, 10, 1, 17, 0, 0); // Next Day 5:00 PM
    //     DateTime calculatedSLADueDate = RI_Task.calculateTaskSL1(taskCreatedDateTime, slaHours, isFivePMTask);

    //     // Then
    //     System.assertEquals(
    //       expectedSLADueDate, 
    //       calculatedSLADueDate, 
    //       'SLA 1 calculation is incorrect for a 5 PM task scheduled before 3 PM');
    // }

    // @isTest
    // static void testSLA1CalculationAcrossMultipleDays() {
    //     // Given
    //     TimeZone orgTz = UserInfo.getTimeZone();
    //     DateTime startDateTime = DateTime.newInstance(2024, 9, 30, 16, 0, 0);// 4 PM on a working day
    //     Decimal slaHours = 8; // 8 hours of SLA
    //     Boolean isFivePMTask = false;

    //     // When
    //     DateTime slaDueDate = RI_Task.calculateTaskSL1(startDateTime, slaHours, isFivePMTask);

    //     // Then
    //     DateTime expectedEndTime = DateTime.newInstance(2024, 10, 1, 16, 0, 0); // 4 PM on Next Day
    //     System.assertEquals(
    //       expectedEndTime, 
    //       slaDueDate, 
    //       'SLA due date calculation is incorrect');
    // }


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