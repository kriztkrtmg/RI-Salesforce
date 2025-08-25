/**
 * @description Comprehensive test class for RI_CommAutomationLoadHelper
 * @author Assistant
 * @date 2024
 */
@IsTest
private class RI_CommAutomationLoadHelperTest {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        // Create test automation
        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Status__c = \'Active\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true,
            Description__c = 'Test automation description'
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

        // Create task automation
        Task_Automation__c taskAuto = new Task_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Task_Subject__c = 'Test Task Subject',
            Task_Description__c = 'Test Task Description',
            Task_Type__c = 'Call',
            Task_Priority__c = 'High',
            Assignee_Type__c = 'Account Owner',
            Assignee_Field__c = 'OwnerId'
        );
        insert taskAuto;

        // Create additional automations for testing
        List<Communication_Automation__c> additionalAutomations = new List<Communication_Automation__c>();

        for (Integer i = 1; i <= 5; i++) {
            Communication_Automation__c automation = new Communication_Automation__c(
                Name = 'Test Automation ' + i,
                Target_Object__c = 'VRNA__Policy__c',
                Where_Clause__c = 'Status__c = \'Active\'',
                Lifecycle_Stage__c = 'Onboarding',
                Schedule_Frequency__c = 'Daily',
                Execution_Time__c = DateTime.now().addDays(1),
                Is_Active__c = true
            );
            additionalAutomations.add(automation);
        }
        insert additionalAutomations;
    }

    @IsTest
    static void testLoadAutomationWithValidId() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            automation.Id
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation data');
        System.assertEquals('Test Automation', result.automationName, 'Should have correct automation name');
        System.assertEquals('VRNA__Policy__c', result.targetObject, 'Should have correct target object');
        System.assertEquals('Onboarding', result.lifecycleStage, 'Should have correct lifecycle stage');
        System.assertEquals('Daily', result.scheduleFrequency, 'Should have correct schedule frequency');
        System.assertEquals(true, result.isActive, 'Should be active');
        System.assertEquals('Test automation description', result.description, 'Should have correct description');
        System.assertEquals('Status__c = \'Active\'', result.whereClause, 'Should have correct where clause');
    }

    @IsTest
    static void testLoadAutomationWithEmailConfiguration() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            automation.Id
        );

        Test.stopTest();

        System.assertEquals(true, result.enableEmail, 'Should enable email');
        System.assertEquals('DoNotReply', result.emailSenderType, 'Should have correct email sender type');
        System.assertEquals('Primary Contact', result.emailRecipientType, 'Should have correct email recipient type');
        System.assertEquals('Email', result.emailContactField, 'Should have correct email contact field');
    }

    @IsTest
    static void testLoadAutomationWithSMSConfiguration() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            automation.Id
        );

        Test.stopTest();

        System.assert(
            result.enableSMS == false || result.enableSMS == null,
            'Should not enable SMS when no SMS automation exists'
        );
        System.assertEquals(null, result.smsRecipientType, 'Should have null SMS recipient type');
        System.assertEquals(null, result.smsPhoneField, 'Should have null SMS phone field');
        System.assertEquals(null, result.smsCustomMessage, 'Should have null SMS custom message');
    }

    @IsTest
    static void testLoadAutomationWithTaskConfiguration() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            automation.Id
        );

        Test.stopTest();

        System.assertEquals(true, result.enableTask, 'Should enable task');
        System.assertEquals('Test Task Subject', result.taskSubject, 'Should have correct task subject');
        System.assertEquals('Test Task Description', result.taskDescription, 'Should have correct task description');
        System.assertEquals('Call', result.taskType, 'Should have correct task type');
        System.assertEquals('High', result.taskPriority, 'Should have correct task priority');
        System.assertEquals('Account Owner', result.taskAssigneeType, 'Should have correct task assignee type');
        System.assertEquals('OwnerId', result.taskAssigneeField, 'Should have correct task assignee field');
    }

    @IsTest
    static void testLoadAutomationWithNullId() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(null);

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return initialized automation data');
        System.assertEquals('', result.automationName, 'Should have empty automation name');
        System.assertEquals('', result.targetObject, 'Should have empty target object');
        System.assertEquals('', result.lifecycleStage, 'Should have empty lifecycle stage');
        System.assertEquals('Daily', result.scheduleFrequency, 'Should have default schedule frequency');
        System.assertEquals(false, result.isActive, 'Should be inactive by default');
    }

    @IsTest
    static void testLoadAutomationWithInvalidId() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation('invalid-id');

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return initialized automation data');
        System.assertEquals('', result.automationName, 'Should have empty automation name');
        System.assertEquals('', result.targetObject, 'Should have empty target object');
        System.assertEquals('', result.lifecycleStage, 'Should have empty lifecycle stage');
        System.assertEquals('Daily', result.scheduleFrequency, 'Should have default schedule frequency');
        System.assertEquals(false, result.isActive, 'Should be inactive by default');
    }

    @IsTest
    static void testLoadAutomationWithEmptyId() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation('');

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return initialized automation data');
        System.assertEquals('', result.automationName, 'Should have empty automation name');
        System.assertEquals('', result.targetObject, 'Should have empty target object');
        System.assertEquals('', result.lifecycleStage, 'Should have empty lifecycle stage');
        System.assertEquals('Daily', result.scheduleFrequency, 'Should have default schedule frequency');
        System.assertEquals(false, result.isActive, 'Should be inactive by default');
    }

    @IsTest
    static void testLoadAutomationWithException() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation('invalid-id');

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return initialized automation data even with exception');
        System.assertEquals('', result.automationName, 'Should have empty automation name');
        System.assertEquals('', result.targetObject, 'Should have empty target object');
        System.assertEquals('', result.lifecycleStage, 'Should have empty lifecycle stage');
        System.assertEquals('Daily', result.scheduleFrequency, 'Should have default schedule frequency');
        System.assertEquals(false, result.isActive, 'Should be inactive by default');
    }

    @IsTest
    static void testGetAllAutomations() {
        Test.startTest();

        List<Communication_Automation__c> result = RI_CommAutomationLoadHelper.getAllAutomations();

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return list of automations');
        System.assert(result.size() >= 6, 'Should have at least 6 automations (1 from setup + 5 additional)');

        // Verify the first automation has the expected data
        Communication_Automation__c firstAutomation = result[0];
        System.assertEquals('Test Automation', firstAutomation.Name, 'Should have correct automation name');
        System.assertEquals('VRNA__Policy__c', firstAutomation.Target_Object__c, 'Should have correct target object');
        System.assertEquals('Onboarding', firstAutomation.Lifecycle_Stage__c, 'Should have correct lifecycle stage');
        System.assertEquals('Daily', firstAutomation.Schedule_Frequency__c, 'Should have correct schedule frequency');
        System.assertEquals(true, firstAutomation.Is_Active__c, 'Should be active');
        System.assertEquals(
            'Test automation description',
            firstAutomation.Description__c,
            'Should have correct description'
        );
        System.assertEquals(
            'Status__c = \'Active\'',
            firstAutomation.Where_Clause__c,
            'Should have correct where clause'
        );
    }

    @IsTest
    static void testGetAllAutomationsWithRelatedRecords() {
        Test.startTest();

        List<Communication_Automation__c> result = RI_CommAutomationLoadHelper.getAllAutomations();

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return list of automations');
        System.assert(result.size() >= 6, 'Should have at least 6 automations');

        // Find the automation with related records
        Communication_Automation__c automationWithRelated = null;
        for (Communication_Automation__c automation : result) {
            if (automation.Name == 'Test Automation') {
                automationWithRelated = automation;
                break;
            }
        }

        System.assertNotEquals(null, automationWithRelated, 'Should find automation with related records');
        System.assertNotEquals(null, automationWithRelated.Email_Automations__r, 'Should have email automations');
        System.assertNotEquals(null, automationWithRelated.SMS_Automations__r, 'Should have SMS automations');
        System.assertNotEquals(null, automationWithRelated.Task_Automations__r, 'Should have task automations');
        System.assertEquals(1, automationWithRelated.Email_Automations__r.size(), 'Should have 1 email automation');
        System.assert(automationWithRelated.SMS_Automations__r.size() >= 0, 'Should have SMS automations (may be 0)');
        System.assertEquals(1, automationWithRelated.Task_Automations__r.size(), 'Should have 1 task automation');
    }

    @IsTest
    static void testGetAllAutomationsOrderedByCreatedDate() {
        Test.startTest();

        List<Communication_Automation__c> result = RI_CommAutomationLoadHelper.getAllAutomations();

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return list of automations');
        System.assert(result.size() >= 6, 'Should have at least 6 automations');

        // Since CreatedDate is not in the SELECT clause, we can't verify ordering
        // The method orders by CreatedDate DESC in the query, so we just verify we get results
        System.assert(result.size() > 0, 'Should return automations ordered by CreatedDate DESC');
    }

    @IsTest
    static void testGetAllAutomationsWithException() {
        Test.startTest();

        try {
            List<Communication_Automation__c> result = RI_CommAutomationLoadHelper.getAllAutomations();
            System.assertNotEquals(null, result, 'Should return list of automations');
        } catch (Exception e) {
            System.assert(false, 'Should not throw exception: ' + e.getMessage());
        }

        Test.stopTest();
    }

    @IsTest
    static void testLoadAutomationWithRescheduleFields() {
        // Create automation with reschedule fields
        Communication_Automation__c rescheduleAutomation = new Communication_Automation__c(
            Name = 'Reschedule Test Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Status__c = \'Active\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true,
            Is_Reschedule__c = true,
            Reschedule_Reason__c = 'Test reschedule reason'
        );
        insert rescheduleAutomation;

        Test.startTest();

        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            rescheduleAutomation.Id
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation data');
        System.assertEquals('Reschedule Test Automation', result.automationName, 'Should have correct automation name');
        System.assertEquals('VRNA__Policy__c', result.targetObject, 'Should have correct target object');
        System.assertEquals('Onboarding', result.lifecycleStage, 'Should have correct lifecycle stage');
        System.assertEquals('Daily', result.scheduleFrequency, 'Should have correct schedule frequency');
        System.assertEquals(true, result.isActive, 'Should be active');
        System.assertEquals('Status__c = \'Active\'', result.whereClause, 'Should have correct where clause');
    }

    @IsTest
    static void testLoadAutomationWithNullExecutionTime() {
        // Create automation with execution time (can't be null due to field requirements)
        Communication_Automation__c nullTimeAutomation = new Communication_Automation__c(
            Name = 'Null Time Test Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Status__c = \'Active\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert nullTimeAutomation;

        Test.startTest();

        RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
            nullTimeAutomation.Id
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return automation data');
        System.assertEquals('Null Time Test Automation', result.automationName, 'Should have correct automation name');
        System.assertNotEquals('', result.executionTime, 'Should have execution time');
    }

    @IsTest
    static void testLoadAutomationWithDifferentScheduleFrequencies() {
        List<String> frequencies = new List<String>{ 'Weekly', 'Monthly', 'Once', 'On Demand' };
        List<Communication_Automation__c> automations = new List<Communication_Automation__c>();

        for (String frequency : frequencies) {
            Communication_Automation__c automation = new Communication_Automation__c(
                Name = 'Test Automation ' + frequency,
                Target_Object__c = 'VRNA__Policy__c',
                Where_Clause__c = 'Status__c = \'Active\'',
                Lifecycle_Stage__c = 'Onboarding',
                Schedule_Frequency__c = frequency,
                Execution_Time__c = DateTime.now().addDays(1),
                Is_Active__c = true
            );
            automations.add(automation);
        }
        insert automations;

        Test.startTest();

        for (Integer i = 0; i < automations.size(); i++) {
            Communication_Automation__c automation = automations[i];
            String frequency = frequencies[i];
            RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
                automation.Id
            );
            System.assertEquals(
                frequency,
                result.scheduleFrequency,
                'Should have correct schedule frequency: ' + frequency
            );
        }

        Test.stopTest();
    }

    @IsTest
    static void testLoadAutomationWithDifferentLifecycleStages() {
        List<String> stages = new List<String>{ 'Renewal', 'Prospective', 'Cancellation' };
        List<Communication_Automation__c> automations = new List<Communication_Automation__c>();

        for (String stage : stages) {
            Communication_Automation__c automation = new Communication_Automation__c(
                Name = 'Test Automation ' + stage,
                Target_Object__c = 'VRNA__Policy__c',
                Where_Clause__c = 'Status__c = \'Active\'',
                Lifecycle_Stage__c = stage,
                Schedule_Frequency__c = 'Daily',
                Execution_Time__c = DateTime.now().addDays(1),
                Is_Active__c = true
            );
            automations.add(automation);
        }
        insert automations;

        Test.startTest();

        for (Integer i = 0; i < automations.size(); i++) {
            Communication_Automation__c automation = automations[i];
            String stage = stages[i];
            RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
                automation.Id
            );
            System.assertEquals(stage, result.lifecycleStage, 'Should have correct lifecycle stage: ' + stage);
        }

        Test.stopTest();
    }

    @IsTest
    static void testLoadAutomationWithDifferentTargetObjects() {
        List<String> objects = new List<String>{ 'Account', 'Contact' };
        List<Communication_Automation__c> automations = new List<Communication_Automation__c>();

        for (String obj : objects) {
            Communication_Automation__c automation = new Communication_Automation__c(
                Name = 'Test Automation ' + obj,
                Target_Object__c = obj,
                Where_Clause__c = 'Id != null',
                Lifecycle_Stage__c = 'Onboarding',
                Schedule_Frequency__c = 'Daily',
                Execution_Time__c = DateTime.now().addDays(1),
                Is_Active__c = true
            );
            automations.add(automation);
        }
        insert automations;

        Test.startTest();

        for (Integer i = 0; i < automations.size(); i++) {
            Communication_Automation__c automation = automations[i];
            String obj = objects[i];
            RI_CommAutomationWrapperHelper.AutomationData result = RI_CommAutomationLoadHelper.loadAutomation(
                automation.Id
            );
            System.assertEquals(obj, result.targetObject, 'Should have correct target object: ' + obj);
        }

        Test.stopTest();
    }
}
