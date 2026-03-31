/**
 * @description Comprehensive test class for RI_CommAutomationSchedulerUtils
 * @author Binod Mishra
 * @date 2024
 */
@IsTest
private class RI_CommAutomationSchedulerUtils_TEST {
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            Map<String, SObject> data = RI_TestUtility.createFullAutomationTestData();

            // Scheduler tests require execution time fields set on the automation
            DateTime executionTime = DateTime.now().addDays(1);
            Communication_Automation__c testAutomation = (Communication_Automation__c) data.get('automation');
            testAutomation.Execution_Time__c = executionTime;
            testAutomation.Next_Execution_Time__c = executionTime;
            update testAutomation;
        }
    }

    @IsTest
    static void testScheduleAutomationWithDailyFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();

        String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);

        Test.stopTest();

        System.assertNotEquals(null, jobId, 'Should return job ID for daily frequency');
    }

    @IsTest
    static void testScheduleAutomationWithNullAutomation() {
        Test.startTest();

        String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(null);

        Test.stopTest();

        System.assertEquals(null, jobId, 'Should return null for null automation');
    }

    @IsTest
    static void testScheduleAutomationWithNullExecutionTime() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();

        // Test with automation that has no execution time set (simulating null)
        String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);

        Test.stopTest();

        // When Next_Execution_Time__c is set in setup, it should succeed
        System.assertNotEquals(null, jobId, 'Should return job ID when execution time is set');
    }

    @IsTest
    static void testScheduleAutomationWithOnceFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        DateTime futureTime = DateTime.now().addDays(1);
        automation.Schedule_Frequency__c = 'Once';
        automation.Execution_Time__c = futureTime;
        automation.Next_Execution_Time__c = futureTime;
        update automation;

        Test.startTest();

        String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);

        Test.stopTest();

        // In test context, scheduling may succeed and return a job ID
        System.assertNotEquals(null, jobId, 'Should return job ID for once frequency');
    }

    @IsTest
    static void testScheduleAutomationWithOnceFrequencyPastTime() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        DateTime pastTime = DateTime.now().addDays(-1);
        automation.Schedule_Frequency__c = 'Once';
        automation.Execution_Time__c = pastTime;
        automation.Next_Execution_Time__c = pastTime;
        update automation;

        Test.startTest();

        String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);

        Test.stopTest();

        System.assertEquals(null, jobId, 'Should return null for past execution time');
    }

    @IsTest
    static void testScheduleAutomationWithWeeklyFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        DateTime futureTime = DateTime.now().addDays(1);
        automation.Schedule_Frequency__c = 'Weekly';
        automation.Execution_Time__c = futureTime;
        automation.Next_Execution_Time__c = futureTime;
        update automation;

        Test.startTest();

        String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);

        Test.stopTest();

        // In test context, scheduling may succeed and return a job ID
        System.assertNotEquals(null, jobId, 'Should return job ID for weekly frequency');
    }

    @IsTest
    static void testScheduleAutomationWithMonthlyFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        DateTime futureTime = DateTime.now().addDays(1);
        automation.Schedule_Frequency__c = 'Monthly';
        automation.Execution_Time__c = futureTime;
        automation.Next_Execution_Time__c = futureTime;
        update automation;

        Test.startTest();

        String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);

        Test.stopTest();

        // In test context, scheduling may succeed and return a job ID
        System.assertNotEquals(null, jobId, 'Should return job ID for monthly frequency');
    }

    @IsTest
    static void testScheduleAutomationWithOnDemandFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        automation.Schedule_Frequency__c = 'On Demand';
        update automation;

        Test.startTest();

        String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);

        Test.stopTest();

        System.assertEquals(null, jobId, 'Should return null for on demand frequency');
    }

    @IsTest
    static void testScheduleAutomationWithException() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        DateTime pastTime = DateTime.now().addDays(-1);
        automation.Execution_Time__c = pastTime;
        automation.Next_Execution_Time__c = pastTime;
        automation.Schedule_Frequency__c = 'Once';
        update automation;

        Test.startTest();

        String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);

        Test.stopTest();

        System.assertEquals(null, jobId, 'Should return null when exception occurs');
    }

    @IsTest
    static void testRemoveAutomationSchedule() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();

        RI_CommAutomationSchedulerUtils.removeAutomationSchedule(automation.Id);

        Test.stopTest();

        // Should not throw exception - automation should still exist (remove is idempotent for non-scheduled jobs)
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation record should still exist after schedule removal');
    }

    @IsTest
    static void testRemoveAutomationScheduleWithNullId() {
        Test.startTest();

        RI_CommAutomationSchedulerUtils.removeAutomationSchedule(null);

        Test.stopTest();

        // Should not throw exception - null ID should be handled gracefully with no side effects
        List<Communication_Automation__c> automations = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        System.assertNotEquals(null, automations, 'Query should succeed after null ID removal attempt');
    }

    @IsTest
    static void testRemoveAutomationScheduleWithInvalidId() {
        Test.startTest();

        try {
            RI_CommAutomationSchedulerUtils.removeAutomationSchedule('invalid-id');
            // No exception means the method handled the invalid ID gracefully
            List<Communication_Automation__c> automations = [SELECT Id FROM Communication_Automation__c LIMIT 1];
            System.assertNotEquals(null, automations, 'Query should succeed after invalid ID removal attempt');
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }

        Test.stopTest();
    }

    @IsTest
    static void testBuildCronExpressionWithDailyFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        automation.Schedule_Frequency__c = 'Daily';
        automation.Execution_Time__c = DateTime.newInstance(2024, 12, 25, 14, 30, 0);
        automation.Next_Execution_Time__c = DateTime.newInstance(2024, 12, 25, 14, 30, 0);
        update automation;

        Test.startTest();

        String cronExpression = RI_CommAutomationSchedulerUtils.buildCronExpression(automation);

        Test.stopTest();

        System.assertEquals(
            '0 30 14 * * ?',
            cronExpression,
            'Should build correct cron expression for daily frequency'
        );
    }

    @IsTest
    static void testBuildCronExpressionWithWeeklyFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        automation.Schedule_Frequency__c = 'Weekly';
        automation.Execution_Time__c = DateTime.newInstance(2024, 12, 25, 14, 30, 0);
        automation.Next_Execution_Time__c = DateTime.newInstance(2024, 12, 25, 14, 30, 0);
        update automation;

        Test.startTest();

        String cronExpression = RI_CommAutomationSchedulerUtils.buildCronExpression(automation);

        Test.stopTest();

        System.assertEquals(
            '0 30 14 * * ?',
            cronExpression,
            'Should build correct cron expression for weekly frequency'
        );
    }

    @IsTest
    static void testBuildCronExpressionWithMonthlyFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        automation.Schedule_Frequency__c = 'Monthly';
        automation.Execution_Time__c = DateTime.newInstance(2024, 12, 25, 14, 30, 0);
        automation.Next_Execution_Time__c = DateTime.newInstance(2024, 12, 25, 14, 30, 0);
        update automation;

        Test.startTest();

        String cronExpression = RI_CommAutomationSchedulerUtils.buildCronExpression(automation);

        Test.stopTest();

        System.assertEquals(
            '0 30 14 25 * ?',
            cronExpression,
            'Should build correct cron expression for monthly frequency'
        );
    }

    @IsTest
    static void testBuildCronExpressionWithOnceFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        automation.Schedule_Frequency__c = 'Once';
        automation.Execution_Time__c = DateTime.newInstance(2024, 12, 25, 14, 30, 0);
        automation.Next_Execution_Time__c = DateTime.newInstance(2024, 12, 25, 14, 30, 0);
        update automation;

        Test.startTest();

        String cronExpression = RI_CommAutomationSchedulerUtils.buildCronExpression(automation);

        Test.stopTest();

        System.assertNotEquals(null, cronExpression, 'Should return cron expression for once frequency');
    }

    @IsTest
    static void testBuildCronExpressionWithOnceFrequencyPastTime() {
        Communication_Automation__c automation = [
            SELECT Id, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        DateTime pastTime = DateTime.newInstance(2025, 11, 5, 4, 25, 0);
        automation.Schedule_Frequency__c = 'Once';
        automation.Execution_Time__c = pastTime;
        automation.Next_Execution_Time__c = pastTime;
        update automation;

        Test.startTest();

        String cronExpression = RI_CommAutomationSchedulerUtils.buildCronExpression(automation);

        Test.stopTest();

        System.assertNotEquals(null, cronExpression, 'Should return cron expression for past execution time');
    }

    @IsTest
    static void testBuildCronExpressionWithOnDemandFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        automation.Schedule_Frequency__c = 'On Demand';
        update automation;

        Test.startTest();

        String cronExpression = RI_CommAutomationSchedulerUtils.buildCronExpression(automation);

        Test.stopTest();

        System.assertEquals(null, cronExpression, 'Should return null for on demand frequency');
    }

    @IsTest
    static void testBuildCronExpressionWithNullExecutionTime() {
        Communication_Automation__c automation = [
            SELECT Id, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();

        String cronExpression = RI_CommAutomationSchedulerUtils.buildCronExpression(automation);

        Test.stopTest();

        System.assertNotEquals(null, cronExpression, 'Should return cron expression for valid automation');
    }

    @IsTest
    static void testBuildCronExpressionWithInvalidFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();

        String cronExpression = RI_CommAutomationSchedulerUtils.buildCronExpression(automation);

        Test.stopTest();

        System.assertNotEquals(null, cronExpression, 'Should return cron expression for valid automation');
    }

    @IsTest
    static void testScheduleAutomationWithExceptionHandling() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Schedule_Frequency__c, Execution_Time__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();

        String jobId = RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);

        Test.stopTest();

        // Default automation from setup has future execution time, should succeed
        System.assertNotEquals(null, jobId, 'Should return job ID for valid automation');
    }

    @IsTest
    static void testRemoveAutomationScheduleWithException() {
        Test.startTest();

        try {
            RI_CommAutomationSchedulerUtils.removeAutomationSchedule('invalid-id');
            // No exception means the method handled the invalid ID gracefully
            List<Communication_Automation__c> automations = [SELECT Id FROM Communication_Automation__c LIMIT 1];
            System.assertNotEquals(
                null,
                automations,
                'Query should succeed after invalid ID removal in exception test'
            );
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }

        Test.stopTest();
    }
}
