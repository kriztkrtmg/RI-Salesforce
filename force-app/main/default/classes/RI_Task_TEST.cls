@isTest
private class RI_Task_TEST{
  public static final Id IN_PERSON_MEETING = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('In_Person_Meeting').getRecordTypeId();
  static testMethod void testAfterInsert(){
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

  static testMethod void testAfterUpdate(){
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