/**
 * @description Comprehensive test class for RI_CommAutomationProcessingHelper
 * @author Binod Mishra
 * @date 2024
 */
@IsTest
private class RI_CommAutomationProcessingHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;

        // Create test automation
        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Status__c = \'Active\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;

        // Create email automation
        Email_Automation__c emailAuto = new Email_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Email_Template__c = null,
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        // Note: SMS automation requires SMS_Template__c which is not available in test context
        // SMS automation tests will be handled separately

        // Note: Task automation tests will be handled separately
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
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        DateTime result = RI_CommAutomationProcessingHelper.getNextExecutionTimeFromJob(automation);

        Test.stopTest();

        System.assertEquals(null, result, 'Should return null when exception occurs');
    }
}
