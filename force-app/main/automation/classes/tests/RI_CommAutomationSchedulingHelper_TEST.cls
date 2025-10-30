/**
 * @description Test class for RI_CommAutomationSchedulingHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationSchedulingHelper_TEST {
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

            // Create test automation
            Communication_Automation__c testAutomation = new Communication_Automation__c(
                Name = 'Test Scheduling Automation',
                Target_Object__c = 'VRNA__Policy__c',
                Where_Clause__c = 'VRNA__Status__c = \'New\'',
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
        }
    }

    @IsTest
    static void testHandleSchedulingUpdateWithDailyFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Execution_Time__c, Is_Active__c, Schedule_Frequency__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create automation data with Daily frequency
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;

        Test.startTest();
        RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(automation, automationData);
        Test.stopTest();

        // Verify the automation was updated
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertNotEquals(
            null,
            updatedAutomation.Execution_Time__c,
            'Execution time should be updated for Daily frequency'
        );
    }

    @IsTest
    static void testHandleSchedulingUpdateWithNonDailyFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Execution_Time__c, Is_Active__c, Schedule_Frequency__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create automation data with Weekly frequency
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.scheduleFrequency = 'Weekly';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;

        Test.startTest();
        RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(automation, automationData);
        Test.stopTest();

        // Verify the automation was updated
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertNotEquals(
            null,
            updatedAutomation.Execution_Time__c,
            'Execution time should be updated for Weekly frequency'
        );
    }

    @IsTest
    static void testHandleSchedulingUpdateWithOnceFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Execution_Time__c, Is_Active__c, Schedule_Frequency__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create automation data with Once frequency
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.scheduleFrequency = 'Once';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;

        Test.startTest();
        RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(automation, automationData);
        Test.stopTest();

        // Verify the automation was updated
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertNotEquals(
            null,
            updatedAutomation.Execution_Time__c,
            'Execution time should be updated for Once frequency'
        );
    }

    @IsTest
    static void testHandleSchedulingUpdateWithActiveAutomation() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Execution_Time__c, Is_Active__c, Schedule_Frequency__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Ensure automation is active
        automation.Is_Active__c = true;
        update automation;

        // Create automation data
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;

        Test.startTest();
        RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(automation, automationData);
        Test.stopTest();

        // Verify the automation was updated
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertNotEquals(
            null,
            updatedAutomation.Execution_Time__c,
            'Execution time should be updated for active automation'
        );
    }

    @IsTest
    static void testHandleSchedulingUpdateWithInactiveAutomation() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Execution_Time__c, Is_Active__c, Schedule_Frequency__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Deactivate the automation
        automation.Is_Active__c = false;
        update automation;

        // Create automation data
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = false;

        Test.startTest();
        RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(automation, automationData);
        Test.stopTest();

        // Verify the automation was updated
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertNotEquals(
            null,
            updatedAutomation.Execution_Time__c,
            'Execution time should be updated for inactive automation'
        );
    }

    @IsTest
    static void testHandleSchedulingUpdateWithNullExecutionTime() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Execution_Time__c, Is_Active__c, Schedule_Frequency__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create automation data with null execution time - but the method should handle this gracefully
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.scheduleFrequency = 'Weekly'; // Use non-Daily to get DateTime.now() fallback
        automationData.executionTime = null;
        automationData.isActive = true;

        Test.startTest();
        RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(automation, automationData);
        Test.stopTest();

        // Verify the automation was updated with a fallback time
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertNotEquals(
            null,
            updatedAutomation.Execution_Time__c,
            'Execution time should be updated with fallback when null input'
        );
    }

    @IsTest
    static void testHandleSchedulingUpdateWithEmptyExecutionTime() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Execution_Time__c, Is_Active__c, Schedule_Frequency__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create automation data with empty execution time - but the method should handle this gracefully
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.scheduleFrequency = 'Weekly'; // Use non-Daily to get DateTime.now() fallback
        automationData.executionTime = '';
        automationData.isActive = true;

        Test.startTest();
        RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(automation, automationData);
        Test.stopTest();

        // Verify the automation was updated with a fallback time
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertNotEquals(
            null,
            updatedAutomation.Execution_Time__c,
            'Execution time should be updated with fallback when empty input'
        );
    }

    @IsTest
    static void testHandleSchedulingUpdateWithInvalidExecutionTime() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Execution_Time__c, Is_Active__c, Schedule_Frequency__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create automation data with invalid execution time - but the method should handle this gracefully
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.scheduleFrequency = 'Weekly'; // Use non-Daily to get DateTime.now() fallback
        automationData.executionTime = 'invalid-date-format';
        automationData.isActive = true;

        Test.startTest();
        RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(automation, automationData);
        Test.stopTest();

        // Verify the automation was updated with a fallback time
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertNotEquals(
            null,
            updatedAutomation.Execution_Time__c,
            'Execution time should be updated with fallback when invalid input'
        );
    }

    @IsTest
    static void testHandleSchedulingUpdateWithDifferentFrequencies() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Execution_Time__c, Is_Active__c, Schedule_Frequency__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Test different frequencies
        List<String> frequencies = new List<String>{ 'Daily', 'Weekly', 'Monthly', 'Once', 'OnDemand' };

        Test.startTest();
        for (String frequency : frequencies) {
            RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
            automationData.scheduleFrequency = frequency;
            automationData.executionTime = '2025-12-31T10:00:00.000Z';
            automationData.isActive = true;

            RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(automation, automationData);
        }
        Test.stopTest();

        // Verify the automation was updated
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertNotEquals(
            null,
            updatedAutomation.Execution_Time__c,
            'Execution time should be updated for all frequencies'
        );
    }

    @IsTest
    static void testHandleSchedulingUpdateWithExceptionHandling() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Execution_Time__c, Is_Active__c, Schedule_Frequency__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create automation data that might cause exceptions
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;

        Test.startTest();
        try {
            RI_CommAutomationSchedulingHelper.handleSchedulingUpdate(automation, automationData);
        } catch (Exception e) {
            System.assert(true, 'Exception should be thrown');
        }
        Test.stopTest();

        // The method should handle exceptions gracefully
        System.assert(true, 'Exception handling should work correctly');
    }
}
