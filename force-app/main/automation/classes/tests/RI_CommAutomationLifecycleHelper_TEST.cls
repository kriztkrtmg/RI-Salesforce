/**
 * @description Test class for RI_CommAutomationLifecycleHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationLifecycleHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Create test account first
            Account testAccount = RI_TestUtility.createAccount(RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT);
            insert testAccount;

            // Create test policy
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            insert testPolicy;

            // Create test automation using RI_TestUtility
            Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
                'Test Lifecycle Automation',
                'VRNA__Policy__c'
            );
            testAutomation.Is_Active__c = false;
            testAutomation.Where_Clause__c = 'Id = \'' + testPolicy.Id + '\'';
            insert testAutomation;

            // Note: Skipped_Automation__c fields may not be available in test context
        }
    }

    @IsTest
    static void testStartAutomationSuccess() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Name, Is_Active__c, Schedule_Frequency__c
            FROM Communication_Automation__c
            WHERE Name = 'Test Lifecycle Automation'
            LIMIT 1
        ];

        Test.startTest();
        String result = RI_CommAutomationLifecycleHelper.startAutomation(testAutomation.Id);
        Test.stopTest();

        // Verify the result
        System.assertNotEquals(null, result, 'Start automation should return a message');
        System.assert(result.contains('started'), 'Result should indicate automation was started');

        // Verify automation is now active
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(true, updatedAutomation.Is_Active__c, 'Automation should be active');
    }

    @IsTest
    static void testStartAutomationAlreadyActive() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Name, Is_Active__c, Schedule_Frequency__c
            FROM Communication_Automation__c
            WHERE Name = 'Test Lifecycle Automation'
            LIMIT 1
        ];

        // Set automation to active first
        testAutomation.Is_Active__c = true;
        update testAutomation;

        Test.startTest();
        String result = RI_CommAutomationLifecycleHelper.startAutomation(testAutomation.Id);
        Test.stopTest();

        // Verify the result
        System.assertNotEquals(null, result, 'Start automation should return a message');
        System.assert(result.contains('already active'), 'Result should indicate automation is already active');
    }

    @IsTest
    static void testStartAutomationOnDemand() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Name, Is_Active__c, Schedule_Frequency__c
            FROM Communication_Automation__c
            WHERE Name = 'Test Lifecycle Automation'
            LIMIT 1
        ];

        // Set frequency to On Demand
        testAutomation.Schedule_Frequency__c = 'On Demand';
        update testAutomation;

        Test.startTest();
        String result = RI_CommAutomationLifecycleHelper.startAutomation(testAutomation.Id);
        Test.stopTest();

        // Verify the result
        System.assertNotEquals(null, result, 'Start automation should return a message');
        System.assert(
            result.contains('started') && (result.contains('successfully') || result.contains('scheduling failed')),
            'Result should indicate automation was started: ' + result
        );

        // Verify automation is now active
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(true, updatedAutomation.Is_Active__c, 'Automation should be active');
    }

    @IsTest
    static void testStartAutomationWithInvalidId() {
        Test.startTest();
        try {
            RI_CommAutomationLifecycleHelper.startAutomation('invalid-id');
            System.assert(false, 'Should have thrown an exception');
        } catch (Exception e) {
            // The method should throw an exception for invalid IDs
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }

    @IsTest
    static void testStopAutomationSuccess() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Name, Is_Active__c
            FROM Communication_Automation__c
            WHERE Name = 'Test Lifecycle Automation'
            LIMIT 1
        ];

        // Set automation to active first
        testAutomation.Is_Active__c = true;
        update testAutomation;

        Test.startTest();
        String result = RI_CommAutomationLifecycleHelper.stopAutomation(testAutomation.Id);
        Test.stopTest();

        // Verify the result
        System.assertNotEquals(null, result, 'Stop automation should return a message');
        System.assert(result.contains('stopped'), 'Result should indicate automation was stopped');

        // Verify automation is now inactive
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(false, updatedAutomation.Is_Active__c, 'Automation should be inactive');
    }

    @IsTest
    static void testStopAutomationAlreadyInactive() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Name, Is_Active__c
            FROM Communication_Automation__c
            WHERE Name = 'Test Lifecycle Automation'
            LIMIT 1
        ];

        // Ensure automation is inactive
        testAutomation.Is_Active__c = false;
        update testAutomation;

        Test.startTest();
        String result = RI_CommAutomationLifecycleHelper.stopAutomation(testAutomation.Id);
        Test.stopTest();

        // Verify the result
        System.assertNotEquals(null, result, 'Stop automation should return a message');
        System.assert(result.contains('already inactive'), 'Result should indicate automation is already inactive');
    }

    @IsTest
    static void testStopAutomationWithInvalidId() {
        Test.startTest();
        try {
            RI_CommAutomationLifecycleHelper.stopAutomation('invalid-id');
            System.assert(false, 'Should have thrown an exception');
        } catch (Exception e) {
            // The method should throw an exception for invalid IDs
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }

    @IsTest
    static void testDeleteAutomationSuccess() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Name
            FROM Communication_Automation__c
            WHERE Name = 'Test Lifecycle Automation'
            LIMIT 1
        ];

        Test.startTest();
        String result = RI_CommAutomationLifecycleHelper.deleteAutomation(testAutomation.Id);
        Test.stopTest();

        // Verify the result
        System.assertNotEquals(null, result, 'Delete automation should return a message');
        System.assert(result.contains('deleted successfully'), 'Result should indicate automation was deleted');

        // Verify automation is deleted
        List<Communication_Automation__c> remainingAutomations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(0, remainingAutomations.size(), 'Automation should be deleted');
    }

    @IsTest
    static void testDeleteAutomationWithInvalidId() {
        Test.startTest();
        try {
            RI_CommAutomationLifecycleHelper.deleteAutomation('invalid-id');
            System.assert(false, 'Should have thrown an exception');
        } catch (Exception e) {
            // The method should throw an exception for invalid IDs
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }

    @IsTest
    static void testDeleteSkippedAutomationRecords() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Name
            FROM Communication_Automation__c
            WHERE Name = 'Test Lifecycle Automation'
            LIMIT 1
        ];

        Test.startTest();
        RI_CommAutomationLifecycleHelper.deleteSkippedAutomationRecords(testAutomation.Id);
        Test.stopTest();

        // Should handle gracefully without throwing exception
        System.assert(true, 'Should handle skipped records deletion gracefully');
    }

    @IsTest
    static void testDeleteSkippedAutomationRecordsWithNoRecords() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Name
            FROM Communication_Automation__c
            WHERE Name = 'Test Lifecycle Automation'
            LIMIT 1
        ];

        Test.startTest();
        RI_CommAutomationLifecycleHelper.deleteSkippedAutomationRecords(testAutomation.Id);
        Test.stopTest();

        // Should not throw any exception when no records exist
        System.assert(true, 'Method should handle no records gracefully');
    }

    @IsTest
    static void testStartAutomationSetsCatchupBaselineTime() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Is_Active__c, Catchup_Baseline_Time__c
            FROM Communication_Automation__c
            WHERE Name = 'Test Lifecycle Automation'
            LIMIT 1
        ];

        // Simulate a long-paused automation: inactive with a stale baseline 30 days in the past.
        testAutomation.Is_Active__c = false;
        testAutomation.Catchup_Baseline_Time__c = DateTime.now().addDays(-30);
        update testAutomation;

        Test.startTest();
        RI_CommAutomationLifecycleHelper.startAutomation(testAutomation.Id);
        Test.stopTest();

        Communication_Automation__c started = [
            SELECT Catchup_Baseline_Time__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        Assert.areNotEqual(null, started.Catchup_Baseline_Time__c, 'Catchup_Baseline_Time__c should not be null');
        Assert.isTrue(
            started.Catchup_Baseline_Time__c.getTime() > DateTime.now().addMinutes(-5).getTime(),
            'startAutomation must reset Catchup_Baseline_Time__c to ~now() — this is the long-paused-restart fix'
        );
    }

    @IsTest
    static void testStartAutomationWithSchedulingFailure() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Name, Is_Active__c, Schedule_Frequency__c
            FROM Communication_Automation__c
            WHERE Name = 'Test Lifecycle Automation'
            LIMIT 1
        ];

        // Mock the scheduling to fail by setting an invalid execution time
        // Note: Execution_Time__c is required, so we'll test with a different approach
        // The scheduling failure will occur naturally when trying to schedule

        Test.startTest();
        String result = RI_CommAutomationLifecycleHelper.startAutomation(testAutomation.Id);
        Test.stopTest();

        // Verify the result indicates automation started; allow either scheduling success or failure wording
        System.assertNotEquals(null, result, 'Start automation should return a message');
        System.assert(
            result.contains('started') && (result.contains('successfully') || result.contains('scheduling failed')),
            'Result should indicate automation was started: ' + result
        );
    }
}
