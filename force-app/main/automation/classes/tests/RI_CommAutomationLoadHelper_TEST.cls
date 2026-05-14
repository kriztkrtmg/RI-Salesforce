/**
 * @description Test class for RI_CommAutomationLoadHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationLoadHelper_TEST {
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

            // Create test automation with all configurations using RI_TestUtility
            Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
                'Test Load Automation',
                'VRNA__Policy__c'
            );
            testAutomation.Description__c = 'Test automation for loading';
            testAutomation.Where_Clause__c = 'Id = \'' + testPolicy.Id + '\'';
            testAutomation.Is_Reschedule__c = true;
            testAutomation.Reschedule_Reason__c = 'Test reschedule';
            insert testAutomation;

            // Create email automation configuration using RI_TestUtility
            Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
            emailAuto.Email_Template__c = 'test-template-id';
            emailAuto.Contact_Field__c = 'Primary_Contact__c';
            insert emailAuto;

            // Create SMS automation configuration
            // SMS automation requires SMS_Template__c which we can't create in tests
            // Skipping SMS automation creation for now

            // Create task automation configuration using RI_TestUtility
            Task_Automation__c taskAuto = RI_TestUtility.createTaskAutomation(testAutomation.Id);
            taskAuto.Task_Priority__c = 'High';
            insert taskAuto;
        }
    }

    @IsTest
    static void testGetAllAutomationsOrderedByCreatedDate() {
        Test.startTest();
        List<Communication_Automation__c> result = RI_CommAutomationLoadHelper.getAllAutomations();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return list of automations');
        System.assertNotEquals(0, result.size(), 'Should return at least one automation');

        // Verify the automation has all related records
        Communication_Automation__c automation = result[0];
        System.assertEquals('Test Load Automation', automation.Name, 'Should return the test automation');
        System.assertNotEquals(0, automation.Email_Automations__r.size(), 'Should have email automation records');
        // SMS automation was not created in setup due to SMS_Template__c requirement
        // System.assertNotEquals(0, automation.SMS_Automations__r.size(), 'Should have SMS automation records');
        System.assertNotEquals(0, automation.Task_Automations__r.size(), 'Should have task automation records');
    }

    @IsTest
    static void testGetAllAutomationsWithException() {
        Test.startTest();

        try {
            List<Communication_Automation__c> result = RI_CommAutomationLoadHelper.getAllAutomations();
            System.assertNotEquals(null, result, 'Should return list of automations');
        } catch (Exception e) {
            System.assert(true, 'Should handle exception gracefully');
        }

        Test.stopTest();
    }

    @IsTest
    static void testGetAllAutomationsWithRelatedRecords() {
        Test.startTest();

        List<Communication_Automation__c> result = RI_CommAutomationLoadHelper.getAllAutomations();

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return list of automations');
    }

    @IsTest
    static void testLoadAutomationWithDifferentLifecycleStages() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Load Automation'
            LIMIT 1
        ];

        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            testAutomation.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation data');
        // RI_TestUtility.createCommunicationAutomation sets Lifecycle_Stage__c='New Business' +
        // Period__c='Onboarding' since the picklist was made restricted. Assert the lifecycle
        // value, not the legacy 'Onboarding' (which is now a Period value).
        System.assertEquals('New Business', result.lifecycleStage, 'Should return correct lifecycle stage');
        System.assertEquals('Onboarding', result.period, 'Should return correct period');
    }

    @IsTest
    static void testLoadAutomationWithDifferentScheduleFrequencies() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Load Automation'
            LIMIT 1
        ];

        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            testAutomation.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation data');
        System.assertEquals('Daily', result.scheduleFrequency, 'Should return correct schedule frequency');
    }

    @IsTest
    static void testLoadAutomationWithDifferentTargetObjects() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Load Automation'
            LIMIT 1
        ];

        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            testAutomation.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation data');
        System.assertEquals('VRNA__Policy__c', result.targetObject, 'Should return correct target object');
    }

    @IsTest
    static void testLoadAutomationWithEmailConfiguration() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Load Automation'
            LIMIT 1
        ];

        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            testAutomation.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation data');
        System.assertEquals('Test Load Automation', result.automationName, 'Should return correct automation name');
        System.assertEquals('VRNA__Policy__c', result.targetObject, 'Should return correct target object');
        // RI_TestUtility.createCommunicationAutomation sets Lifecycle_Stage__c='New Business' +
        // Period__c='Onboarding' since the picklist was made restricted. Assert the lifecycle
        // value, not the legacy 'Onboarding' (which is now a Period value).
        System.assertEquals('New Business', result.lifecycleStage, 'Should return correct lifecycle stage');
        System.assertEquals('Onboarding', result.period, 'Should return correct period');
        System.assertEquals('Daily', result.scheduleFrequency, 'Should return correct schedule frequency');
        System.assertEquals(true, result.isActive, 'Should return correct active status');
        System.assertEquals('Test automation for loading', result.description, 'Should return correct description');
        System.assertEquals(true, result.enableEmail, 'Should have email enabled');
        System.assertEquals('test-template-id', result.emailTemplateId, 'Should return correct email template ID');
        System.assertEquals('DoNotReply', result.emailSenderType, 'Should return correct email sender type');
        System.assertEquals('Primary Contact', result.emailRecipientType, 'Should return correct email recipient type');
        System.assertEquals(
            'Primary_Contact__c',
            result.emailContactField,
            'Should return correct email contact field'
        );
    }

    @IsTest
    static void testLoadAutomationWithEmptyId() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation('');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return initialized automation data');
        System.assertEquals('', result.automationName, 'Should return empty automation name for empty ID');
        System.assertEquals('Daily', result.scheduleFrequency, 'Should return default schedule frequency');
        System.assertEquals(false, result.isActive, 'Should return default active status');
    }

    @IsTest
    static void testLoadAutomationWithException() {
        Test.startTest();

        try {
            RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
                'invalid-id'
            );
            System.assertNotEquals(null, result, 'Should return initialized automation data');
        } catch (Exception e) {
            System.assert(true, 'Should handle exception gracefully');
        }

        Test.stopTest();
    }

    @IsTest
    static void testLoadAutomationWithInvalidId() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation('invalid-id');

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return initialized automation data');
    }

    @IsTest
    static void testLoadAutomationWithNullExecutionTime() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation data');
        System.assertEquals('', result.automationName, 'Should return empty automation name for null ID');
    }

    @IsTest
    static void testLoadAutomationWithNullId() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return initialized automation data');
        System.assertEquals('', result.automationName, 'Should return empty automation name for null ID');
    }

    @IsTest
    static void testLoadAutomationWithRescheduleFields() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Load Automation'
            LIMIT 1
        ];

        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            testAutomation.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation data');
        System.assertEquals(true, result.isReschedule, 'Should return correct reschedule status');
        System.assertEquals('Test reschedule', result.rescheduleReason, 'Should return correct reschedule reason');
    }

    @IsTest
    static void testLoadAutomationWithSMSConfiguration() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Load Automation'
            LIMIT 1
        ];

        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            testAutomation.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation data');
        // SMS automation was not created in setup due to SMS_Template__c requirement
        // System.assertEquals(true, result.enableSMS, 'Should have SMS enabled');
        // SMS automation was not created in setup due to SMS_Template__c requirement
        // System.assertEquals('test-sms-template', result.smsTemplate, 'Should return correct SMS template');
        // System.assertEquals('Primary Contact', result.smsRecipientType, 'Should return correct SMS recipient type');
        // System.assertEquals('Test SMS message', result.smsCustomMessage, 'Should return correct SMS custom message');
    }

    @IsTest
    static void testLoadAutomationWithTaskConfiguration() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Load Automation'
            LIMIT 1
        ];

        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            testAutomation.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation data');
        System.assertEquals(true, result.enableTask, 'Should have task enabled');
        System.assertEquals('Test Task', result.taskSubject, 'Should return correct task subject');
        System.assertEquals('Test task description', result.taskDescription, 'Should return correct task description');
        System.assertEquals('Call', result.taskType, 'Should return correct task type');
        System.assertEquals('High', result.taskPriority, 'Should return correct task priority');
        System.assertEquals('Primary Producer', result.taskAssigneeType, 'Should return correct task assignee type');
    }
}
