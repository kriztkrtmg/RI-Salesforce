/**
 * @description Test class for RI_CommunicationAutomationController
 * @author Binod Mishra
 */
@IsTest
private class RI_CommunicationAutoController_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test email template - use a proper folder
        // First, get the default email template folder
        Folder emailFolder = [SELECT Id FROM Folder WHERE Type = 'Email' AND AccessType = 'Public' LIMIT 1];

        EmailTemplate template = new EmailTemplate(
            Name = 'Test Template',
            DeveloperName = 'Test_Template',
            IsActive = true,
            FolderId = emailFolder.Id,
            TemplateType = 'text',
            Subject = 'Test Email Subject',
            Body = 'Test email body content'
        );
        insert template;
    }

    /**
     * @description Creates SMS template for tests that need it
     * @return Id The SMS template ID
     */
    private static Id createSMSTemplate() {
        SMS_Template__c smsTemplate = new SMS_Template__c(
            Name = 'Welcome SMS Template',
            Body__c = 'Hello {!Name}, your policy renewal is due soon.',
            IsActive__c = true
        );
        insert smsTemplate;
        return smsTemplate.Id;
    }

    @IsTest
    static void testSaveAutomation_EmailOnly() {
        // Check if template exists
        List<EmailTemplate> templates = [
            SELECT Id, Name, DeveloperName
            FROM EmailTemplate
            WHERE DeveloperName = 'Test_Template'
        ];

        // Ensure we have a template to work with
        if (templates.isEmpty()) {
            System.assert(false, 'No email template found for testing');
            return;
        }

        // Prepare test data
        RI_CommAutomationWrapperHelper.AutomationData data = new RI_CommAutomationWrapperHelper.AutomationData();
        data.automationName = 'Test Email Automation';
        data.targetObject = 'Account';
        data.lifecycleStage = 'Prospective';
        data.scheduleFrequency = 'Daily';
        data.executionTime = DateTime.now().addDays(1).format('yyyy-MM-dd\'T\'HH:mm');
        data.isActive = true;
        data.description = 'Test automation for email';
        data.whereClause = 'Name != null';

        // Email configuration
        data.enableEmail = true;
        data.emailTemplateId = templates[0].Id;
        data.emailSenderType = 'DoNotReply';
        data.emailRecipientType = 'Primary Contact';
        data.emailContactField = 'VRNA__Primary_Contact__c';

        // SMS and Task disabled
        data.enableSMS = false;
        data.enableTask = false;

        Test.startTest();

        String automationId;
        try {
            automationId = RI_CommunicationAutomationController.saveAutomation(data);
        } catch (Exception e) {
            throw e;
        }

        Test.stopTest();

        // Verify the automation was created
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Is_Active__c,
                Description__c,
                Where_Clause__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
        ];

        System.assertEquals('Test Email Automation', automation.Name, 'Automation name should match');
        System.assertEquals('Account', automation.Target_Object__c, 'Target object should be Account');
        System.assertEquals('Prospective', automation.Lifecycle_Stage__c, 'Lifecycle stage should be Prospective');
        System.assertEquals('Daily', automation.Schedule_Frequency__c, 'Schedule frequency should be Daily');
        System.assertEquals(true, automation.Is_Active__c, 'Automation should be active');
        System.assertEquals('Test automation for email', automation.Description__c, 'Description should match');
        System.assertEquals('Name != null', automation.Where_Clause__c, 'Where clause should match');

        // Verify email automation was created
        List<Email_Automation__c> emailAutomations = [
            SELECT
                Id,
                Communication_Automation__c,
                Email_Template__c,
                Sender_Type__c,
                Recipient_Type__c,
                Contact_Field__c
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :automationId
        ];

        System.assertEquals(1, emailAutomations.size(), 'Should have one email automation');
        System.assertEquals(data.emailTemplateId, emailAutomations[0].Email_Template__c, 'Email template should match');
        System.assertEquals('DoNotReply', emailAutomations[0].Sender_Type__c, 'Sender type should be DoNotReply');
        System.assertEquals(
            'Primary Contact',
            emailAutomations[0].Recipient_Type__c,
            'Recipient type should be Primary Contact'
        );
        System.assertEquals(
            'VRNA__Primary_Contact__c',
            emailAutomations[0].Contact_Field__c,
            'Contact field should match'
        );
    }

    @IsTest
    static void testSaveAutomation_SMSOnly() {
        // Prepare test data
        RI_CommAutomationWrapperHelper.AutomationData data = new RI_CommAutomationWrapperHelper.AutomationData();
        data.automationName = 'Test SMS Automation';
        data.targetObject = 'VRNA__Policy__c';
        data.lifecycleStage = 'Renewal';
        data.scheduleFrequency = 'Weekly';
        data.executionTime = DateTime.now().addDays(1).format('yyyy-MM-dd\'T\'HH:mm');
        data.isActive = true;
        data.description = 'Test automation for SMS';
        data.whereClause = 'VRNA__Status__c = \'Active\'';

        // SMS configuration
        data.enableSMS = true;
        Id smsTemplateId = createSMSTemplate();
        data.smsTemplate = smsTemplateId;
        data.smsRecipientType = 'Primary Contact Mobile';
        data.smsPhoneField = 'VRNA__Account__r.VRNA__Primary_Contact__r.MobilePhone';
        data.smsCustomMessage = 'Hello {!Name}, your policy renewal is due soon.';

        // Email and Task disabled
        data.enableEmail = false;
        data.enableTask = false;

        Test.startTest();

        String automationId = RI_CommunicationAutomationController.saveAutomation(data);

        Test.stopTest();

        // Verify the automation was created
        Communication_Automation__c automation = [
            SELECT Id, Name, Target_Object__c, Lifecycle_Stage__c, Schedule_Frequency__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
        ];

        System.assertEquals('Test SMS Automation', automation.Name, 'Automation name should match');
        System.assertEquals('VRNA__Policy__c', automation.Target_Object__c, 'Target object should be Policy');
        System.assertEquals('Renewal', automation.Lifecycle_Stage__c, 'Lifecycle stage should be Renewal');
        System.assertEquals('Weekly', automation.Schedule_Frequency__c, 'Schedule frequency should be Weekly');

        // Verify SMS automation was created
        List<SMS_Automation__c> smsAutomations = [
            SELECT
                Id,
                Communication_Automation__c,
                SMS_Template__c,
                Recipient_Type__c,
                Phone_Field__c,
                Custom_Message__c
            FROM SMS_Automation__c
            WHERE Communication_Automation__c = :automationId
        ];

        System.assertEquals(1, smsAutomations.size(), 'Should have one SMS automation');
        System.assertEquals(smsTemplateId, smsAutomations[0].SMS_Template__c, 'SMS template should match');
        System.assertEquals(
            'Primary Contact Mobile',
            smsAutomations[0].Recipient_Type__c,
            'Recipient type should match'
        );
        System.assertEquals(
            'VRNA__Account__r.VRNA__Primary_Contact__r.MobilePhone',
            smsAutomations[0].Phone_Field__c,
            'Phone field should match'
        );
        System.assertEquals(
            'Hello {!Name}, your policy renewal is due soon.',
            smsAutomations[0].Custom_Message__c,
            'Custom message should match'
        );
    }

    @IsTest
    static void testSaveAutomation_TaskOnly() {
        // Prepare test data
        RI_CommAutomationWrapperHelper.AutomationData data = new RI_CommAutomationWrapperHelper.AutomationData();
        data.automationName = 'Test Task Automation';
        data.targetObject = 'Account';
        data.lifecycleStage = 'Onboarding';
        data.scheduleFrequency = 'Monthly';
        data.executionTime = DateTime.now().addDays(1).format('yyyy-MM-dd\'T\'HH:mm');
        data.isActive = true;
        data.description = 'Test automation for tasks';
        data.whereClause = 'Type = \'Customer\'';

        // Task configuration
        data.enableTask = true;
        data.taskSubject = 'Follow up on account {!Name}';
        data.taskDescription = 'Account follow up needed for {!Name}';
        data.taskType = 'Call';
        data.taskPriority = 'High';
        data.taskAssigneeType = 'Account Owner';
        data.taskAssigneeField = 'OwnerId';

        // Email and SMS disabled
        data.enableEmail = false;
        data.enableSMS = false;

        Test.startTest();

        String automationId = RI_CommunicationAutomationController.saveAutomation(data);

        Test.stopTest();

        // Verify the automation was created
        Communication_Automation__c automation = [
            SELECT Id, Name, Target_Object__c, Lifecycle_Stage__c, Schedule_Frequency__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
        ];

        System.assertEquals('Test Task Automation', automation.Name, 'Automation name should match');
        System.assertEquals('Account', automation.Target_Object__c, 'Target object should be Account');
        System.assertEquals('Onboarding', automation.Lifecycle_Stage__c, 'Lifecycle stage should be Onboarding');
        System.assertEquals('Monthly', automation.Schedule_Frequency__c, 'Schedule frequency should be Monthly');

        // Verify Task automation was created
        List<Task_Automation__c> taskAutomations = [
            SELECT
                Id,
                Communication_Automation__c,
                Task_Subject__c,
                Task_Description__c,
                Task_Type__c,
                Task_Priority__c,
                Assignee_Type__c,
                Assignee_Field__c
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :automationId
        ];

        System.assertEquals(1, taskAutomations.size(), 'Should have one task automation');
        System.assertEquals(
            'Follow up on account {!Name}',
            taskAutomations[0].Task_Subject__c,
            'Task subject should match'
        );
        System.assertEquals(
            'Account follow up needed for {!Name}',
            taskAutomations[0].Task_Description__c,
            'Task description should match'
        );
        System.assertEquals('Call', taskAutomations[0].Task_Type__c, 'Task type should be Call');
        System.assertEquals('High', taskAutomations[0].Task_Priority__c, 'Task priority should be High');
        System.assertEquals(
            'Account Owner',
            taskAutomations[0].Assignee_Type__c,
            'Assignee type should be Account Owner'
        );
        System.assertEquals('OwnerId', taskAutomations[0].Assignee_Field__c, 'Assignee field should be OwnerId');
    }

    @IsTest
    static void testSaveAutomation_AllTypes() {
        // Get email template for this test
        List<EmailTemplate> templates = [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'Test_Template' LIMIT 1];

        if (templates.isEmpty()) {
            System.assert(false, 'No email template found for testing');
            return;
        }

        // Prepare test data
        RI_CommAutomationWrapperHelper.AutomationData data = new RI_CommAutomationWrapperHelper.AutomationData();
        data.automationName = 'Test Full Automation';
        data.targetObject = 'VRNA__Policy__c';
        data.lifecycleStage = 'Cross-Sell';
        data.scheduleFrequency = 'Daily';
        data.executionTime = DateTime.now().addDays(1).format('yyyy-MM-dd\'T\'HH:mm');
        data.isActive = true;
        data.description = 'Test automation with all communication types';
        data.whereClause = 'VRNA__Status__c = \'Active\' AND VRNA__Expiration_Date__c = TODAY';

        // Email configuration
        data.enableEmail = true;
        data.emailTemplateId = templates[0].Id;
        data.emailSenderType = 'Account Manager';
        data.emailRecipientType = 'Primary Contact';
        data.emailContactField = 'VRNA__Account__r.VRNA__Primary_Contact__c';

        // SMS configuration
        data.enableSMS = true;
        Id smsTemplateId = createSMSTemplate();
        data.smsTemplate = smsTemplateId;
        data.smsRecipientType = 'Account Phone';
        data.smsPhoneField = 'VRNA__Account__r.Phone';
        data.smsCustomMessage = 'Your policy {!Name} expires soon. Contact us for renewal options.';

        // Task configuration
        data.enableTask = true;
        data.taskSubject = 'Policy renewal reminder for {!Name}';
        data.taskDescription = 'Follow up on policy renewal for account {!VRNA__Account__r.Name}';
        data.taskType = 'Email';
        data.taskPriority = 'Normal';
        data.taskAssigneeType = 'Primary Producer';
        data.taskAssigneeField = 'VRNA__Account_Manager__c';

        Test.startTest();

        String automationId = RI_CommunicationAutomationController.saveAutomation(data);

        Test.stopTest();

        // Verify the automation was created
        Communication_Automation__c automation = [
            SELECT Id, Name, Target_Object__c, Lifecycle_Stage__c, Schedule_Frequency__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
        ];

        System.assertEquals('Test Full Automation', automation.Name, 'Automation name should match');
        System.assertEquals('VRNA__Policy__c', automation.Target_Object__c, 'Target object should be Policy');
        System.assertEquals('Cross-Sell', automation.Lifecycle_Stage__c, 'Lifecycle stage should be Cross-Sell');
        System.assertEquals('Daily', automation.Schedule_Frequency__c, 'Schedule frequency should be Daily');

        // Verify all related automations were created
        List<Email_Automation__c> emailAutomations = [
            SELECT Id
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :automationId
        ];
        System.assertEquals(1, emailAutomations.size(), 'Should have one email automation');

        List<SMS_Automation__c> smsAutomations = [
            SELECT Id
            FROM SMS_Automation__c
            WHERE Communication_Automation__c = :automationId
        ];
        System.assertEquals(1, smsAutomations.size(), 'Should have one SMS automation');

        List<Task_Automation__c> taskAutomations = [
            SELECT Id
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :automationId
        ];
        System.assertEquals(1, taskAutomations.size(), 'Should have one task automation');
    }

    @IsTest
    static void testSaveAutomation_ValidationError() {
        // Test with null data
        Test.startTest();

        try {
            RI_CommunicationAutomationController.saveAutomation(null);
            System.assert(false, 'Should have thrown an exception for null data');
        } catch (AuraHandledException e) {
            // In test context, AuraHandledException messages get wrapped, so we just verify an exception was thrown
            System.assert(true, 'Exception was thrown as expected for null data');
        }

        Test.stopTest();
    }

    @IsTest
    static void testGetEmailTemplates() {
        Test.startTest();

        List<Map<String, String>> templates = RI_CommunicationAutomationController.getEmailTemplates();

        Test.stopTest();

        System.assertNotEquals(0, templates.size(), 'Should return at least one email template');

        // Verify template structure
        Map<String, String> firstTemplate = templates[0];
        System.assert(firstTemplate.containsKey('label'), 'Template should have label field');
        System.assert(firstTemplate.containsKey('value'), 'Template should have value field');
        System.assert(firstTemplate.containsKey('developerName'), 'Template should have developerName field');
    }
}
