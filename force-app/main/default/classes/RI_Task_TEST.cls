/**
 * @description Test class for RI_Task class.
 * Tests various aspects of Task functionality including:
 * - SLA calculations for different task types and time scenarios
 * - Partner visit tracking and updates
 * - Compliance action item validation
 * - Task assignment and ownership changes
 * - Follow-up task due date management
 * - Cancellation task status updates
 * 
 * @author            : Suman M
 * @group             : Task Management
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
@isTest
private class RI_Task_TEST {
    /** @description Record type ID for In-Person Meeting tasks */
    public static final Id IN_PERSON_MEETING = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('In_Person_Meeting')
        .getRecordTypeId();

    /**
     * @description Tests the after insert trigger functionality for partner visit tasks
     * Verifies that partner's Last_Visited_Date__c and Last_Visit_Outcome__c are updated correctly
     */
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

    /**
     * @description Tests the after update trigger functionality for partner visit tasks
     * Verifies that partner's visit information is updated when task details change
     */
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

    /**
     * @description Tests SLA calculation for 16-hour tasks created before work hours
     * Verifies SLA is set to end of second working day
     */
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

    /**
     * @description Tests SLA calculation for 16-hour tasks created during work hours
     * Verifies SLA is set to same time on second working day
     */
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

    /**
     * @description Tests SLA calculation for 16-hour tasks created before weekend
     * Verifies SLA is set to next working day
     */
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

    /**
     * @description Tests SLA calculation for 16-hour tasks created during weekend
     * Verifies SLA is set to next working day
     */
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

    /**
     * @description Tests SLA calculation for 16-hour tasks created after work hours
     * Verifies SLA is set to end of second working day
     */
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

    /**
     * @description Tests SLA calculation for 8-hour tasks created before work hours
     * Verifies SLA is set to end of same working day
     */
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

    /**
     * @description Tests SLA calculation for 8-hour tasks created during work hours
     * Verifies SLA is set to same time next working day
     */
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

    /**
     * @description Tests SLA calculation for 8-hour tasks created after work hours
     * Verifies SLA is set to end of next working day
     */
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

    /**
     * @description Tests SLA calculation for 8-hour tasks created on Saturday
     * Verifies SLA is set to end of next working day
     */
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

    /**
     * @description Tests SLA calculation for 2-hour tasks created before work hours
     * Verifies SLA is set to 2 hours from start of work day
     */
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

    /**
     * @description Tests SLA calculation for 2-hour tasks created during work hours
     * Verifies SLA is set to 2 hours from creation time
     */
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

    /**
     * @description Tests SLA calculation for 2-hour tasks created after work hours
     * Verifies SLA is set to 2 hours from start of next work day
     */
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

    /**
     * @description Tests SLA calculation for 2-hour tasks created on Sunday
     * Verifies SLA is set to 2 hours from start of next working day
     */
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

    /**
     * @description Tests SLA calculation for 5PM tasks created before 3PM
     * Verifies SLA is set to 5PM of same day
     */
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

    /**
     * @description Tests SLA calculation for 5PM tasks created after 3PM
     * Verifies SLA is set to 5PM of next day
     */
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

    /**
     * @description Tests task creation without SLA type
     * Verifies SLA_1__c remains null
     */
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

    /**
     * @description Tests task update without SLA type
     * Verifies SLA_1__c is cleared
     */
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

    /**
     * @description Tests task type update and SLA recalculation
     * Verifies SLA_1__c is updated based on new task type
     */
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

    /**
     * @description Tests task update without type change
     * Verifies SLA_1__c remains unchanged
     */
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

    /**
     * @description Tests SLA calculation for user in PST timezone
     * Verifies SLA calculations respect user's timezone
     */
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

    /**
     * @description Tests validation of compliance action items with overlapping entries
     * Verifies error is added when same item appears in both applicable and inapplicable lists
     */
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
        System.assert(
            task.getErrors()[0]
                .getMessage()
                .contains(
                    'The same compliance action item cannot be selected as both applicable and inapplicable. Overlap: Item3'
                ),
            'Task error message should indicate overlap for Item3'
        );
    }

    /**
     * @description Tests validation of compliance action items with empty lists
     * Verifies no errors are added when both lists are empty
     */
    @isTest
    static void testValidateComplianceActionItemsEmptyLists() {
        // Create a task with empty Applicable_Items_List__c and Inapplicable_Items_List__c
        Task task = new Task(Applicable_Items_List__c = '', Inapplicable_Items_List__c = '');

        List<Task> tasks = new List<Task>{ task };

        Test.startTest();
        RI_Task riTask = new RI_Task(tasks, null);
        riTask.validateComplianceActionItems(tasks);
        Test.stopTest();

        // Assert that no error is added to the task
        System.assertEquals(0, task.getErrors().size(), 'No error should be added when both lists are empty');
    }

    /**
     * @description Tests validation of compliance action items with no overlap
     * Verifies no errors are added when lists have no common items
     */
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
        System.assertEquals(
            0,
            task.getErrors().size(),
            'No error should be added when there is no overlap between the lists'
        );
    }

    /**
     * @description Sets up test data including users, accounts, and policies
     * Creates necessary test records for other test methods
     */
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

    /**
     * @description Tests assignee change date on task insert
     * Verifies Assignee_Change_Date__c is set on insert
     */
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

    /**
     * @description Tests assignee change date on task update
     * Verifies Assignee_Change_Date__c is updated when owner changes
     */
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

    /**
     * @description Tests cancellation task status update
     * Verifies policy's Cancellation_Task_Status__c is updated when task status changes
     */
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

    /**
     * @description Tests update of Follow_Up_Task_Due_Date__c on policy when Follow_Up task is updated
     * Verifies Follow_Up_Task_Due_Date__c is updated to match the task ActivityDate
     */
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
}
