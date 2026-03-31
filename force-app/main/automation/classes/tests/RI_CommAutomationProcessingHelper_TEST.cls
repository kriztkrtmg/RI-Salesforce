/**
 * @description Comprehensive test class for RI_CommAutomationProcessingHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationProcessingHelper_TEST {
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            RI_TestUtility.createFullAutomationTestData();
        }
    }

    @IsTest
    static void testGetNextExecutionTimeFromJobWithNullAutomation() {
        Test.startTest();

        DateTime result = RI_CommAutomationProcessingHelper.getNextExecutionTimeFromJob(null);

        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for null automation');
    }

    @IsTest
    static void testGetNextExecutionTimeFromJobWithOnceFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Schedule_Frequency__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        automation.Schedule_Frequency__c = 'Once';
        update automation;

        Test.startTest();

        DateTime result = RI_CommAutomationProcessingHelper.getNextExecutionTimeFromJob(automation);

        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for Once frequency');
    }

    @IsTest
    static void testGetNextExecutionTimeFromJobWithOnDemandFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Schedule_Frequency__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        automation.Schedule_Frequency__c = 'On Demand';
        update automation;

        Test.startTest();

        DateTime result = RI_CommAutomationProcessingHelper.getNextExecutionTimeFromJob(automation);

        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for On Demand frequency');
    }

    @IsTest
    static void testGetNextExecutionTimeFromJobWithDailyFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Schedule_Frequency__c
            FROM Communication_Automation__c
            LIMIT 1
        ];
        automation.Schedule_Frequency__c = 'Daily';
        update automation;

        Test.startTest();

        DateTime result = RI_CommAutomationProcessingHelper.getNextExecutionTimeFromJob(automation);

        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when scheduler helper returns null');
    }

    @IsTest
    static void testGetNextExecutionTimeFromJobWithException() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        DateTime result = RI_CommAutomationProcessingHelper.getNextExecutionTimeFromJob(automation);

        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when exception occurs');
    }
}
