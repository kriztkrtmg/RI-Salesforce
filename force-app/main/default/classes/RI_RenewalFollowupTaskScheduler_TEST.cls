/**
 * @description       :
 * @author            : Kishan Ghimire
 * @group             :
 * @last modified on  : 08-06-2025
 * @last modified by  : Sumee
 **/
@isTest
private class RI_RenewalFollowupTaskScheduler_TEST {
    //private static User adminUser = RI_TestUtility.createAdminUser();
    @testSetup
    static void setupTestData() {
        Date td = Date.today();
        User adminUser = RI_TestUtility.createAdminUser();
        adminUser.VRNA__Account_Manager__c = true;
        update adminUser;
        // Create test policies
        System.runAs(adminUser) {
            Account testAccountPL = RI_TestUtility.createAccount('Renegade Test Account PL');
            insert testAccountPL;

            Account testAccountCL = RI_TestUtility.createAccountCL('Renegade Test Account CL');
            insert testAccountCL;

            VRNA__Policy__c writtenPLPolicy = RI_TestUtility.createPolicyWithRecordType(
                testAccountPL.Id,
                RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL),
                td,
                td.addDays(45)
            );
            writtenPLPolicy.VRNA__Status__c = null;
            writtenPLPolicy.VRNA__Account_Manager__c = adminUser.Id;
            writtenPLPolicy.VRNA__Package_Type__c = 'Monoline';
            writtenPLPolicy.VRNA__Department__c = 'Personal';
            writtenPLPolicy.VRNA__Branch__c = 'Platform';
            insert writtenPLPolicy;

            VRNA__Policy__c writtenCLPolicy = RI_TestUtility.createPolicyWithRecordType(
                testAccountCL.Id,
                RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_COMMERCIAL),
                td,
                td.addDays(60)
            );
            writtenCLPolicy.VRNA__Status__c = null;
            writtenCLPolicy.VRNA__Policy_Type__c = 'Accident';
            writtenCLPolicy.VRNA__Account_Manager__c = adminUser.Id;
            writtenCLPolicy.VRNA__Package_Type__c = 'Monoline';
            writtenCLPolicy.VRNA__Department__c = 'Commercial';
            writtenCLPolicy.VRNA__Branch__c = 'Platform';
            insert writtenCLPolicy;

            VRNA__Policy__c writtenBenefitsPolicy = RI_TestUtility.createPolicyWithRecordType(
                testAccountPL.Id,
                RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_BENIFITS),
                td,
                td.addDays(30)
            );
            writtenBenefitsPolicy.VRNA__Policy_Type__c = 'Life';
            writtenBenefitsPolicy.VRNA__Account_Manager__c = adminUser.Id;
            writtenBenefitsPolicy.VRNA__Package_Type__c = 'Monoline';
            writtenBenefitsPolicy.VRNA__Department__c = 'Benefits';
            writtenBenefitsPolicy.VRNA__Branch__c = 'Platform';
            insert writtenBenefitsPolicy;

            // Create open tasks for one of the policies
            Task openTask = new Task(
                WhatId = writtenBenefitsPolicy.Id,
                OwnerId = adminUser.Id,
                Status = 'Not Started',
                Priority = 'Normal',
                Subject = 'Test Task'
            );
            insert openTask;
        }
    }

    @isTest
    static void testSkipTaskCreationForPoliciesWithOpenTasks() {
        // Run the method
        DateTime futureDate = DateTime.now().addDays(1);
        Integer year = futureDate.year();
        Integer month = futureDate.month();
        Integer day = futureDate.day();
        Test.startTest();
        System.schedule(
            'Test RI_RenewalFollowupTaskScheduler Job',
            '0 0 0 ' + day + ' ' + month + ' ? ' + year,
            new RI_RenewalFollowupTaskScheduler()
        );
        Test.stopTest();

        // Verify tasks were created for all policies since the open task is not a conflicting type
        List<Task> tasks = [
            SELECT Id, WhatId, Status, Subject
            FROM Task
            WHERE Subject LIKE 'Renewal Follow-up%'
        ];

        System.assertEquals(3, tasks.size(), 'There should be 3 renewal tasks created (one for each policy).');
    }

    @isTest
    static void testSkipTaskCreationForPoliciesWithExceptedTaskTypes() {
        User adminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' LIMIT 1];

        // Get the Commercial policy specifically
        VRNA__Policy__c commercialPolicy = [
            SELECT Id, VRNA__Department__c, VRNA__Account__r.Name
            FROM VRNA__Policy__c
            WHERE VRNA__Department__c = 'Commercial'
            LIMIT 1
        ];

        // Create a non-completed Cancellation task for Commercial policy
        // Since it's Commercial, it should still get a renewal task despite the Cancellation task
        Task openTask = new Task(
            WhatId = commercialPolicy.Id,
            OwnerId = adminUser.Id,
            Status = 'Not Started',
            Priority = 'Normal',
            Subject = 'Test Task',
            Type = 'Cancellation'
        );
        insert openTask;

        // Run the method
        DateTime futureDate = DateTime.now().addDays(1);
        Integer year = futureDate.year();
        Integer month = futureDate.month();
        Integer day = futureDate.day();
        Test.startTest();
        System.schedule(
            'Test RI_RenewalFollowupTaskScheduler Job',
            '0 0 0 ' + day + ' ' + month + ' ? ' + year,
            new RI_RenewalFollowupTaskScheduler()
        );
        Test.stopTest();

        List<Task> tasks = [
            SELECT Id, WhatId, Status, Subject
            FROM Task
            WHERE Subject LIKE 'Renewal Follow-up%'
        ];

        // Should have 2 tasks: one for Personal policy and one for Benefits policy
        // Commercial policy should also get a task despite having Cancellation task
        System.assertEquals(
            3,
            tasks.size(),
            'There should be 3 renewal tasks created (including Commercial policy despite Cancellation task).'
        );

        // Verify the Commercial policy got a renewal task
        Boolean foundTaskForCommercialPolicy = false;
        for (Task task : tasks) {
            if (task.WhatId == commercialPolicy.Id) {
                foundTaskForCommercialPolicy = true;
                break;
            }
        }
        System.assert(
            foundTaskForCommercialPolicy,
            'Renewal task should be created for the Commercial policy despite having a Cancellation task.'
        );
    }

    @isTest
    static void testSkipTaskCreationForNonCommercialPoliciesWithCancellationTasks() {
        User adminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' LIMIT 1];

        // Get all policies and find one that's not Commercial or Trucking
        List<VRNA__Policy__c> policies = [
            SELECT Id, VRNA__Department__c, VRNA__Policy_Type__c
            FROM VRNA__Policy__c
        ];

        VRNA__Policy__c testPolicy = null;
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Department__c != 'Commercial' && policy.VRNA__Department__c != 'Trucking') {
                testPolicy = policy;
                break;
            }
        }

        // If all policies are Commercial/Trucking, skip this test or use a different approach
        if (testPolicy == null) {
            return;
        }

        // Create a non-completed Cancellation task for non-Commercial policy
        // This should block renewal task creation
        Task openTask = new Task(
            WhatId = testPolicy.Id,
            OwnerId = adminUser.Id,
            Status = 'Not Started',
            Priority = 'Normal',
            Subject = 'Test Task',
            Type = 'Cancellation'
        );
        insert openTask;

        // Run the method
        DateTime futureDate = DateTime.now().addDays(1);
        Integer year = futureDate.year();
        Integer month = futureDate.month();
        Integer day = futureDate.day();
        Test.startTest();
        System.schedule(
            'Test RI_RenewalFollowupTaskScheduler Job',
            '0 0 0 ' + day + ' ' + month + ' ? ' + year,
            new RI_RenewalFollowupTaskScheduler()
        );
        Test.stopTest();

        List<Task> tasks = [
            SELECT Id, WhatId, Status, Subject
            FROM Task
            WHERE Subject LIKE 'Renewal Follow-up%'
        ];
        System.assertEquals(
            2,
            tasks.size(),
            'There should be 2 renewal tasks created (excluding the non-Commercial policy with Cancellation task).'
        );
    }

    @isTest
    static void testSkipTaskCreationForHIGAdvisorsBranch() {
        VRNA__Policy__c higPolicy = [
            SELECT Id, VRNA__Branch__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__r.Name = 'Renegade Test Account PL'
            LIMIT 1
        ];
        higPolicy.VRNA__Branch__c = 'HIG Advisors LLC';
        update higPolicy;

        DateTime futureDate = DateTime.now().addDays(1);
        Integer year = futureDate.year();
        Integer month = futureDate.month();
        Integer day = futureDate.day();
        Test.startTest();
        System.schedule(
            'Test RI_RenewalFollowupTaskScheduler Job',
            '0 0 0 ' + day + ' ' + month + ' ? ' + year,
            new RI_RenewalFollowupTaskScheduler()
        );
        Test.stopTest();

        List<Task> tasks = [
            SELECT Id, WhatId
            FROM Task
            WHERE Subject LIKE 'Renewal Follow-up%' AND WhatId = :higPolicy.Id
        ];
        System.assertEquals(0, tasks.size(), 'No renewal task should be created for HIG Advisors LLC branch policies.');

        List<Task> otherTasks = [
            SELECT Id
            FROM Task
            WHERE Subject LIKE 'Renewal Follow-up%' AND WhatId != :higPolicy.Id
        ];
        System.assertEquals(2, otherTasks.size(), 'Other branches should still receive renewal tasks.');
    }

    @isTest
    static void testSkipTaskCreationForRenewalAndNonRenewalTasks() {
        User adminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' LIMIT 1];
        VRNA__Policy__c writtenCLPolicy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Account__r.Name = 'Renegade Test Account CL'
            LIMIT 1
        ];

        // Create a Renewal task - this should block renewal task creation for any policy type
        Task renewalTask = new Task(
            WhatId = writtenCLPolicy.Id,
            OwnerId = adminUser.Id,
            Status = 'Not Started',
            Priority = 'Normal',
            Subject = 'Test Task',
            Type = 'Renewal'
        );
        insert renewalTask;

        // Run the method
        DateTime futureDate = DateTime.now().addDays(1);
        Integer year = futureDate.year();
        Integer month = futureDate.month();
        Integer day = futureDate.day();
        Test.startTest();
        System.schedule(
            'Test RI_RenewalFollowupTaskScheduler Job',
            '0 0 0 ' + day + ' ' + month + ' ? ' + year,
            new RI_RenewalFollowupTaskScheduler()
        );
        Test.stopTest();

        List<Task> tasks = [
            SELECT Id, WhatId, Status, Subject
            FROM Task
            WHERE Subject LIKE 'Renewal Follow-up%'
        ];
        System.assertEquals(
            2,
            tasks.size(),
            'There should be 2 renewal tasks created (excluding the policy with existing Renewal task).'
        );
    }
}
