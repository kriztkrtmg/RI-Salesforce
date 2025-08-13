/**
 * @description       : Test class for RI_Task
 * @author            : Suman M
 * @group             :
 * @last modified on  : 05-28-2025
 **/
@isTest
private class RI_Task_TEST {
    public static final Id IN_PERSON_MEETING = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('In_Person_Meeting')
        .getRecordTypeId();

    @IsTest
    static void testAfterInsert() {
        Partner__c partner = new Partner__c(Name = 'Test Partner');
        insert partner;

        Task task = new Task(
            Subject = 'In-Person Meeting',
            WhatId = partner.Id,
            Visit_Meeting_Date__c = Date.today(),
            Status = 'Completed',
            Outcome__c = 'Good',
            RecordTypeId = IN_PERSON_MEETING
        );

        Test.startTest();
        // Insert the Task
        insert task;
        Test.stopTest();

        Partner__c updatedPartner = [
            SELECT Last_Visited_Date__c, Last_Visit_Outcome__c
            FROM Partner__c
            WHERE Id = :partner.Id
        ];
        // Verifying that the Partner's LastVisitedDate and LastVisitOutcome are updated
        System.assertEquals(
            Date.today(),
            updatedPartner.Last_Visited_Date__c,
            'Task date Date should be equal to Partners Last_Visited_Date__c on Partner'
        );
        System.assertEquals(
            'Good',
            updatedPartner.Last_Visit_Outcome__c,
            'Partner Last_Visit_Outcome__c should be same as the Outcome of the inserted task'
        );
    }

    @IsTest
    static void testAfterUpdate() {
        Partner__c partner = new Partner__c(Name = 'Test Partner');
        insert partner;

        Task task = new Task(
            Subject = 'In-Person Meeting',
            WhatId = partner.Id,
            Visit_Meeting_Date__c = Date.today(),
            Status = 'Completed',
            Outcome__c = 'Negative',
            RecordTypeId = IN_PERSON_MEETING
        );
        insert task;

        task = [
            SELECT Id, Visit_Meeting_Date__c, Outcome__c
            FROM Task
            WHERE Id = :task.Id
        ];
        task.Visit_Meeting_Date__c = Date.today().addDays(-2);
        task.Outcome__c = 'Good';

        Test.startTest();
        update task;
        Test.stopTest();

        Partner__c updatedPartner = [
            SELECT Last_Visited_Date__c, Last_Visit_Outcome__c
            FROM Partner__c
            WHERE Id = :partner.Id
        ];
        System.assertEquals(
            task.Visit_Meeting_Date__c,
            updatedPartner.Last_Visited_Date__c,
            'Task Visit_Meeting_Date__c does not match Partners Last_Visited_Date__c after task update'
        );
        System.assertEquals(
            task.Outcome__c,
            updatedPartner.Last_Visit_Outcome__c,
            'Task Outcome__c does not match Last_Visit_Outcome__c after task update'
        );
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to 2nd working day');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to 2nd working day');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to 2nd working day');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to 2nd working day');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to 2nd working day');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to next working day');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to next working day');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to next working day');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to next working day');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to 2hrs from start day');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to 2hrs from creation time');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to 2hrs from start of next day');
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
            'SLA is not set to 2hrs from start of next working day'
        );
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to 5pm of the same day');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not set to 5pm of the next day');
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
        System.assertEquals(null, retrievedTask.SLA_1__c, 'SLA is not not null');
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
        System.assertEquals(null, retrievedTask.SLA_1__c, 'SLA is not null');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not updated as per the new Task Type');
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
        System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not updated as per the new Task Type');
    }

    @isTest
    static void testTaskWithUserInPstTz() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'];
        User u = new User(
            Alias = 'standt',
            Email = 'standarduser@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles', // This sets the timezone to PST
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
            System.assertEquals(expectedEndTime, retrievedTask.SLA_1__c, 'SLA is not updated as per the new Task Type');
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
        // Test the validation service directly
        TFS_TaskValidationService.validateComplianceActionItems(tasks);
        Test.stopTest();

        // Assert that an error is added due to overlapping items
        System.assertEquals(1, task.getErrors().size(), 'Task should have one error');
        System.assert(
            task.getErrors()[0]
                .getMessage()
                .contains(
                    'The same compliance action item cannot be selected as both applicable and inapplicable. Overlap: Item3'
                ),
            'Task error message should indicate overlap for Item3'
        );
    }

    @isTest
    static void testValidateComplianceActionItemsEmptyLists() {
        // Create a task with empty Applicable_Items_List__c and Inapplicable_Items_List__c
        Task task = new Task(Applicable_Items_List__c = '', Inapplicable_Items_List__c = '');

        List<Task> tasks = new List<Task>{ task };

        Test.startTest();
        // Test the validation service directly
        TFS_TaskValidationService.validateComplianceActionItems(tasks);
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
        // Test the validation service directly
        TFS_TaskValidationService.validateComplianceActionItems(tasks);
        Test.stopTest();

        // Assert that no error is added to the task
        System.assertEquals(
            0,
            task.getErrors().size(),
            'No error should be added when there is no overlap between the lists'
        );
    }

    @testSetup
    private static void setupTestData() {
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }
        // Create users
        User producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'producerUser@renegadeinsurance.com';
        producerUser.Email = 'producerUser@renegadeinsurance.com';
        producerUser.Id = null;
        insert producerUser;

        User accountManagerUser = RI_TestUtility.createUser(
            'New',
            'AccountManager',
            profileMap.get('RNG Account Manager')
        );
        accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Id = null;
        accountManagerUser.VRNA__Account_Manager__c = true;
        insert accountManagerUser;

        // Create Account
        Account testAccount = RI_TestUtility.createAccount('testAccount');
        testAccount.RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
        testAccount.VRNA__First_Name__c = 'TestAccount';
        testAccount.VRNA__Last_Name__c = 'One';
        testAccount.VRNA__Email__c = 'testaccount.one@renegadeinsurance.com';
        testAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        testAccount.VRNA__Primary_Producer__c = producerUser.Id;
        insert testAccount;

        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC';
        insert ledger;

        AcctSeed__Accounting_Variable__c av1 = RI_TestUtility.createAccountingVariable(
            'Renegade Insurance LLC',
            'GL Account Variable 1'
        );
        AcctSeed__Accounting_Variable__c av2 = RI_TestUtility.createAccountingVariable(
            'Platform',
            'GL Account Variable 2'
        );
        List<AcctSeed__Accounting_Variable__c> accountingVariablesToInsert = new List<AcctSeed__Accounting_Variable__c>{
            av1,
            av2
        };
        insert accountingVariablesToInsert;

        // Create Policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        testPolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
        testPolicy.VRNA__Primary_Producer__c = producerUser.Id;
        testPolicy.VRNA__Expiration_Date__c = System.today().addDays(15);
        testPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        testPolicy.VRNA__Branch__c = 'Platform';
        insert testPolicy;

        // Create Task and set the output parameter
        Task testTask = RI_TestUtility.createTask(testPolicy.Id);
        testTask.Assignee_Change_Date__c = DateTime.now();
        testTask.OwnerId = producerUser.Id;
        testTask.RecordTypeId = IN_PERSON_MEETING;
        insert testTask;
    }
    @isTest
    static void testAssigneeChangeDateOnInsert() {
        Task testTask = [SELECT Id, Assignee_Change_Date__c FROM Task LIMIT 1];
        Task newInsertedTask = [SELECT Id, Assignee_Change_Date__c FROM Task WHERE Id = :testTask.Id];
        System.assertNotEquals(
            null,
            newInsertedTask.Assignee_Change_Date__c,
            'Assignee change date should not be empty'
        );
    }
    @isTest
    static void testAssigneeChangeDateOnUpdate() {
        Task testTask = [SELECT Id, Assignee_Change_Date__c, OwnerId FROM Task LIMIT 1];
        DateTime previousDate = testTask.Assignee_Change_Date__c;
        User accountManagerUser = [
            SELECT Id
            FROM User
            WHERE Username = 'accountManagerUser@renegadeinsurance.com'
            LIMIT 1
        ];
        testTask.OwnerId = accountManagerUser.Id;

        Test.startTest();
        update testTask;
        Test.stopTest();

        Task updatedTask = [SELECT Id, Assignee_Change_Date__c FROM Task WHERE Id = :testTask.Id];
        DateTime updatedChangeDateString = updatedTask.Assignee_Change_Date__c;
        System.assertNotEquals(
            previousDate,
            updatedChangeDateString,
            'Assignee date should be updated to current time after update'
        );
    }

    @isTest
    static void testCancellationTaskStatusOnUpdate() {
        Task taskToUpdate = [SELECT Id, WhatId, Status, Type FROM Task LIMIT 1];
        taskToUpdate.Type = 'Save Cancellation';
        taskToUpdate.Status = 'Not Started';
        update taskToUpdate;

        //change the status to simulate update from "Not Started"
        taskToUpdate.Status = 'In Progress';
        update taskToUpdate;

        //Assert that the related policy was updated
        VRNA__Policy__c relatedPolicy = [
            SELECT Id, Cancellation_Task_Status__c
            FROM VRNA__Policy__c
            WHERE Id = :taskToUpdate.WhatId
        ];

        System.assertEquals(
            'In Progress',
            relatedPolicy.Cancellation_Task_Status__c,
            'Cancellation_Task_Status__c should be updated to In Progress'
        );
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

    @isTest
    static void testUpdateFollowUpTaskDueDate() {
        // Get the 'Follow_Up' record type ID for Task
        String followUpTaskRecordTypeId = RI_Utils.getRecordTypeIdByDevName('Task', 'Follow_Up');

        // Get a policy from test setup
        VRNA__Policy__c testPolicy = [SELECT Id, Follow_Up_Task_Due_Date__c FROM VRNA__Policy__c LIMIT 1];
        System.assertEquals(
            null,
            testPolicy.Follow_Up_Task_Due_Date__c,
            'Policy should not have Follow_Up_Task_Due_Date__c set initially'
        );

        // Create a Follow_Up task related to the policy

        Task followUpTask = RI_TestUtility.createTask(testPolicy.Id);
        followUpTask.RecordTypeId = followUpTaskRecordTypeId;
        followUpTask.ActivityDate = Date.today().addDays(7);

        // Test insert scenario
        Test.startTest();
        insert followUpTask;

        // Verify that the policy was updated with the task's ActivityDate
        testPolicy = [SELECT Id, Follow_Up_Task_Due_Date__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];
        System.assertEquals(
            followUpTask.ActivityDate,
            testPolicy.Follow_Up_Task_Due_Date__c,
            'Policy Follow_Up_Task_Due_Date__c should be updated to match the task ActivityDate after insert'
        );

        // Test update scenario - modify the ActivityDate
        followUpTask.ActivityDate = Date.today().addDays(14);
        update followUpTask;

        // Verify that the policy was updated with the new ActivityDate
        testPolicy = [SELECT Id, Follow_Up_Task_Due_Date__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];
        System.assertEquals(
            followUpTask.ActivityDate,
            testPolicy.Follow_Up_Task_Due_Date__c,
            'Policy Follow_Up_Task_Due_Date__c should be updated to match the new task ActivityDate after update'
        );
        Test.stopTest();
    }
    @isTest
    static void testWorkingHoursUtilityCalculateFivePMSLA() {
        // Test before 3 PM (should return 5 PM same day)
        DateTime beforeThreePM = DateTime.newInstance(2024, 9, 30, 14, 0, 0);
        DateTime resultBefore = TFS_WorkingHoursUtility.calculateFivePMSLA(beforeThreePM);
        System.assertEquals(17, resultBefore.hour(), 'Before 3 PM should return 5 PM same day');
        System.assertEquals(2024, resultBefore.year(), 'Before 3 PM should return same year');
        System.assertEquals(9, resultBefore.month(), 'Before 3 PM should return same month');
        System.assertEquals(30, resultBefore.day(), 'Before 3 PM should return same day');
        
        // Test after 3 PM (should return 5 PM next working day)
        DateTime afterThreePM = DateTime.newInstance(2024, 9, 30, 16, 30, 0);
        DateTime resultAfter = TFS_WorkingHoursUtility.calculateFivePMSLA(afterThreePM);
        System.assertEquals(17, resultAfter.hour(), 'After 3 PM should return 5 PM next working day');
        System.assertEquals(2024, resultAfter.year(), 'After 3 PM should return next working day year');
        System.assertEquals(10, resultAfter.month(), 'After 3 PM should return next working day month');
        System.assertEquals(1, resultAfter.day(), 'After 3 PM should return next working day');
        
        // Test exactly at 3 PM (should return 5 PM same day)
        DateTime atThreePM = DateTime.newInstance(2024, 9, 30, 15, 0, 0);
        DateTime resultAtThree = TFS_WorkingHoursUtility.calculateFivePMSLA(atThreePM);
        System.assertEquals(17, resultAtThree.hour(), 'At 3 PM should return 5 PM same day');
        System.assertEquals(2024, resultAtThree.year(), 'At 3 PM should return same year');
    }

    @isTest
    static void testWorkingHoursUtilityCalculateActivityDate() {
        // Test before 3 PM (should return same date)
        DateTime beforeThreePM = DateTime.newInstance(2024, 9, 30, 14, 0, 0);
        Date resultBefore = TFS_WorkingHoursUtility.calculateActivityDate(beforeThreePM);
        System.assertEquals(2024, resultBefore.year(), 'Before 3 PM should return same year');
        System.assertEquals(9, resultBefore.month(), 'Before 3 PM should return same month');
        System.assertEquals(30, resultBefore.day(), 'Before 3 PM should return same day');
        
        // Test after 3 PM (should return next working day)
        DateTime afterThreePM = DateTime.newInstance(2024, 9, 30, 16, 30, 0);
        Date resultAfter = TFS_WorkingHoursUtility.calculateActivityDate(afterThreePM);
        System.assertEquals(2024, resultAfter.year(), 'After 3 PM should return next working day year');
        System.assertEquals(10, resultAfter.month(), 'After 3 PM should return next working day month');
        System.assertEquals(1, resultAfter.day(), 'After 3 PM should return next working day');
        
        // Test exactly at 3 PM (should return same date)
        DateTime atThreePM = DateTime.newInstance(2024, 9, 30, 15, 0, 0);
        Date resultAtThree = TFS_WorkingHoursUtility.calculateActivityDate(atThreePM);
        System.assertEquals(2024, resultAtThree.year(), 'At 3 PM should return same year');
        System.assertEquals(10, resultAtThree.month(), 'At 3 PM should return next working day month');
        System.assertEquals(1, resultAtThree.day(), 'At 3 PM should return next working day');
    }

    @isTest
    static void testSLACalculatorCalculateSLADate() {
        DateTime startTime = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        
        // Test manual task with hours (Cross-sell = 16 hours)
        DateTime expectedCrossSell = DateTime.newInstance(2024, 10, 2, 11, 0, 0);
        System.assertEquals(expectedCrossSell, TFS_SLACalculator.calculateSLADate('Cross-sell', null, startTime), 'Cross-sell should calculate 16-hour SLA');
        
        // Test manual 5PM task (Billing)
        DateTime expectedBilling = DateTime.newInstance(2024, 9, 30, 17, 0, 0);
        System.assertEquals(expectedBilling, TFS_SLACalculator.calculateSLADate('Billing', null, startTime), 'Billing should calculate 5PM SLA');
        
        // Test service task with hours (Carrier Underwriting Memos = 8 hours)
        DateTime expectedService = DateTime.newInstance(2024, 10, 1, 11, 0, 0);
        System.assertEquals(expectedService, TFS_SLACalculator.calculateSLADate(null, 'Carrier Underwriting Memos', startTime), 'Service task should calculate 8-hour SLA');
        
        // Test service 5PM task (Billing Inquiry)
        DateTime expectedService5PM = DateTime.newInstance(2024, 9, 30, 17, 0, 0);
        System.assertEquals(expectedService5PM, TFS_SLACalculator.calculateSLADate(null, 'Billing Inquiry', startTime), 'Service 5PM task should calculate 5PM SLA');
        
        // Test no SLA configuration
        System.assertEquals(null, TFS_SLACalculator.calculateSLADate('Invalid Type', 'Invalid Service', startTime), 'Invalid types should return null');
        System.assertEquals(null, TFS_SLACalculator.calculateSLADate(null, null, startTime), 'Null types should return null');
    }

    @isTest
    static void testSLACalculatorCalculateTaskSL1() {
        DateTime startTime = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        
        // Test standard SLA calculation (8 hours)
        DateTime expectedStandard = DateTime.newInstance(2024, 10, 1, 11, 0, 0);
        System.assertEquals(expectedStandard, TFS_SLACalculator.calculateTaskSL1(startTime, 8, false), 'Standard SLA should calculate hours');
        
        // Test 5PM SLA calculation
        DateTime expected5PM = DateTime.newInstance(2024, 9, 30, 17, 0, 0);
        System.assertEquals(expected5PM, TFS_SLACalculator.calculateTaskSL1(startTime, 0, true), '5PM SLA should calculate to 5PM');
        
        // Test zero hours standard SLA
        DateTime expectedZero = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        System.assertEquals(expectedZero, TFS_SLACalculator.calculateTaskSL1(startTime, 0, false), 'Zero hours should return start time');
        
        // Test before work hours adjustment
        DateTime beforeWorkHours = DateTime.newInstance(2024, 9, 30, 7, 0, 0);
        DateTime expectedBeforeWork = DateTime.newInstance(2024, 10, 1, 11, 0, 0);
        System.assertEquals(expectedBeforeWork, TFS_SLACalculator.calculateTaskSL1(beforeWorkHours, 8, false), 'Before work hours should adjust to 9 AM');
    }

    @isTest
    static void testSLACalculatorGetStartTime() {
        // Test with CreatedDate
        Task taskWithCreatedDate = RI_TestUtility.createTaskWithoutWhatId();
        taskWithCreatedDate.CreatedDate = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        System.assertEquals(taskWithCreatedDate.CreatedDate, TFS_SLACalculator.getStartTime(taskWithCreatedDate, null), 'Should return CreatedDate when available');
        
        // Test without CreatedDate but with old task
        Task taskWithoutCreatedDate = RI_TestUtility.createTaskWithoutWhatId();
        Task oldTask = RI_TestUtility.createTaskWithoutWhatId();
        oldTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 10, 0, 0);
        Map<Id, SObject> oldTasksMap = new Map<Id, SObject>{ taskWithoutCreatedDate.Id => oldTask };
        System.assertEquals(oldTask.CreatedDate, TFS_SLACalculator.getStartTime(taskWithoutCreatedDate, oldTasksMap), 'Should return old task CreatedDate');
        
        // Test without CreatedDate and old task
        Task taskNoDate = RI_TestUtility.createTaskWithoutWhatId();
        DateTime result = TFS_SLACalculator.getStartTime(taskNoDate, null);
        System.assertNotEquals(null, result, 'Should return System.now() when no dates available');
        
        // Test with null oldTasksMap
        result = TFS_SLACalculator.getStartTime(taskWithoutCreatedDate, null);
        System.assertNotEquals(null, result, 'Should return System.now() when oldTasksMap is null');
    }

    @isTest
    static void testSLACalculatorCalculateActivityDateForTask() {
        // Test service 5PM task
        Task service5PMTask = RI_TestUtility.createTaskWithoutWhatId();
        service5PMTask.Service_Request_Type__c = 'Billing Inquiry';
        service5PMTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 14, 0, 0);
        Date expectedActivityDate = Date.newInstance(2024, 9, 30);
        System.assertEquals(expectedActivityDate, TFS_SLACalculator.calculateActivityDateForTask(service5PMTask, null), 'Service 5PM task should calculate activity date');
        
        // Test non-service 5PM task
        Task nonService5PMTask = RI_TestUtility.createTaskWithoutWhatId();
        nonService5PMTask.Service_Request_Type__c = 'Carrier Underwriting Memos';
        nonService5PMTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 14, 0, 0);
        System.assertEquals(null, TFS_SLACalculator.calculateActivityDateForTask(nonService5PMTask, null), 'Non-service 5PM task should return null');
        
        // Test null service request type
        Task nullServiceTask = RI_TestUtility.createTaskWithoutWhatId();
        nullServiceTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 14, 0, 0);
        System.assertEquals(null, TFS_SLACalculator.calculateActivityDateForTask(nullServiceTask, null), 'Null service request type should return null');
        
        // Test empty service request type
        Task emptyServiceTask = RI_TestUtility.createTaskWithoutWhatId();
        emptyServiceTask.Service_Request_Type__c = '';
        emptyServiceTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 14, 0, 0);
        System.assertEquals(null, TFS_SLACalculator.calculateActivityDateForTask(emptyServiceTask, null), 'Empty service request type should return null');
        
        // Test with old task map
        Task taskWithOldMap = RI_TestUtility.createTaskWithoutWhatId();
        taskWithOldMap.Service_Request_Type__c = 'Billing Inquiry';
        Task oldTask = RI_TestUtility.createTaskWithoutWhatId();
        oldTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 16, 30, 0); // After 3 PM
        Map<Id, SObject> oldTasksMap = new Map<Id, SObject>{ taskWithOldMap.Id => oldTask };
        Date expectedAfter3PM = Date.newInstance(2024, 10, 1);
        System.assertEquals(expectedAfter3PM, TFS_SLACalculator.calculateActivityDateForTask(taskWithOldMap, oldTasksMap), 'Should use old task CreatedDate for calculation');
    }

    @isTest
    static void testSLACalculatorEdgeCases() {
        // Test weekend start time
        DateTime weekendStart = DateTime.newInstance(2024, 9, 28, 11, 0, 0); // Saturday
        DateTime expectedWeekend = DateTime.newInstance(2024, 10, 1, 11, 0, 0); // Monday
        System.assertEquals(expectedWeekend, TFS_SLACalculator.calculateTaskSL1(weekendStart, 8, false), 'Weekend start should adjust to next working day');
        
        // Test after work hours
        DateTime afterWorkHours = DateTime.newInstance(2024, 9, 30, 18, 0, 0);
        DateTime expectedAfterWork = DateTime.newInstance(2024, 10, 1, 11, 0, 0);
        System.assertEquals(expectedAfterWork, TFS_SLACalculator.calculateTaskSL1(afterWorkHours, 8, false), 'After work hours should adjust to next working day');
        
        // Test 5PM task after 3 PM
        DateTime after3PM = DateTime.newInstance(2024, 9, 30, 16, 0, 0);
        DateTime expected5PMAfter3 = DateTime.newInstance(2024, 10, 1, 17, 0, 0);
        System.assertEquals(expected5PMAfter3, TFS_SLACalculator.calculateTaskSL1(after3PM, 0, true), '5PM task after 3 PM should calculate to next day 5 PM');
    }
}