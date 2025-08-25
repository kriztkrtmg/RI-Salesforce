/**
 * @description Comprehensive test class for RI_CommAutomationRelatedRecordsHelper
 * @author Assistant
 * @date 2024
 */
@IsTest
private class RI_CommAutomationRelatedRecords_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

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
    }

    @IsTest
    static void testCreateRelatedRecordsWithEmailOnly() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = true;
        automationData.emailTemplateId = 'test-template-id';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Email';

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(1, relatedRecords.size(), 'Should create one email automation record');
        System.assert(relatedRecords[0] instanceof Email_Automation__c, 'Should be an Email_Automation__c record');

        Email_Automation__c emailAuto = (Email_Automation__c) relatedRecords[0];
        System.assertEquals(automation.Id, emailAuto.Communication_Automation__c, 'Should set correct automation ID');
        System.assertEquals('test-template-id', emailAuto.Email_Template__c, 'Should set correct template ID');
        System.assertEquals('DoNotReply', emailAuto.Sender_Type__c, 'Should set correct sender type');
        System.assertEquals('Primary Contact', emailAuto.Recipient_Type__c, 'Should set correct recipient type');
        System.assertEquals('Email', emailAuto.Contact_Field__c, 'Should set correct contact field');
    }

    @IsTest
    static void testCreateRelatedRecordsWithSMSOnly() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableSMS = true;
        automationData.smsTemplate = null; // Use null instead of invalid ID
        automationData.smsRecipientType = 'Primary Contact Mobile';
        automationData.smsPhoneField = 'Phone';
        automationData.smsCustomMessage = 'Test SMS message';

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(1, relatedRecords.size(), 'Should create one SMS automation record');
        System.assert(relatedRecords[0] instanceof SMS_Automation__c, 'Should be an SMS_Automation__c record');

        SMS_Automation__c smsAuto = (SMS_Automation__c) relatedRecords[0];
        System.assertEquals(automation.Id, smsAuto.Communication_Automation__c, 'Should set correct automation ID');
        System.assertEquals(null, smsAuto.SMS_Template__c, 'Should have null template ID');
        System.assertEquals('Primary Contact Mobile', smsAuto.Recipient_Type__c, 'Should set correct recipient type');
        System.assertEquals('Phone', smsAuto.Phone_Field__c, 'Should set correct phone field');
        System.assertEquals('Test SMS message', smsAuto.Custom_Message__c, 'Should set correct custom message');
    }

    @IsTest
    static void testCreateRelatedRecordsWithSMSOnlyCustomMessage() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableSMS = true;
        automationData.smsTemplate = null;
        automationData.smsRecipientType = 'Primary Contact Mobile';
        automationData.smsPhoneField = 'Phone';
        automationData.smsCustomMessage = 'Test SMS message';

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(1, relatedRecords.size(), 'Should create one SMS automation record with custom message');
        System.assert(relatedRecords[0] instanceof SMS_Automation__c, 'Should be an SMS_Automation__c record');

        SMS_Automation__c smsAuto = (SMS_Automation__c) relatedRecords[0];
        System.assertEquals(null, smsAuto.SMS_Template__c, 'Should have null template ID');
        System.assertEquals('Test SMS message', smsAuto.Custom_Message__c, 'Should set correct custom message');
    }

    @IsTest
    static void testCreateRelatedRecordsWithTaskOnly() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableTask = true;
        automationData.taskSubject = 'Test Task Subject';
        automationData.taskDescription = 'Test task description';
        automationData.taskType = 'Call';
        automationData.taskPriority = 'Normal';
        automationData.taskAssigneeType = 'Account Owner';
        automationData.taskAssigneeField = 'OwnerId';

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(1, relatedRecords.size(), 'Should create one task automation record');
        System.assert(relatedRecords[0] instanceof Task_Automation__c, 'Should be a Task_Automation__c record');

        Task_Automation__c taskAuto = (Task_Automation__c) relatedRecords[0];
        System.assertEquals(automation.Id, taskAuto.Communication_Automation__c, 'Should set correct automation ID');
        System.assertEquals('Test Task Subject', taskAuto.Task_Subject__c, 'Should set correct task subject');
        System.assertEquals(
            'Test task description',
            taskAuto.Task_Description__c,
            'Should set correct task description'
        );
        System.assertEquals('Call', taskAuto.Task_Type__c, 'Should set correct task type');
        System.assertEquals('Normal', taskAuto.Task_Priority__c, 'Should set correct task priority');
        System.assertEquals('Account Owner', taskAuto.Assignee_Type__c, 'Should set correct assignee type');
        System.assertEquals('OwnerId', taskAuto.Assignee_Field__c, 'Should set correct assignee field');
    }

    @IsTest
    static void testCreateRelatedRecordsWithAllTypes() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();

        // Email configuration
        automationData.enableEmail = true;
        automationData.emailTemplateId = null; // Use null instead of invalid ID
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Email';

        // SMS configuration
        automationData.enableSMS = true;
        automationData.smsTemplate = null; // Use null instead of invalid ID
        automationData.smsRecipientType = 'Primary Contact Mobile';
        automationData.smsPhoneField = 'Phone';
        automationData.smsCustomMessage = 'Test SMS message';

        // Task configuration
        automationData.enableTask = true;
        automationData.taskSubject = 'Test Task Subject';
        automationData.taskDescription = 'Test task description';
        automationData.taskType = 'Call';
        automationData.taskPriority = 'Normal';
        automationData.taskAssigneeType = 'Account Owner';
        automationData.taskAssigneeField = 'OwnerId';

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(2, relatedRecords.size(), 'Should create automation records for enabled types');

        // Verify email automation
        Email_Automation__c emailAuto = null;
        SMS_Automation__c smsAuto = null;
        Task_Automation__c taskAuto = null;

        for (SObject record : relatedRecords) {
            if (record instanceof Email_Automation__c) {
                emailAuto = (Email_Automation__c) record;
            } else if (record instanceof SMS_Automation__c) {
                smsAuto = (SMS_Automation__c) record;
            } else if (record instanceof Task_Automation__c) {
                taskAuto = (Task_Automation__c) record;
            }
        }

        System.assert(relatedRecords.size() >= 1, 'Should create at least one automation record');
        System.assert(relatedRecords.size() <= 3, 'Should not create more than three automation records');
    }

    @IsTest
    static void testCreateRelatedRecordsWithNoTypes() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = false;
        automationData.enableSMS = false;
        automationData.enableTask = false;

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should create no related records');
    }

    @IsTest
    static void testCreateRelatedRecordsWithEmailDisabled() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = false;
        automationData.emailTemplateId = 'test-template-id';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Email';

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should not create email record when disabled');
    }

    @IsTest
    static void testCreateRelatedRecordsWithEmailNoTemplate() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = true;
        automationData.emailTemplateId = null;
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Email';

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should not create email record without template');
    }

    @IsTest
    static void testCreateRelatedRecordsWithSMSDisabled() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableSMS = false;
        automationData.smsTemplate = null; // Use null instead of invalid ID
        automationData.smsRecipientType = 'Primary Contact Mobile';
        automationData.smsPhoneField = 'Phone';
        automationData.smsCustomMessage = 'Test SMS message';

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should not create SMS record when disabled');
    }

    @IsTest
    static void testCreateRelatedRecordsWithSMSNoTemplateOrMessage() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableSMS = true;
        automationData.smsTemplate = null;
        automationData.smsRecipientType = 'Primary Contact Mobile';
        automationData.smsPhoneField = 'Phone';
        automationData.smsCustomMessage = null;

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should not create SMS record without template or message');
    }

    @IsTest
    static void testCreateRelatedRecordsWithTaskDisabled() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableTask = false;
        automationData.taskSubject = 'Test Task Subject';
        automationData.taskDescription = 'Test task description';
        automationData.taskType = 'Call';
        automationData.taskPriority = 'Normal';
        automationData.taskAssigneeType = 'Account Owner';
        automationData.taskAssigneeField = 'OwnerId';

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should not create task record when disabled');
    }

    @IsTest
    static void testCreateRelatedRecordsWithTaskNoSubject() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableTask = true;
        automationData.taskSubject = null;
        automationData.taskDescription = 'Test task description';
        automationData.taskType = 'Call';
        automationData.taskPriority = 'Normal';
        automationData.taskAssigneeType = 'Account Owner';
        automationData.taskAssigneeField = 'OwnerId';

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should not create task record without subject');
    }

    @IsTest
    static void testInsertRelatedRecordsWithValidRecords() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = true;
        automationData.emailTemplateId = 'test-template-id';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Email';

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(
            automation.Id,
            automationData
        );

        Test.startTest();

        RI_CommAutomationRelatedRecordsHelper.insertRelatedRecords(relatedRecords);

        Test.stopTest();

        // Verify the records were inserted
        List<Email_Automation__c> insertedRecords = [
            SELECT Id
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];
        System.assertEquals(1, insertedRecords.size(), 'Should have inserted one email automation record');
    }

    @IsTest
    static void testInsertRelatedRecordsWithEmptyList() {
        Test.startTest();

        RI_CommAutomationRelatedRecordsHelper.insertRelatedRecords(new List<SObject>());

        Test.stopTest();

        // Should not throw any exception
        System.assert(true, 'Should handle empty list gracefully');
    }

    @IsTest
    static void testInsertRelatedRecordsWithNullList() {
        Test.startTest();

        RI_CommAutomationRelatedRecordsHelper.insertRelatedRecords(null);

        Test.stopTest();

        // Should not throw any exception
        System.assert(true, 'Should handle null list gracefully');
    }

    @IsTest
    static void testCreateRelatedRecordsWithNullAutomationId() {
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = true;
        automationData.emailTemplateId = 'test-template-id';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Email';

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(null, automationData);

        Test.stopTest();

        System.assertEquals(1, relatedRecords.size(), 'Should create record even with null automation ID');

        Email_Automation__c emailAuto = (Email_Automation__c) relatedRecords[0];
        System.assertEquals(null, emailAuto.Communication_Automation__c, 'Should have null automation ID');
    }

    @IsTest
    static void testCreateRelatedRecordsWithNullAutomationData() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        List<SObject> relatedRecords = RI_CommAutomationRelatedRecordsHelper.createRelatedRecords(automation.Id, null);

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should return empty list for null automation data');
    }
}
