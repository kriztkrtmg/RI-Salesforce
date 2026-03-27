/**
 * @description Test class for RI_CommAutomationDashboardHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutoDashboardHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test policy using RI_TestUtility
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        testPolicy.Name = 'Test Policy';
        insert testPolicy;

        // Create active daily automation with execution today using RI_TestUtility
        Communication_Automation__c activeDailyToday = RI_TestUtility.createCommunicationAutomation(
            'Active Daily Today',
            'VRNA__Policy__c'
        );
        activeDailyToday.Where_Clause__c = 'Id != null';
        activeDailyToday.Execution_Time__c = DateTime.now();
        activeDailyToday.Next_Execution_Time__c = DateTime.now();
        insert activeDailyToday;

        // Create active weekly automation using RI_TestUtility
        Communication_Automation__c activeWeekly = RI_TestUtility.createCommunicationAutomation(
            'Active Weekly',
            'VRNA__Policy__c'
        );
        activeWeekly.Where_Clause__c = 'Id != null';
        activeWeekly.Schedule_Frequency__c = 'Weekly';
        activeWeekly.Execution_Time__c = DateTime.now().addDays(7);
        activeWeekly.Next_Execution_Time__c = DateTime.now().addDays(7);
        insert activeWeekly;

        // Create inactive automation using RI_TestUtility
        Communication_Automation__c inactive = RI_TestUtility.createCommunicationAutomation(
            'Inactive Automation',
            'VRNA__Policy__c'
        );
        inactive.Where_Clause__c = 'Id != null';
        inactive.Execution_Time__c = DateTime.now().addDays(1);
        inactive.Is_Active__c = false;
        insert inactive;

        // Create immediate automation (should be excluded) using RI_TestUtility
        Communication_Automation__c immediate = RI_TestUtility.createCommunicationAutomation(
            'Immediate Automation',
            'VRNA__Policy__c'
        );
        immediate.Where_Clause__c = 'Id != null';
        immediate.Schedule_Frequency__c = 'Immediate';
        immediate.Execution_Time__c = DateTime.now();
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
        delete [SELECT Id, Job_Id__c FROM Communication_Automation__c];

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
        // Create automation with future execution date (not today) using RI_TestUtility
        Communication_Automation__c futureAuto = RI_TestUtility.createCommunicationAutomation(
            'Future Automation',
            'VRNA__Policy__c'
        );
        futureAuto.Where_Clause__c = 'Id != null';
        futureAuto.Execution_Time__c = DateTime.now().addDays(5);
        futureAuto.Next_Execution_Time__c = DateTime.now().addDays(5);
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
        // Create automation without Next_Execution_Time__c using RI_TestUtility
        Communication_Automation__c autoWithoutNext = RI_TestUtility.createCommunicationAutomation(
            'No Next Execution',
            'VRNA__Policy__c'
        );
        autoWithoutNext.Where_Clause__c = 'Id != null';
        autoWithoutNext.Execution_Time__c = DateTime.now();
        autoWithoutNext.Next_Execution_Time__c = null;
        insert autoWithoutNext;

        Test.startTest();
        Map<String, Integer> result = RI_CommAutomationDashboardHelper.getAutomationSummaryCounts();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        // Should handle null Next_Execution_Time__c gracefully
        System.assertEquals(3, result.get('active'), 'Should have 3 active automations');
    }

    // ===== Tests for getAutomationTargetDates =====

    @IsTest
    static void testGetAutomationTargetDatesWithValidIds() {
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
        Map<String, List<String>> result = RI_CommAutomationDashboardHelper.getAutomationTargetDates(automationIds);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(automationIds.size(), result.size(), 'Should return dates for each automation');
    }

    @IsTest
    static void testGetAutomationTargetDatesWithNullIds() {
        Test.startTest();
        Map<String, List<String>> result = RI_CommAutomationDashboardHelper.getAutomationTargetDates(null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty map for null IDs');
    }

    @IsTest
    static void testGetAutomationTargetDatesWithEmptyIds() {
        Test.startTest();
        Map<String, List<String>> result = RI_CommAutomationDashboardHelper.getAutomationTargetDates(
            new List<String>()
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty map for empty IDs');
    }

    @IsTest
    static void testGetAutomationTargetDatesWithDateExpression() {
        Communication_Automation__c dateAuto = RI_TestUtility.createCommunicationAutomation(
            'Date Expression Auto',
            'VRNA__Policy__c'
        );
        dateAuto.Where_Clause__c = 'VRNA__Expiration_Date__c = TODAY_PLUS_30';
        insert dateAuto;

        Test.startTest();
        Map<String, List<String>> result = RI_CommAutomationDashboardHelper.getAutomationTargetDates(
            new List<String>{ dateAuto.Id }
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.containsKey(dateAuto.Id), 'Should contain the automation ID');
        System.assert(!result.get(dateAuto.Id).isEmpty(), 'Should return at least one date');
    }

    @IsTest
    static void testGetAutomationTargetDatesWithNoDateExpression() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Active Daily Today'
            LIMIT 1
        ];

        Test.startTest();
        Map<String, List<String>> result = RI_CommAutomationDashboardHelper.getAutomationTargetDates(
            new List<String>{ automation.Id }
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        String expectedDate = RI_CommunicationAutomationDateUtils.formatDateToISO(Date.today());
        System.assertEquals(expectedDate, result.get(automation.Id)[0], 'Should default to today');
    }

    @IsTest
    static void testGetAutomationTargetDatesWithInvalidId() {
        Id fakeId = RI_TestUtility.getFakeId(Communication_Automation__c.SObjectType);

        Test.startTest();
        Map<String, List<String>> result = RI_CommAutomationDashboardHelper.getAutomationTargetDates(
            new List<String>{ fakeId }
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty map for invalid ID');
    }
}
