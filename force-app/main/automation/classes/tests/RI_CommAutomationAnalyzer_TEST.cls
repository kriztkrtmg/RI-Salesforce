/**
 * @description Test class for RI_CommAutomationAnalyzer
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationAnalyzer_TEST {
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
            Communication_Automation__c testAutomation = new Communication_Automation__c();
            testAutomation.Name = 'Test Analyzer Automation';
            testAutomation.Target_Object__c = 'VRNA__Policy__c';
            testAutomation.Lifecycle_Stage__c = 'Onboarding';
            testAutomation.Schedule_Frequency__c = 'Daily';
            testAutomation.Execution_Time__c = DateTime.now().addDays(1);
            testAutomation.Is_Active__c = true;
            testAutomation.Where_Clause__c = 'Id = \'' + testPolicy.Id + '\'';
            insert testAutomation;

            // Create email automation
            Email_Automation__c emailAuto = new Email_Automation__c();
            emailAuto.Communication_Automation__c = testAutomation.Id;
            emailAuto.Email_Template__c = 'test-template-id';
            emailAuto.Sender_Type__c = 'PrimaryProducer';
            emailAuto.Recipient_Type__c = 'Primary Contact';
            emailAuto.Contact_Field__c = 'Primary_Contact__c';
            insert emailAuto;

            // Create SMS automation
            SMS_Automation__c smsAuto = new SMS_Automation__c();
            smsAuto.Communication_Automation__c = testAutomation.Id;
            smsAuto.SMS_Template__c = 'test-sms-template';
            smsAuto.Recipient_Type__c = 'Primary Contact';
            smsAuto.Phone_Field__c = 'Phone';
            smsAuto.Custom_Message__c = 'Test SMS message';
            insert smsAuto;

            // Create task automation
            Task_Automation__c taskAuto = new Task_Automation__c();
            taskAuto.Communication_Automation__c = testAutomation.Id;
            taskAuto.Task_Subject__c = 'Test Task';
            taskAuto.Task_Description__c = 'Test task description';
            taskAuto.Task_Type__c = 'Call';
            taskAuto.Task_Priority__c = 'High';
            taskAuto.Assignee_Type__c = 'Primary Producer';
            taskAuto.Assignee_Queue__c = null;
            taskAuto.Due_Date_Literal__c = 'TODAY';
            taskAuto.Dynamic_Days__c = 2;
            insert taskAuto;
        }
    }

    @IsTest
    static void testAnalyzeRequiredUserTypesWithAllTypes() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Sender_Type__c, Recipient_Type__c
                    FROM Email_Automations__r
                ),
                (
                    SELECT Id, Assignee_Type__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();
        Set<String> requiredTypes = RI_CommAutomationAnalyzer.analyzeRequiredUserTypes(automation);
        Test.stopTest();

        System.assert(
            requiredTypes.contains('PrimaryProducer'),
            'Should require PrimaryProducer for email sender and task assignee'
        );
        System.assertEquals(1, requiredTypes.size(), 'Should only require PrimaryProducer');
    }

    @IsTest
    static void testAnalyzeRequiredUserTypesForTaskAutomations() {
        List<Task_Automation__c> taskAutomations = [
            SELECT Id, Assignee_Type__c
            FROM Task_Automation__c
        ];

        Test.startTest();
        Set<String> requiredTypes = RI_CommAutomationAnalyzer.analyzeRequiredUserTypesForTaskAutomations(
            taskAutomations
        );
        Test.stopTest();

        System.assert(requiredTypes.contains('PrimaryProducer'), 'Should require PrimaryProducer for task assignee');
        System.assertEquals(1, requiredTypes.size(), 'Should only require PrimaryProducer');
    }

    @IsTest
    static void testAnalyzeRequiredUserTypesForTaskAutomationsWithMultipleTypes() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create additional task automations with different assignee types
        List<Task_Automation__c> additionalTasks = new List<Task_Automation__c>();

        Task_Automation__c taskAuto1 = new Task_Automation__c();
        taskAuto1.Communication_Automation__c = automation.Id;
        taskAuto1.Task_Subject__c = 'Test Task 1';
        taskAuto1.Assignee_Type__c = 'Account Manager';
        additionalTasks.add(taskAuto1);

        Task_Automation__c taskAuto2 = new Task_Automation__c();
        taskAuto2.Communication_Automation__c = automation.Id;
        taskAuto2.Task_Subject__c = 'Test Task 2';
        taskAuto2.Assignee_Type__c = 'CSR';
        additionalTasks.add(taskAuto2);

        insert additionalTasks;

        List<Task_Automation__c> allTaskAutomations = [
            SELECT Id, Assignee_Type__c
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];

        Test.startTest();
        Set<String> requiredTypes = RI_CommAutomationAnalyzer.analyzeRequiredUserTypesForTaskAutomations(
            allTaskAutomations
        );
        Test.stopTest();

        System.assert(requiredTypes.contains('PrimaryProducer'), 'Should require PrimaryProducer');
        System.assert(requiredTypes.contains('AccountManager'), 'Should require AccountManager');
        System.assert(requiredTypes.contains('CSR'), 'Should require CSR');
        System.assertEquals(3, requiredTypes.size(), 'Should require all three user types');
    }

    @IsTest
    static void testAnalyzeRequiredUserTypesForEmailAutomations() {
        List<Email_Automation__c> emailAutomations = [
            SELECT Id, Sender_Type__c, Recipient_Type__c
            FROM Email_Automation__c
        ];

        Test.startTest();
        Set<String> requiredTypes = RI_CommAutomationAnalyzer.analyzeRequiredUserTypesForEmailAutomations(
            emailAutomations
        );
        Test.stopTest();

        System.assert(requiredTypes.contains('PrimaryProducer'), 'Should require PrimaryProducer for email sender');
        System.assertEquals(1, requiredTypes.size(), 'Should only require PrimaryProducer');
    }

    @IsTest
    static void testAnalyzeRequiredUserTypesForEmailAutomationsWithMultipleTypes() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create additional email automation with different types
        Email_Automation__c additionalEmail = new Email_Automation__c();
        additionalEmail.Communication_Automation__c = automation.Id;
        additionalEmail.Email_Template__c = 'test-template-2';
        additionalEmail.Sender_Type__c = 'AccountManager';
        additionalEmail.Recipient_Type__c = 'Account Manager';
        insert additionalEmail;

        List<Email_Automation__c> allEmailAutomations = [
            SELECT Id, Sender_Type__c, Recipient_Type__c
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];

        Test.startTest();
        Set<String> requiredTypes = RI_CommAutomationAnalyzer.analyzeRequiredUserTypesForEmailAutomations(
            allEmailAutomations
        );
        Test.stopTest();

        System.assert(requiredTypes.contains('PrimaryProducer'), 'Should require PrimaryProducer');
        System.assert(requiredTypes.contains('AccountManager'), 'Should require AccountManager');
        System.assertEquals(2, requiredTypes.size(), 'Should require both user types');
    }

    @IsTest
    static void testAnalyzeNeedsAccountContacts() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Recipient_Type__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();
        Boolean needsAccountContacts = RI_CommAutomationAnalyzer.analyzeNeedsAccountContacts(automation);
        Test.stopTest();

        System.assertEquals(
            true,
            needsAccountContacts,
            'Should need account contacts for Primary Contact recipient type'
        );
    }

    @IsTest
    static void testAnalyzeNeedsAccountContactsWithCustomField() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Update email automation to use Custom Field recipient type
        Email_Automation__c emailAuto = [
            SELECT Id, Recipient_Type__c
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :automation.Id
            LIMIT 1
        ];
        emailAuto.Recipient_Type__c = 'Custom Field';
        update emailAuto;

        automation = [
            SELECT
                Id,
                (
                    SELECT Id, Recipient_Type__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        Test.startTest();
        Boolean needsAccountContacts = RI_CommAutomationAnalyzer.analyzeNeedsAccountContacts(automation);
        Test.stopTest();

        System.assertEquals(true, needsAccountContacts, 'Should need account contacts for Custom Field recipient type');
    }

    @IsTest
    static void testAnalyzeNeedsAccountContactsWithNoEmailAutomations() {
        // Create a new automation without any email automations
        Communication_Automation__c automation = new Communication_Automation__c();
        automation.Name = 'Test No Email Automation';
        automation.Target_Object__c = 'VRNA__Policy__c';
        automation.Lifecycle_Stage__c = 'Onboarding';
        automation.Schedule_Frequency__c = 'Daily';
        automation.Is_Active__c = true;
        insert automation;

        // Query the automation to get it with empty email automations
        automation = [
            SELECT Id, (SELECT Id FROM Email_Automations__r)
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        Test.startTest();
        Boolean needsAccountContacts = RI_CommAutomationAnalyzer.analyzeNeedsAccountContacts(automation);
        Test.stopTest();

        System.assertEquals(false, needsAccountContacts, 'Should not need account contacts when no email automations');
    }

    @IsTest
    static void testAnalyzeNeedsOrgWideEmails() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Sender_Type__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Update email automation to use DoNotReply sender type
        Email_Automation__c emailAuto = [
            SELECT Id, Sender_Type__c
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :automation.Id
            LIMIT 1
        ];
        emailAuto.Sender_Type__c = 'DoNotReply';
        update emailAuto;

        automation = [
            SELECT
                Id,
                (
                    SELECT Id, Sender_Type__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        Test.startTest();
        Boolean needsOrgWideEmails = RI_CommAutomationAnalyzer.analyzeNeedsOrgWideEmails(automation);
        Test.stopTest();

        System.assertEquals(true, needsOrgWideEmails, 'Should need org-wide emails for DoNotReply sender type');
    }

    @IsTest
    static void testAnalyzeNeedsOrgWideEmailsWithNoEmailAutomations() {
        // Create a new automation without any email automations
        Communication_Automation__c automation = new Communication_Automation__c();
        automation.Name = 'Test No Email Automation 2';
        automation.Target_Object__c = 'VRNA__Policy__c';
        automation.Lifecycle_Stage__c = 'Onboarding';
        automation.Schedule_Frequency__c = 'Daily';
        automation.Is_Active__c = true;
        insert automation;

        // Query the automation to get it with empty email automations
        automation = [
            SELECT Id, (SELECT Id FROM Email_Automations__r)
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        Test.startTest();
        Boolean needsOrgWideEmails = RI_CommAutomationAnalyzer.analyzeNeedsOrgWideEmails(automation);
        Test.stopTest();

        System.assertEquals(false, needsOrgWideEmails, 'Should not need org-wide emails when no email automations');
    }

    @IsTest
    static void testAnalyzeRequiredUserTypesWithNullAutomation() {
        // Create a new automation without any related records
        Communication_Automation__c automation = new Communication_Automation__c();
        automation.Name = 'Test Null Automation';
        automation.Target_Object__c = 'VRNA__Policy__c';
        automation.Lifecycle_Stage__c = 'Onboarding';
        automation.Schedule_Frequency__c = 'Daily';
        automation.Is_Active__c = true;
        insert automation;

        // Query the automation to get it with empty related records
        automation = [
            SELECT Id, (SELECT Id FROM Email_Automations__r), (SELECT Id FROM Task_Automations__r)
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        Test.startTest();
        Set<String> requiredTypes = RI_CommAutomationAnalyzer.analyzeRequiredUserTypes(automation);
        Test.stopTest();

        System.assertEquals(0, requiredTypes.size(), 'Should return empty set when no automations');
    }
}
