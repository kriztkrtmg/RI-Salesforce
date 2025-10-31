/**
 * @description Test class for RI_CommAutomationDashboardHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutoDashboardHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(Name = 'Test Policy', VRNA__Account__c = testAccount.Id);
        insert testPolicy;

        // Create active daily automation with execution today
        Communication_Automation__c activeDailyToday = new Communication_Automation__c(
            Name = 'Active Daily Today',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now(),
            Next_Execution_Time__c = DateTime.now(),
            Is_Active__c = true
        );
        insert activeDailyToday;

        // Create active weekly automation
        Communication_Automation__c activeWeekly = new Communication_Automation__c(
            Name = 'Active Weekly',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Weekly',
            Execution_Time__c = DateTime.now().addDays(7),
            Next_Execution_Time__c = DateTime.now().addDays(7),
            Is_Active__c = true
        );
        insert activeWeekly;

        // Create inactive automation
        Communication_Automation__c inactive = new Communication_Automation__c(
            Name = 'Inactive Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = false
        );
        insert inactive;

        // Create immediate automation (should be excluded)
        Communication_Automation__c immediate = new Communication_Automation__c(
            Name = 'Immediate Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Immediate',
            Execution_Time__c = DateTime.now(),
            Is_Active__c = true
        );
        insert immediate;

        // Create skipped automation record
        Skipped_Automation__c skipped = new Skipped_Automation__c(
            Communication_Automation__c = activeDailyToday.Id,
            Target_Record_ID__c = testPolicy.Id,
            Target_Record_Type__c = 'VRNA__Policy__c',
            Skipped_Date__c = Date.today(),
            Next_Execution_Date__c = Date.today().addDays(1),
            Active__c = true
        );
        insert skipped;
    }

    @IsTest
    static void testGetAutomationSummaryCounts() {
        Test.startTest();
        Map<String, Integer> result = RI_CommAutomationDashboardHelper.getAutomationSummaryCounts();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey('active'), 'Should contain active count');
        System.assert(result.containsKey('inactive'), 'Should contain inactive count');
        System.assert(result.containsKey('daily'), 'Should contain daily count');
        System.assert(result.containsKey('today'), 'Should contain today count');

        // We have 2 active (excluding immediate) and 1 inactive
        System.assertEquals(2, result.get('active'), 'Should have 2 active automations');
        System.assertEquals(1, result.get('inactive'), 'Should have 1 inactive automation');
        System.assertEquals(1, result.get('daily'), 'Should have 1 daily automation');
        System.assertEquals(1, result.get('today'), 'Should have 1 automation executing today');
    }

    @IsTest
    static void testGetAutomationSummaryCountsWithNoAutomations() {
        // Delete skipped records first, then automations
        delete [SELECT Id FROM Skipped_Automation__c];
        delete [SELECT Id FROM Communication_Automation__c];

        Test.startTest();
        Map<String, Integer> result = RI_CommAutomationDashboardHelper.getAutomationSummaryCounts();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.get('active'), 'Should have 0 active automations');
        System.assertEquals(0, result.get('inactive'), 'Should have 0 inactive automations');
        System.assertEquals(0, result.get('daily'), 'Should have 0 daily automations');
        System.assertEquals(0, result.get('today'), 'Should have 0 automations executing today');
    }

    @IsTest
    static void testGetAutomationRecordCountsForSection() {
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Schedule_Frequency__c != 'Immediate'
            LIMIT 2
        ];

        List<String> automationIds = new List<String>();
        for (Communication_Automation__c auto : automations) {
            automationIds.add(auto.Id);
        }

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.RecordCountWrapper> result = RI_CommAutomationDashboardHelper.getAutomationRecordCountsForSection(
            automationIds
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(automationIds.size(), result.size(), 'Should return count for each automation');
    }

    @IsTest
    static void testGetAutomationRecordCountsForSectionWithNullIds() {
        Test.startTest();
        List<RI_CommAutomationWrapperHelper.RecordCountWrapper> result = RI_CommAutomationDashboardHelper.getAutomationRecordCountsForSection(
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty list for null IDs');
    }

    @IsTest
    static void testGetAutomationRecordCountsForSectionWithEmptyIds() {
        Test.startTest();
        List<RI_CommAutomationWrapperHelper.RecordCountWrapper> result = RI_CommAutomationDashboardHelper.getAutomationRecordCountsForSection(
            new List<String>()
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty list for empty IDs');
    }

    @IsTest
    static void testGetAutomationRecordCountsWithSkippedRecords() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Active Daily Today'
            LIMIT 1
        ];

        List<String> automationIds = new List<String>{ automation.Id };

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.RecordCountWrapper> result = RI_CommAutomationDashboardHelper.getAutomationRecordCountsForSection(
            automationIds
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should return count for the automation');
        // The count should exclude skipped records
        System.assertNotEquals(null, result[0].recordCount, 'Record count should not be null');
    }

    @IsTest
    static void testGetBulkSkippedAutomationRecordsWithEmptyList() {
        // This tests the private method indirectly through getAutomationRecordCountsForSection
        Test.startTest();
        List<RI_CommAutomationWrapperHelper.RecordCountWrapper> result = RI_CommAutomationDashboardHelper.getAutomationRecordCountsForSection(
            new List<String>()
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should handle empty automation list');
    }

    @IsTest
    static void testGetAutomationSummaryCountsWithMixedFrequencies() {
        // Update one automation to be monthly
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Active Weekly'
            LIMIT 1
        ];
        automation.Schedule_Frequency__c = 'Monthly';
        update automation;

        Test.startTest();
        Map<String, Integer> result = RI_CommAutomationDashboardHelper.getAutomationSummaryCounts();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(2, result.get('active'), 'Should still have 2 active automations');
        System.assertEquals(1, result.get('daily'), 'Should have 1 daily automation');
    }

    @IsTest
    static void testGetAutomationSummaryCountsWithFutureExecution() {
        // Create automation with future execution date (not today)
        Communication_Automation__c futureAuto = new Communication_Automation__c(
            Name = 'Future Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(5),
            Next_Execution_Time__c = DateTime.now().addDays(5),
            Is_Active__c = true
        );
        insert futureAuto;

        Test.startTest();
        Map<String, Integer> result = RI_CommAutomationDashboardHelper.getAutomationSummaryCounts();
        Test.stopTest();

        // Today count should not include the future automation
        System.assertEquals(1, result.get('today'), 'Should still have 1 automation executing today');
    }

    @IsTest
    static void testGetAutomationRecordCountsWithInvalidAutomationId() {
        // Use a fake ID
        Id fakeId = RI_TestUtility.getFakeId(Communication_Automation__c.SObjectType);
        List<String> automationIds = new List<String>{ fakeId };

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.RecordCountWrapper> result = RI_CommAutomationDashboardHelper.getAutomationRecordCountsForSection(
            automationIds
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty list for invalid ID');
    }

    @IsTest
    static void testGetAutomationSummaryCountsWithNullNextExecutionTime() {
        // Create automation without Next_Execution_Time__c
        Communication_Automation__c autoWithoutNext = new Communication_Automation__c(
            Name = 'No Next Execution',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now(),
            Next_Execution_Time__c = null,
            Is_Active__c = true
        );
        insert autoWithoutNext;

        Test.startTest();
        Map<String, Integer> result = RI_CommAutomationDashboardHelper.getAutomationSummaryCounts();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        // Should handle null Next_Execution_Time__c gracefully
        System.assertEquals(3, result.get('active'), 'Should have 3 active automations');
    }
}
