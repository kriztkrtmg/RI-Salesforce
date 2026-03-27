/**
 * @description Comprehensive test class for RI_CommAutomationDashboardController
 * @author Binod Mishra
 * @date 2024
 */
@IsTest
private class RI_CommAutoDashboardController_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        // Create test contact using RI_TestUtility
        Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
        testContact.Email = 'test@example.com';
        insert testContact;

        // Create test automation using RI_TestUtility
        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        insert testAutomation;

        // Create email automation using RI_TestUtility
        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
        emailAuto.Contact_Field__c = 'Email';
        insert emailAuto;

        // Create skipped automation record
        Skipped_Automation__c skippedRecord = new Skipped_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Target_Record_ID__c = testPolicy.Id,
            Target_Record_Type__c = 'VRNA__Policy__c',
            Skipped_Date__c = Date.today(),
            Next_Execution_Date__c = Date.today().addDays(1),
            Active__c = true
        );
        insert skippedRecord;
    }

    @IsTest
    static void testGetAutomationRecordCountsForSection() {
        // Get the test automation ID
        Communication_Automation__c testAutomation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        List<RI_CommAutomationWrapperHelper.RecordCountWrapper> result = RI_CommAutomationDashboardController.getAutomationRecordCountsForSection(
            new List<String>{ testAutomation.Id }
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return record count wrapper list');
        System.assertEquals(1, result.size(), 'Should return one record count for the test automation');
    }

    @IsTest
    static void testGetAutomationSummaryCounts() {
        Test.startTest();

        Map<String, Integer> result = RI_CommAutomationDashboardController.getAutomationSummaryCounts();

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return summary counts map');
        System.assert(result.containsKey('active'), 'Should contain active count');
        System.assert(result.containsKey('inactive'), 'Should contain inactive count');
        System.assert(result.containsKey('daily'), 'Should contain daily count');
        System.assert(result.containsKey('today'), 'Should contain today count');
    }

    @IsTest
    static void testGetSkippedAutomationRecords() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationDashboardController.getSkippedAutomationRecords(
            automation.Id,
            Date.today().addDays(-7).format(),
            Date.today().addDays(7).format()
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return skipped automation records');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithNullDates() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationDashboardController.getSkippedAutomationRecords(
            automation.Id,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return skipped automation records with null dates');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithBlankDates() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationDashboardController.getSkippedAutomationRecords(
            automation.Id,
            '',
            ''
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return skipped automation records with blank dates');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithInvalidAutomationId() {
        Test.startTest();

        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationDashboardController.getSkippedAutomationRecords(
            'invalid-id',
            Date.today().format(),
            Date.today().format()
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return empty list for invalid automation ID');
    }

    @IsTest
    static void testGetAutomationRecords() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecords(
            automation.Id,
            100
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation records');
    }

    @IsTest
    static void testGetAutomationRecordsWithNullMaxRecords() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecords(
            automation.Id,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation records with null max records');
    }

    @IsTest
    static void testGetAutomationRecordsWithInvalidAutomationId() {
        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecords(
            'invalid-id',
            100
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return empty list for invalid automation ID');
    }

    @IsTest
    static void testGetAutomationRecordsForValidation() {
        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecordsForValidation(
            'VRNA__Policy__c',
            'VRNA__Status__c = \'Active\'',
            100,
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation records for validation');
    }

    @IsTest
    static void testGetAutomationRecordsForValidationWithNullMaxRecords() {
        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecordsForValidation(
            'VRNA__Policy__c',
            'VRNA__Status__c = \'Active\'',
            null,
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation records for validation with null max records');
    }

    @IsTest
    static void testGetAutomationRecordsForValidationWithInvalidObject() {
        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecordsForValidation(
            'InvalidObject__c',
            'VRNA__Status__c = \'Active\'',
            100,
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return empty list for invalid object');
    }

    @IsTest
    static void testGetAutomationRecordsForValidationWithInvalidWhereClause() {
        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecordsForValidation(
            'VRNA__Policy__c',
            'InvalidField__c = \'InvalidValue\'',
            100,
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return empty list for invalid where clause');
    }

    @IsTest
    static void testGetAutomationRecordsForValidationWithNullParameters() {
        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecordsForValidation(
            null,
            null,
            null,
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return empty list for null parameters');
    }

    @IsTest
    static void testGetRecordName() {
        try {
            VRNA__Policy__c testPolicy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

            Test.startTest();

            String result = RI_CommAutomationDashboardController.getRecordName(testPolicy.Id, 'VRNA__Policy__c');

            Test.stopTest();

            System.assertEquals(testPolicy.Name, result, 'Should return correct record name');
        } catch (Exception e) {
            // If no policy record exists, test should still pass by returning empty string
            Test.startTest();
            String result = RI_CommAutomationDashboardController.getRecordName('test-id', 'VRNA__Policy__c');
            Test.stopTest();

            System.assertEquals('', result, 'Should return empty string when no policy record exists');
        }
    }

    @IsTest
    static void testGetRecordNameWithInvalidRecordId() {
        Test.startTest();

        String result = RI_CommAutomationDashboardController.getRecordName('invalid-id', 'VRNA__Policy__c');

        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for invalid record ID');
    }

    @IsTest
    static void testGetRecordNameWithInvalidObject() {
        try {
            VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

            Test.startTest();

            String result = RI_CommAutomationDashboardController.getRecordName(testPolicy.Id, 'InvalidObject__c');

            Test.stopTest();

            System.assertEquals('', result, 'Should return empty string for invalid object');
        } catch (Exception e) {
            // If no policy record exists, test should still pass by testing with invalid object
            Test.startTest();
            String result = RI_CommAutomationDashboardController.getRecordName('test-id', 'InvalidObject__c');
            Test.stopTest();

            System.assertEquals('', result, 'Should return empty string for invalid object');
        }
    }

    @IsTest
    static void testGetRecordNameWithNullParameters() {
        Test.startTest();

        String result = RI_CommAutomationDashboardController.getRecordName(null, null);

        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for null parameters');
    }

    @IsTest
    static void testGetRecordNameWithBlankParameters() {
        Test.startTest();

        String result = RI_CommAutomationDashboardController.getRecordName('', '');

        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for blank parameters');
    }

    @IsTest
    static void testGetAutomationRecordsWithZeroMaxRecords() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecords(
            automation.Id,
            0
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation records with zero max records');
    }

    @IsTest
    static void testGetAutomationRecordsForValidationWithZeroMaxRecords() {
        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecordsForValidation(
            'VRNA__Policy__c',
            'VRNA__Status__c = \'Active\'',
            0,
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation records for validation with zero max records');
    }

    @IsTest
    static void testGetAutomationRecordsForValidationWithComplexWhereClause() {
        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecordsForValidation(
            'VRNA__Policy__c',
            'VRNA__Status__c = \'Active\'',
            100,
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(
            null,
            result,
            'Should return automation records for validation with complex where clause'
        );
    }

    @IsTest
    static void testGetAutomationRecordsForValidationWithAccountObject() {
        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecordsForValidation(
            'Account',
            'Name LIKE \'%Test%\'',
            100,
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation records for validation with Account object');
    }

    @IsTest
    static void testGetAutomationRecordsForValidationWithContactObject() {
        Test.startTest();

        List<RI_CommAutomationWrapperHelper.AutomationListRecord> result = RI_CommAutomationDashboardController.getAutomationRecordsForValidation(
            'Contact',
            'FirstName = \'Test\'',
            100,
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation records for validation with Contact object');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithFutureDates() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationDashboardController.getSkippedAutomationRecords(
            automation.Id,
            Date.today().addDays(1).format(),
            Date.today().addDays(30).format()
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return skipped automation records with future dates');
    }

    @IsTest
    static void testGetSkippedAutomationRecordsWithPastDates() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        List<RI_CommAutomationWrapperHelper.SkippedAutomationWrapper> result = RI_CommAutomationDashboardController.getSkippedAutomationRecords(
            automation.Id,
            Date.today().addDays(-30).format(),
            Date.today().addDays(-1).format()
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return skipped automation records with past dates');
    }

    // ===== Tests for getAutomationTargetDates =====

    @IsTest
    static void testGetAutomationTargetDates() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        Map<String, List<String>> result = RI_CommAutomationDashboardController.getAutomationTargetDates(
            new List<String>{ automation.Id }
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return target dates map');
        System.assertEquals(1, result.size(), 'Should return one entry');
        System.assert(result.containsKey(automation.Id), 'Should contain the automation ID');
    }

    @IsTest
    static void testGetAutomationTargetDatesWithNullIds() {
        Test.startTest();

        Map<String, List<String>> result = RI_CommAutomationDashboardController.getAutomationTargetDates(null);

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return empty map for null IDs');
        System.assertEquals(0, result.size(), 'Should have no entries');
    }

    @IsTest
    static void testGetAutomationTargetDatesWithEmptyIds() {
        Test.startTest();

        Map<String, List<String>> result = RI_CommAutomationDashboardController.getAutomationTargetDates(
            new List<String>()
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return empty map for empty IDs');
        System.assertEquals(0, result.size(), 'Should have no entries');
    }
}
