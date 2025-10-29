/**
 * @description Test class for RI_CommAutomationSkippedHelper
 * @author Renegade
 * @date 2025
 */
@IsTest
private class RI_CommAutoSkippedHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(Name = 'Test Policy', VRNA__Account__c = testAccount.Id);
        insert testPolicy;

        // Create test automation
        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'Test Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now(),
            Is_Active__c = true
        );
        insert automation;

        // Create skipped automation records with different dates
        List<Skipped_Automation__c> skippedRecords = new List<Skipped_Automation__c>();

        // Record from 3 days ago
        skippedRecords.add(
            new Skipped_Automation__c(
                Communication_Automation__c = automation.Id,
                Target_Record_ID__c = testPolicy.Id,
                Target_Record_Type__c = 'VRNA__Policy__c',
                Skipped_Date__c = Date.today().addDays(-3),
                Next_Execution_Date__c = Date.today(),
                Active__c = true
            )
        );

        // Record from today
        skippedRecords.add(
            new Skipped_Automation__c(
                Communication_Automation__c = automation.Id,
                Target_Record_ID__c = testPolicy.Id,
                Target_Record_Type__c = 'VRNA__Policy__c',
                Skipped_Date__c = Date.today(),
                Next_Execution_Date__c = Date.today().addDays(1),
                Active__c = true
            )
        );

        // Record from 1 day in future (for date range testing)
        skippedRecords.add(
            new Skipped_Automation__c(
                Communication_Automation__c = automation.Id,
                Target_Record_ID__c = testPolicy.Id,
                Target_Record_Type__c = 'VRNA__Policy__c',
                Skipped_Date__c = Date.today().addDays(1),
                Next_Execution_Date__c = Date.today().addDays(2),
                Active__c = true
            )
        );

        insert skippedRecords;
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithoutDateFilter() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            automation.Id,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(3, result.size(), 'Should return all 3 skipped records');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithStartDate() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        String startDate = String.valueOf(Date.today().addDays(-1));

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            automation.Id,
            startDate,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() >= 2, 'Should return records from yesterday onwards');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithEndDate() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        String endDate = String.valueOf(Date.today());

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            automation.Id,
            null,
            endDate
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() >= 2, 'Should return records up to today');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithDateRange() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        String startDate = String.valueOf(Date.today().addDays(-5));
        String endDate = String.valueOf(Date.today());

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            automation.Id,
            startDate,
            endDate
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() >= 2, 'Should return records within date range');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithBlankAutomationId() {
        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            '',
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty list for blank automation ID');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithNullAutomationId() {
        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty list for null automation ID');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithInvalidAutomationId() {
        Id fakeId = RI_TestUtility.getFakeId(Communication_Automation__c.SObjectType);

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            fakeId,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty list for non-existent automation');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithInvalidDateFormat() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        String invalidDate = 'not-a-date';

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            automation.Id,
            invalidDate,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        // Should handle invalid date gracefully and return all records
        System.assertEquals(3, result.size(), 'Should ignore invalid date and return all records');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithBothInvalidDates() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        String invalidStartDate = 'invalid-start';
        String invalidEndDate = 'invalid-end';

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            automation.Id,
            invalidStartDate,
            invalidEndDate
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        // Should handle invalid dates gracefully
        System.assertEquals(3, result.size(), 'Should ignore invalid dates and return all records');
    }

    @IsTest
    static void testParseDateWithValidDate() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        String validDate = '2025-01-15';

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            automation.Id,
            validDate,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        // Should parse the date correctly and filter records
    }

    @IsTest
    static void testParseDateWithBlankString() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            automation.Id,
            '',
            ''
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(3, result.size(), 'Should return all records when dates are blank');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsOrdering() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            automation.Id,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should have results');

        // Results should be ordered by Skipped_Date__c DESC
        // First result should be the most recent
        if (result.size() >= 2) {
            System.assert(
                result[0].skippedDate >= result[1].skippedDate,
                'Results should be ordered by skipped date descending'
            );
        }
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithSpecificDateRange() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Query only today's records
        String todayStr = String.valueOf(Date.today());

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationSkippedHelper.getSkippedAutomationRecords(
            automation.Id,
            todayStr,
            todayStr
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should return only today\'s record');
    }
}
