/**
 * @description Comprehensive test class for RI_CommAutoRelatedRecordHandler
 * @author Binod Mishra
 * @date 2024
 */
@IsTest
private class RI_CommAutoRelatedRecordHandler_TEST {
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

        // Create SMS template
        SMS_Template__c smsTemplate = new SMS_Template__c(
            Name = 'Test SMS Template',
            Body__c = 'Test SMS message',
            IsActive__c = true
        );
        insert smsTemplate;
    }

    @IsTest
    static void testCreateEmailAutomation() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = true;
        automationData.emailTemplateId = 'test-template-id';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Email';

        List<SObject> relatedRecords = new List<SObject>();

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.createEmailAutomation(automationData, automation.Id, relatedRecords);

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
    static void testCreateEmailAutomationWithEmailDisabled() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = false;
        automationData.emailTemplateId = 'test-template-id';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Email';

        List<SObject> relatedRecords = new List<SObject>();

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.createEmailAutomation(automationData, automation.Id, relatedRecords);

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should not create email automation when disabled');
    }

    @IsTest
    static void testCreateEmailAutomationWithBlankTemplateId() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = true;
        automationData.emailTemplateId = '';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Email';

        List<SObject> relatedRecords = new List<SObject>();

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.createEmailAutomation(automationData, automation.Id, relatedRecords);

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should not create email automation with blank template ID');
    }

    @IsTest
    static void testCreateSMSAutomation() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        SMS_Template__c smsTemplate = [SELECT Id FROM SMS_Template__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableSMS = true;
        automationData.smsTemplate = smsTemplate.Id;
        automationData.smsRecipientType = 'Contact Mobile';
        automationData.smsCustomMessage = 'Test SMS message';

        List<SObject> relatedRecords = new List<SObject>();

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.createSMSAutomation(automationData, automation.Id, relatedRecords);

        Test.stopTest();

        System.assertEquals(1, relatedRecords.size(), 'Should create one SMS automation record');
        System.assert(relatedRecords[0] instanceof SMS_Automation__c, 'Should be an SMS_Automation__c record');

        SMS_Automation__c smsAuto = (SMS_Automation__c) relatedRecords[0];
        System.assertEquals(automation.Id, smsAuto.Communication_Automation__c, 'Should set correct automation ID');
        System.assertEquals(smsTemplate.Id, smsAuto.SMS_Template__c, 'Should set correct SMS template ID');
        System.assertEquals('Contact Mobile', smsAuto.Recipient_Type__c, 'Should set correct recipient type');
        System.assertEquals('Test SMS message', smsAuto.Custom_Message__c, 'Should set correct custom message');
    }

    @IsTest
    static void testCreateSMSAutomationWithCustomMessageOnly() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        SMS_Template__c smsTemplate = [SELECT Id FROM SMS_Template__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableSMS = true;
        automationData.smsTemplate = smsTemplate.Id; // Use valid template ID since field is required
        automationData.smsRecipientType = 'Contact Mobile';
        automationData.smsCustomMessage = 'Test SMS message';

        List<SObject> relatedRecords = new List<SObject>();

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.createSMSAutomation(automationData, automation.Id, relatedRecords);

        Test.stopTest();

        System.assertEquals(1, relatedRecords.size(), 'Should create SMS automation with custom message only');
        SMS_Automation__c smsAuto = (SMS_Automation__c) relatedRecords[0];
        System.assertEquals('Test SMS message', smsAuto.Custom_Message__c, 'Should set correct custom message');
    }

    @IsTest
    static void testCreateSMSAutomationWithSMSDisabled() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableSMS = false;
        automationData.smsTemplate = 'test-sms-template';
        automationData.smsRecipientType = 'Contact Mobile';
        automationData.smsCustomMessage = 'Test SMS message';

        List<SObject> relatedRecords = new List<SObject>();

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.createSMSAutomation(automationData, automation.Id, relatedRecords);

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should not create SMS automation when disabled');
    }

    @IsTest
    static void testCreateTaskAutomation() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableTask = true;
        automationData.taskSubject = 'Test Task Subject';
        automationData.taskDescription = 'Test task description';
        automationData.taskType = 'Call';
        automationData.taskPriority = 'Normal';
        automationData.taskAssigneeType = 'Account Manager';
        automationData.taskAssigneeQueue = 'Test Queue';
        automationData.taskDueDateValue = '2024-12-31';
        automationData.taskDueDateLiteral = 'End of Month';
        automationData.taskDynamicDays = '5';

        List<SObject> relatedRecords = new List<SObject>();

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.createTaskAutomation(automationData, automation.Id, relatedRecords);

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
        System.assertEquals('Account Manager', taskAuto.Assignee_Type__c, 'Should set correct assignee type');
        System.assertEquals('Test Queue', taskAuto.Assignee_Queue__c, 'Should set correct assignee queue');
        System.assertEquals(
            Date.valueOf('2024-12-31'),
            taskAuto.Due_Date_Value__c,
            'Should set correct due date value'
        );
        System.assertEquals('End of Month', taskAuto.Due_Date_Literal__c, 'Should set correct due date literal');
        System.assertEquals(5, taskAuto.Dynamic_Days__c, 'Should set correct dynamic days');
    }

    @IsTest
    static void testCreateTaskAutomationWithTaskDisabled() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableTask = false;
        automationData.taskSubject = 'Test Task Subject';
        automationData.taskDescription = 'Test task description';
        automationData.taskType = 'Call';
        automationData.taskPriority = 'Normal';
        automationData.taskAssigneeType = 'Account Manager';

        List<SObject> relatedRecords = new List<SObject>();

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.createTaskAutomation(automationData, automation.Id, relatedRecords);

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should not create task automation when disabled');
    }

    @IsTest
    static void testCreateTaskAutomationWithBlankSubject() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableTask = true;
        automationData.taskSubject = '';
        automationData.taskDescription = 'Test task description';
        automationData.taskType = 'Call';
        automationData.taskPriority = 'Normal';
        automationData.taskAssigneeType = 'Account Manager';

        List<SObject> relatedRecords = new List<SObject>();

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.createTaskAutomation(automationData, automation.Id, relatedRecords);

        Test.stopTest();

        System.assertEquals(0, relatedRecords.size(), 'Should not create task automation with blank subject');
    }

    @IsTest
    static void testUpdateEmailAutomationFields() {
        // Create existing email automation record
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        Email_Automation__c existingEmail = new Email_Automation__c(
            Communication_Automation__c = automation.Id,
            Email_Template__c = 'old-template',
            Sender_Type__c = 'PrimaryProducer',
            Recipient_Type__c = 'Primary Producer',
            Contact_Field__c = 'Other_Email__c'
        );
        insert existingEmail;

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.emailTemplateId = 'new-template';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Email';

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.updateEmailAutomationFields(existingEmail, automationData);

        Test.stopTest();

        System.assertEquals('new-template', existingEmail.Email_Template__c, 'Should update email template ID');
        System.assertEquals('DoNotReply', existingEmail.Sender_Type__c, 'Should update sender type');
        System.assertEquals('Primary Contact', existingEmail.Recipient_Type__c, 'Should update recipient type');
        System.assertEquals('Email', existingEmail.Contact_Field__c, 'Should update contact field');
    }

    @IsTest
    static void testUpdateSMSAutomationFields() {
        // Create existing SMS automation record
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        SMS_Template__c smsTemplate = [SELECT Id FROM SMS_Template__c LIMIT 1];

        // Get recipient type values dynamically
        Schema.DescribeFieldResult fieldDescribe = SMS_Automation__c.Recipient_Type__c.getDescribe();
        List<Schema.PicklistEntry> picklistValues = fieldDescribe.getPicklistValues();
        String contactPhoneValue = null;
        for (Schema.PicklistEntry entry : picklistValues) {
            if (entry.isActive() && entry.getValue() == 'Contact Phone') {
                contactPhoneValue = entry.getValue();
                break;
            }
        }

        SMS_Automation__c existingSMS = new SMS_Automation__c(
            Communication_Automation__c = automation.Id,
            SMS_Template__c = smsTemplate.Id, // Use valid template ID since field is required
            Recipient_Type__c = contactPhoneValue,
            Custom_Message__c = 'Old message'
        );
        insert existingSMS;

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.smsTemplate = smsTemplate.Id; // Use valid template ID since field is required
        automationData.smsRecipientType = 'Contact Mobile';
        automationData.smsCustomMessage = 'New message';

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.updateSMSAutomationFields(existingSMS, automationData);

        Test.stopTest();

        System.assertEquals(smsTemplate.Id, existingSMS.SMS_Template__c, 'Should update SMS template ID');
        System.assertEquals('Contact Mobile', existingSMS.Recipient_Type__c, 'Should update recipient type');
        System.assertEquals('New message', existingSMS.Custom_Message__c, 'Should update custom message');
    }

    @IsTest
    static void testUpdateTaskAutomationFields() {
        // Create existing task automation record
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        Task_Automation__c existingTask = new Task_Automation__c(
            Communication_Automation__c = automation.Id,
            Task_Subject__c = 'Old Subject',
            Task_Description__c = 'Old description',
            Task_Type__c = 'Email',
            Task_Priority__c = 'High',
            Assignee_Type__c = 'Primary Producer',
            Assignee_Queue__c = 'Old Queue',
            Due_Date_Value__c = Date.today(),
            Due_Date_Literal__c = 'Today',
            Dynamic_Days__c = 1
        );
        insert existingTask;

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.taskSubject = 'New Subject';
        automationData.taskDescription = 'New description';
        automationData.taskType = 'Call';
        automationData.taskPriority = 'Normal';
        automationData.taskAssigneeType = 'Account Manager';
        automationData.taskAssigneeQueue = 'New Queue';
        automationData.taskDueDateValue = '2024-12-31';
        automationData.taskDueDateLiteral = 'End of Month';
        automationData.taskDynamicDays = '10';

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.updateTaskAutomationFields(existingTask, automationData);

        Test.stopTest();

        System.assertEquals('New Subject', existingTask.Task_Subject__c, 'Should update task subject');
        System.assertEquals('New description', existingTask.Task_Description__c, 'Should update task description');
        System.assertEquals('Call', existingTask.Task_Type__c, 'Should update task type');
        System.assertEquals('Normal', existingTask.Task_Priority__c, 'Should update task priority');
        System.assertEquals('Account Manager', existingTask.Assignee_Type__c, 'Should update assignee type');
        System.assertEquals('New Queue', existingTask.Assignee_Queue__c, 'Should update assignee queue');
        System.assertEquals(Date.valueOf('2024-12-31'), existingTask.Due_Date_Value__c, 'Should update due date value');
        System.assertEquals('End of Month', existingTask.Due_Date_Literal__c, 'Should update due date literal');
        System.assertEquals(10, existingTask.Dynamic_Days__c, 'Should update dynamic days');
    }

    @IsTest
    static void testUpdateTaskAutomationFieldsWithBlankValues() {
        // Create existing task automation record
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        Task_Automation__c existingTask = new Task_Automation__c(
            Communication_Automation__c = automation.Id,
            Task_Subject__c = 'Old Subject',
            Task_Description__c = 'Old description',
            Task_Type__c = 'Email',
            Task_Priority__c = 'High',
            Assignee_Type__c = 'Primary Producer',
            Due_Date_Value__c = Date.today(),
            Dynamic_Days__c = 1
        );
        insert existingTask;

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.taskSubject = 'New Subject';
        automationData.taskDescription = 'New description';
        automationData.taskType = 'Call';
        automationData.taskPriority = 'Normal';
        automationData.taskAssigneeType = 'Account Manager';
        automationData.taskDueDateValue = '';
        automationData.taskDynamicDays = '';

        Test.startTest();

        RI_CommAutoRelatedRecordHandler.updateTaskAutomationFields(existingTask, automationData);

        Test.stopTest();

        System.assertEquals(null, existingTask.Due_Date_Value__c, 'Should set due date value to null when blank');
        System.assertEquals(null, existingTask.Dynamic_Days__c, 'Should set dynamic days to null when blank');
    }
}
