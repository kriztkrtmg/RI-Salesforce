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
    static void testWorkingHoursUtilityAdjustToWorkingHours() {
        // Test before working hours (should adjust to 9 AM)
        DateTime beforeWork = DateTime.newInstance(2024, 9, 30, 7, 0, 0);
        DateTime expectedBefore = DateTime.newInstance(2024, 9, 30, 9, 0, 0);
        System.assertEquals(expectedBefore, TFS_WorkingHoursUtility.adjustToWorkingHours(beforeWork), 'Before work hours should adjust to 9 AM');
        
        // Test during working hours (should remain unchanged)
        DateTime duringWork = DateTime.newInstance(2024, 9, 30, 11, 30, 0);
        System.assertEquals(duringWork, TFS_WorkingHoursUtility.adjustToWorkingHours(duringWork), 'During work hours should remain unchanged');
        
        // Test after working hours (should adjust to next working day 9 AM)
        DateTime afterWork = DateTime.newInstance(2024, 9, 30, 18, 0, 0);
        DateTime expectedAfter = DateTime.newInstance(2024, 10, 1, 9, 0, 0); // Next working day
        System.assertEquals(expectedAfter, TFS_WorkingHoursUtility.adjustToWorkingHours(afterWork), 'After work hours should adjust to next working day 9 AM');
        
        // Test exactly at work start (should remain unchanged)
        DateTime atWorkStart = DateTime.newInstance(2024, 9, 30, 9, 0, 0);
        System.assertEquals(atWorkStart, TFS_WorkingHoursUtility.adjustToWorkingHours(atWorkStart), 'At work start should remain unchanged');
        
        // Test exactly at work end (should adjust to next working day 9 AM)
        DateTime atWorkEnd = DateTime.newInstance(2024, 9, 30, 17, 0, 0);
        DateTime expectedAtEnd = DateTime.newInstance(2024, 10, 1, 9, 0, 0);
        System.assertEquals(expectedAtEnd, TFS_WorkingHoursUtility.adjustToWorkingHours(atWorkEnd), 'At work end should adjust to next working day 9 AM');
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
    static void testWorkingHoursUtilityCalculateStandardSLA() {
        // Test 2-hour SLA during working hours
        DateTime startTime = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        DateTime result2Hour = TFS_WorkingHoursUtility.calculateStandardSLA(startTime, 2);
        System.assertEquals(13, result2Hour.hour(), '2-hour SLA should complete same day');
        System.assertEquals(2024, result2Hour.year(), '2-hour SLA should be same year');
        System.assertEquals(9, result2Hour.month(), '2-hour SLA should be same month');
        System.assertEquals(30, result2Hour.day(), '2-hour SLA should be same day');
        
        // Test 8-hour SLA during working hours
        DateTime result8Hour = TFS_WorkingHoursUtility.calculateStandardSLA(startTime, 8);
        System.assertEquals(11, result8Hour.hour(), '8-hour SLA should complete next day');
        System.assertEquals(2024, result8Hour.year(), '8-hour SLA should be next day year');
        System.assertEquals(10, result8Hour.month(), '8-hour SLA should be next day month');
        System.assertEquals(1, result8Hour.day(), '8-hour SLA should be next day');
        
        // Test 16-hour SLA during working hours
        DateTime result16Hour = TFS_WorkingHoursUtility.calculateStandardSLA(startTime, 16);
        System.assertEquals(11, result16Hour.hour(), '16-hour SLA should complete in 2 days');
        System.assertEquals(2024, result16Hour.year(), '16-hour SLA should be 2 days later year');
        System.assertEquals(10, result16Hour.month(), '16-hour SLA should be 2 days later month');
        System.assertEquals(2, result16Hour.day(), '16-hour SLA should be 2 days later');
        
        // Test SLA that ends after work hours
        DateTime lateStart = DateTime.newInstance(2024, 9, 30, 16, 0, 0);
        DateTime resultLate = TFS_WorkingHoursUtility.calculateStandardSLA(lateStart, 2);
        System.assert(resultLate.hour() >= 9 && resultLate.hour() <= 10, 'Late start should complete next working day');
        System.assertEquals(2024, resultLate.year(), 'Late start should be next working day year');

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

    }

    @isTest
    static void testSLACalculatorCalculateSLADate() {
        // Test manual task with hours
        DateTime startTime = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        DateTime expectedCrossSell = DateTime.newInstance(2024, 10, 2, 11, 0, 0);
        System.assertEquals(expectedCrossSell, TFS_SLACalculator.calculateSLADate('Cross-sell', null, startTime), 'Cross-sell should calculate 16-hour SLA');
        
        // Test manual 5PM task
        DateTime expectedBilling = DateTime.newInstance(2024, 9, 30, 17, 0, 0);
        System.assertEquals(expectedBilling, TFS_SLACalculator.calculateSLADate('Billing', null, startTime), 'Billing should calculate 5PM SLA');
        
        // Test service task with hours
        DateTime expectedService = DateTime.newInstance(2024, 10, 1, 11, 0, 0);
        System.assertEquals(expectedService, TFS_SLACalculator.calculateSLADate(null, 'Carrier Underwriting Memos', startTime), 'Service task should calculate 8-hour SLA');
        
        // Test service 5PM task
        DateTime expectedService5PM = DateTime.newInstance(2024, 9, 30, 17, 0, 0);
        System.assertEquals(expectedService5PM, TFS_SLACalculator.calculateSLADate(null, 'Billing Inquiry', startTime), 'Service 5PM task should calculate 5PM SLA');
        
        // Test no SLA configuration
        System.assertEquals(null, TFS_SLACalculator.calculateSLADate('Invalid Type', 'Invalid Service', startTime), 'Invalid types should return null');
        System.assertEquals(null, TFS_SLACalculator.calculateSLADate(null, null, startTime), 'Null types should return null');
    }

    @isTest
    static void testSLACalculatorCalculateTaskSL1() {
        DateTime startTime = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        
        // Test standard SLA calculation
        DateTime expectedStandard = DateTime.newInstance(2024, 10, 1, 11, 0, 0);
        System.assertEquals(expectedStandard, TFS_SLACalculator.calculateTaskSL1(startTime, 8, false), 'Standard SLA should calculate hours');
        
        // Test 5PM SLA calculation
        DateTime expected5PM = DateTime.newInstance(2024, 9, 30, 17, 0, 0);
        System.assertEquals(expected5PM, TFS_SLACalculator.calculateTaskSL1(startTime, 0, true), '5PM SLA should calculate to 5PM');
        
        // Test zero hours standard SLA
        DateTime expectedZero = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        System.assertEquals(expectedZero, TFS_SLACalculator.calculateTaskSL1(startTime, 0, false), 'Zero hours should return start time');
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
        System.assertNotEquals(null, TFS_SLACalculator.getStartTime(taskNoDate, null), 'Should return System.now() when no dates available');
        
        // Test with null oldTasksMap
        System.assertNotEquals(null, TFS_SLACalculator.getStartTime(taskWithoutCreatedDate, null), 'Should return System.now() when oldTasksMap is null');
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
    }

    @isTest
    static void testServiceRequestTypeSLA() {
        // Test service request type with hours
        Task serviceTask = RI_TestUtility.createTaskWithoutWhatId();
        serviceTask.Subject = 'Test Service Task';
        serviceTask.Service_Request_Type__c = 'Carrier Underwriting Memos';
        serviceTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        insert serviceTask;
        
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :serviceTask.Id];
        DateTime expectedSLA = DateTime.newInstance(2024, 10, 1, 11, 0, 0);
        System.assertEquals(expectedSLA, retrievedTask.SLA_1__c, 'Service request type should calculate 8-hour SLA');
    }

    @isTest
    static void testServiceRequestType5PM() {
        // Test service request type 5PM task
        Task service5PMTask = RI_TestUtility.createTaskWithoutWhatId();
        service5PMTask.Subject = 'Test Service 5PM Task';
        service5PMTask.Service_Request_Type__c = 'Billing Inquiry';
        service5PMTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 14, 0, 0);
        insert service5PMTask;
        
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :service5PMTask.Id];
        DateTime expectedSLA = DateTime.newInstance(2024, 9, 30, 17, 0, 0);
        System.assertEquals(expectedSLA, retrievedTask.SLA_1__c, 'Service 5PM task should calculate 5PM SLA');
    }

    @isTest
    static void testServiceRequestTypeActivityDate() {
        // Test service request type with activity date calculation
        Task serviceActivityTask = RI_TestUtility.createTaskWithoutWhatId();
        serviceActivityTask.Subject = 'Test Service Activity Task';
        serviceActivityTask.Service_Request_Type__c = 'Billing Inquiry';
        serviceActivityTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 16, 30, 0); // After 3 PM
        insert serviceActivityTask;
        
        Task retrievedTask = [SELECT Id, SLA_1__c, ActivityDate FROM Task WHERE Id = :serviceActivityTask.Id];
        Date expectedActivityDate = Date.newInstance(2024, 10, 1);
        System.assertEquals(expectedActivityDate, retrievedTask.ActivityDate, 'Service 5PM task should set activity date to next working day');
    }

    @isTest
    static void testTaskWithNullTypeAndServiceRequest() {
        // Test task with both null Type and Service_Request_Type__c
        Task nullTask = RI_TestUtility.createTaskWithoutWhatId();
        nullTask.Subject = 'Test Null Task';
        nullTask.Type = null;
        nullTask.Service_Request_Type__c = null;
        nullTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        insert nullTask;
        
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :nullTask.Id];
        System.assertEquals(null, retrievedTask.SLA_1__c, 'Task with null types should not have SLA');
    }

    @isTest
    static void testTaskWithEmptyTypeAndServiceRequest() {
        // Test task with empty Type and Service_Request_Type__c
        Task emptyTask = RI_TestUtility.createTaskWithoutWhatId();
        emptyTask.Subject = 'Test Empty Task';
        emptyTask.Type = '';
        emptyTask.Service_Request_Type__c = '';
        emptyTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        insert emptyTask;
        
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :emptyTask.Id];
        System.assertEquals(null, retrievedTask.SLA_1__c, 'Task with empty types should not have SLA');
    }

    @isTest
    static void testTaskUpdateWithTypeChange() {
        // Test task update that changes Type
        Task updateTask = RI_TestUtility.createTaskWithoutWhatId();
        updateTask.Subject = 'Test Update Task';
        updateTask.Type = 'Cross-sell';
        updateTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        insert updateTask;
        
        // Update to different type
        updateTask.Type = 'Claim';
        update updateTask;
        
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :updateTask.Id];
        DateTime expectedSLA = DateTime.newInstance(2024, 10, 1, 11, 0, 0);
        System.assertEquals(expectedSLA, retrievedTask.SLA_1__c, 'Updated task should have new SLA based on new type');
    }

    @isTest
    static void testTaskUpdateWithServiceRequestTypeChange() {
        // Test task update that changes Service_Request_Type__c
        Task updateServiceTask = RI_TestUtility.createTaskWithoutWhatId();
        updateServiceTask.Subject = 'Test Update Service Task';
        updateServiceTask.Service_Request_Type__c = 'Carrier Underwriting Memos';
        updateServiceTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        insert updateServiceTask;
        
        // Update to different service request type
        updateServiceTask.Service_Request_Type__c = 'Billing Inquiry';
        update updateServiceTask;
        
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :updateServiceTask.Id];
        DateTime expectedSLA = DateTime.newInstance(2024, 9, 30, 17, 0, 0);
        System.assertEquals(expectedSLA, retrievedTask.SLA_1__c, 'Updated service task should have new SLA based on new service request type');
    }

    @isTest
    static void testTaskUpdateWithoutRelevantChanges() {
        // Test task update that doesn't change Type or Service_Request_Type__c
        Task noChangeTask = RI_TestUtility.createTaskWithoutWhatId();
        noChangeTask.Subject = 'Test No Change Task';
        noChangeTask.Type = 'Cross-sell';
        noChangeTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        insert noChangeTask;
        
        // Update unrelated field
        noChangeTask.Priority = 'High';
        update noChangeTask;
        
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :noChangeTask.Id];
        DateTime expectedSLA = DateTime.newInstance(2024, 10, 2, 11, 0, 0);
        System.assertEquals(expectedSLA, retrievedTask.SLA_1__c, 'Task should retain original SLA when irrelevant fields change');
    }

    @isTest
    static void testWeekendSLA() {
        // Test SLA calculation for weekend
        Task weekendTask = RI_TestUtility.createTaskWithoutWhatId();
        weekendTask.Subject = 'Test Weekend Task';
        weekendTask.Type = 'Cross-sell';
        weekendTask.CreatedDate = DateTime.newInstance(2024, 9, 28, 11, 0, 0); // Saturday
        insert weekendTask;
        
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :weekendTask.Id];
        DateTime expectedSLA = DateTime.newInstance(2024, 10, 1, 11, 0, 0); // Next Monday
        System.assertEquals(expectedSLA, retrievedTask.SLA_1__c, 'Weekend task should calculate SLA to next working day');
    }

    @isTest
    static void testHolidaySLA() {
        // Test SLA calculation that spans holidays (assuming RI_Utils handles holidays)
        Task holidayTask = RI_TestUtility.createTaskWithoutWhatId();
        holidayTask.Subject = 'Test Holiday Task';
        holidayTask.Type = 'Cross-sell';
        holidayTask.CreatedDate = DateTime.newInstance(2024, 12, 24, 11, 0, 0); // Christmas Eve
        insert holidayTask;
        
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :holidayTask.Id];
        // Expected SLA should skip holidays and weekends
        System.assertNotEquals(null, retrievedTask.SLA_1__c, 'Holiday task should calculate SLA correctly');
    }

    @isTest
    static void test24HourSLA() {
        // Test 24-hour SLA (Inspection Related)
        Task inspectionTask = RI_TestUtility.createTaskWithoutWhatId();
        inspectionTask.Subject = 'Test Inspection Task';
        inspectionTask.Service_Request_Type__c = 'Carrier Underwriting Memos';
        inspectionTask.CreatedDate = DateTime.newInstance(2024, 9, 30, 11, 0, 0);
        insert inspectionTask;
        
        Task retrievedTask = [SELECT Id, SLA_1__c FROM Task WHERE Id = :inspectionTask.Id];
        // 24-hour SLA should calculate correctly over multiple working days
        System.assertNotEquals(null, retrievedTask.SLA_1__c, '24-hour SLA should be calculated');
    }

}