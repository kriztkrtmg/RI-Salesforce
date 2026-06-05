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

            // Create test automation using RI_TestUtility
            Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
                'Test Analyzer Automation',
                'VRNA__Policy__c'
            );
            testAutomation.Where_Clause__c = 'Id = \'' + testPolicy.Id + '\'';
            insert testAutomation;

            // Create email automation using RI_TestUtility
            Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
            emailAuto.Email_Template__c = 'test-template-id';
            emailAuto.Sender_Type__c = 'PrimaryProducer';
            emailAuto.Contact_Field__c = 'Primary_Contact__c';
            insert emailAuto;

            // Skip SMS automation creation for analyzer tests - not needed for testing analysis logic

            // Create task automation using RI_TestUtility
            Task_Automation__c taskAuto = RI_TestUtility.createTaskAutomation(testAutomation.Id);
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
        System.assert(
            requiredTypes.contains('AccountManager'),
            'Should also require AccountManager (PrimaryProducer co-requires it for the House fallback)'
        );
        System.assertEquals(2, requiredTypes.size(), 'Should require PrimaryProducer and AccountManager');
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
        System.assert(
            requiredTypes.contains('AccountManager'),
            'Should also require AccountManager (PrimaryProducer co-requires it for the House fallback)'
        );
        System.assertEquals(2, requiredTypes.size(), 'Should require PrimaryProducer and AccountManager');
    }

    @IsTest
    static void testAnalyzeRequiredUserTypesForTaskAutomationsWithMultipleTypes() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create additional task automations with different assignee types using RI_TestUtility
        List<Task_Automation__c> additionalTasks = new List<Task_Automation__c>();

        Task_Automation__c taskAuto1 = RI_TestUtility.createTaskAutomation(automation.Id);
        taskAuto1.Task_Subject__c = 'Test Task 1';
        taskAuto1.Assignee_Type__c = 'Account Manager';
        additionalTasks.add(taskAuto1);

        Task_Automation__c taskAuto2 = RI_TestUtility.createTaskAutomation(automation.Id);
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
        System.assert(
            requiredTypes.contains('AccountManager'),
            'Should also require AccountManager (PrimaryProducer co-requires it for the House fallback)'
        );
        System.assertEquals(2, requiredTypes.size(), 'Should require PrimaryProducer and AccountManager');
    }

    @IsTest
    static void testAnalyzeRequiredUserTypesForEmailAutomationsWithMultipleTypes() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create additional email automation with different types using RI_TestUtility
        Email_Automation__c additionalEmail = RI_TestUtility.createEmailAutomation(automation.Id, null);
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
        // Create a new automation without any email automations using RI_TestUtility
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Test No Email Automation',
            'VRNA__Policy__c'
        );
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
        // Create a new automation without any email automations using RI_TestUtility
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Test No Email Automation 2',
            'VRNA__Policy__c'
        );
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
        // Create a new automation without any related records using RI_TestUtility
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Test Null Automation',
            'VRNA__Policy__c'
        );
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
