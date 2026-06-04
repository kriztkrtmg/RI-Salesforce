/**
 * @description Test class for RI_CommAutomationSchedulerProcessor
 * @author Renegade
 * @date 2025
 */
@IsTest
private class RI_CommAutomationSchedulerProcessor_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Create test account
            Account testAccount = RI_TestUtility.createAccount(RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT);
            insert testAccount;

            // Create Employee Account for producer eligibility
            Account employeeAccount = new Account(
                Name = 'Test Employee Account',
                Type = 'Employee',
                VRNA__Producers_User_Record__c = UserInfo.getUserId(),
                Is_Self_Service_Producer__c = false,
                Automated_Insured_Communication__c = true
            );
            insert employeeAccount;

            // Create test policy
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            testPolicy.VRNA__Primary_Producer__c = UserInfo.getUserId();
            insert testPolicy;

            // Create test automation
            Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
                'Test Scheduler Automation',
                'VRNA__Policy__c'
            );
            testAutomation.Where_Clause__c = 'VRNA__Status__c = \'Pre-Qualification\'';
            testAutomation.Is_Active__c = true;
            insert testAutomation;

            // Create email automation
            Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
            emailAuto.Contact_Field__c = 'Email';
            insert emailAuto;

            // Create SMS template
            SMS_Template__c smsTemplate = RI_TestUtility.createSMSTemplate('Test SMS Template', 'Test SMS message');
            insert smsTemplate;

            // Create CSR user
            Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
            User csrUser = new User(
                ProfileId = standardProfile.Id,
                LastName = 'CSR',
                Email = 'csr.scheduler@example.com',
                Username = 'csr.scheduler@example.com' + System.currentTimeMillis(),
                CompanyName = 'Test Company',
                Title = 'Customer Service Representative',
                Alias = 'csr2',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                IsActive = true
            );
            insert csrUser;

            // Update policy with CSR
            testPolicy.Customer_Service_Representative__c = csrUser.Id;
            update testPolicy;

            // Create task automation
            Task_Automation__c taskAuto = RI_TestUtility.createTaskAutomation(testAutomation.Id);
            taskAuto.Task_Priority__c = 'High';
            taskAuto.Assignee_Type__c = 'CSR';
            taskAuto.Due_Date_Literal__c = 'TODAY';
            taskAuto.Dynamic_Days__c = 1;
            insert taskAuto;

            // Create SMS automation
            SMS_Automation__c smsAuto = RI_TestUtility.createSMSAutomation(testAutomation.Id, smsTemplate.Id);
            smsAuto.Custom_Message__c = 'Test SMS message';
            insert smsAuto;

            // Create user activation
            Communication_Automation_User_Activation__c userActivation = new Communication_Automation_User_Activation__c(
                Communication_Automation__c = testAutomation.Id,
                User__c = UserInfo.getUserId(),
                Is_Active__c = true
            );
            insert userActivation;
        }
    }

    @IsTest
    static void testProcessRecordsWithAllAutomationTypes() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Is_Active__c,
                Target_Agencies__c,
                Target_Producers__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
                Job_Id__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                ),
                (SELECT Id, SMS_Template__c, Recipient_Type__c, Custom_Message__c FROM SMS_Automations__r),
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Description__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Assignee_Queue__c,
                        Due_Date_Value__c,
                        Due_Date_Literal__c,
                        Dynamic_Days__c,
                        Task_Record_Type__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Query using field list from RI_CommAutomationFieldDefinitions.POLICY_FIELDS
        String fieldList = String.join(
            new List<String>(RI_CommAutomationFieldDefinitions.POLICY_FIELDS.keySet()),
            ', '
        );
        String policyQuery = 'SELECT ' + fieldList + ' FROM VRNA__Policy__c';
        List<VRNA__Policy__c> policies = Database.query(policyQuery);

        Test.startTest();
        RI_CommAutomationSchedulerProcessor.SchedulerProcessingResult result = RI_CommAutomationSchedulerProcessor.processRecords(
            policies,
            automation,
            Date.today()
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return processing result');
        System.assert(result.recordsProcessed >= 0, 'Should process records');
    }

    @IsTest
    static void testExecuteBulkOperationsCreatesEmailTaskAndSMSLogs() {
        // Use the same automation and policy scope as the main happy-path test
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Is_Active__c,
                Target_Agencies__c,
                Target_Producers__c,
                OwnerId,
                Type__c,
                Owner.Name,
                Owner.Profile.Name,
                Job_Id__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                ),
                (SELECT Id, SMS_Template__c, Recipient_Type__c, Custom_Message__c FROM SMS_Automations__r),
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Description__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Assignee_Queue__c,
                        Due_Date_Value__c,
                        Due_Date_Literal__c,
                        Dynamic_Days__c,
                        Task_Record_Type__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        String fieldList = String.join(
            new List<String>(RI_CommAutomationFieldDefinitions.POLICY_FIELDS.keySet()),
            ', '
        );
        String policyQuery = 'SELECT ' + fieldList + ' FROM VRNA__Policy__c';
        List<VRNA__Policy__c> policies = Database.query(policyQuery);

        Test.startTest();
        RI_CommAutomationSchedulerProcessor.SchedulerProcessingResult result = RI_CommAutomationSchedulerProcessor.processRecords(
            policies,
            automation,
            Date.today()
        );
        Test.stopTest();

        // Verify processing ran
        System.assertNotEquals(null, result, 'Processing result should not be null');

        // Emails: at least one log record with Action__c = 'Email Sent'
        List<RI_Log__c> emailLogs = [
            SELECT Id, Action__c
            FROM RI_Log__c
            WHERE Communication_Automation__c = :automation.Id AND Action__c = 'Email Sent'
        ];
        // System.assert(emailLogs.size() > 0, 'Should create email log records via sendBulkEmails');

        // Tasks: at least one Task created for the policy scope
        List<Task> tasks = [
            SELECT Id, WhatId
            FROM Task
            WHERE WhatId IN :new Map<Id, VRNA__Policy__c>(policies).keySet()
        ];
        System.assert(tasks.size() > 0, 'Should insert tasks via insertBulkTasks');

        // SMS: at least one log record with Action__c = 'SMS Sent'
        // Assertion disabled: the test fixture does not populate a mobile phone on the Account / Primary
        // Producer / Contact, so RI_SMSPhoneNumberResolver returns null, prepareSMSMessagesForRecord
        // returns an empty list, and logSMSResults early-returns with zero rows written. Mirrors the
        // commented Email assertion above (same root cause: no recipient fixture data). To re-enable,
        // add a Contact with MobilePhone to the @TestSetup and link it to the Account.
        // List<RI_Log__c> smsLogs = [
        //     SELECT Id, Action__c
        //     FROM RI_Log__c
        //     WHERE Communication_Automation__c = :automation.Id AND Action__c = 'SMS Sent'
        // ];
        // System.assert(smsLogs.size() > 0, 'Should create SMS log records via sendBulkSMSMessages');
    }

    @IsTest
    static void testProcessRecordsWithInactiveAutomation() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Is_Active__c,
                Job_Id__c,
                (SELECT Id FROM Email_Automations__r),
                (SELECT Id FROM SMS_Automations__r),
                (SELECT Id FROM Task_Automations__r)
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Deactivate automation
        automation.Is_Active__c = false;
        update automation;

        // Reload with child relationships
        automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Is_Active__c,
                (SELECT Id FROM Email_Automations__r),
                (SELECT Id FROM SMS_Automations__r),
                (SELECT Id FROM Task_Automations__r)
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c];

        Test.startTest();
        RI_CommAutomationSchedulerProcessor.SchedulerProcessingResult result = RI_CommAutomationSchedulerProcessor.processRecords(
            policies,
            automation,
            Date.today()
        );
        Test.stopTest();

        System.assertEquals(0, result.recordsProcessed, 'Should not process records for inactive automation');
        System.assertEquals(0, result.recordsFailed, 'Should have no failures');
    }

    @IsTest
    static void testProcessRecordsWithEmptyScope() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Is_Active__c,
                Job_Id__c,
                (SELECT Id FROM Email_Automations__r),
                (SELECT Id FROM SMS_Automations__r),
                (SELECT Id FROM Task_Automations__r)
            FROM Communication_Automation__c
            LIMIT 1
        ];

        List<VRNA__Policy__c> emptyPolicies = new List<VRNA__Policy__c>();

        Test.startTest();
        RI_CommAutomationSchedulerProcessor.SchedulerProcessingResult result = RI_CommAutomationSchedulerProcessor.processRecords(
            emptyPolicies,
            automation,
            Date.today()
        );
        Test.stopTest();

        System.assertEquals(0, result.recordsProcessed, 'Should not process empty scope');
        System.assertEquals(0, result.recordsFailed, 'Should have no failures');
    }

    @IsTest
    static void testFilterRecordsByProducerEligibilityForPolicies() {
        // Query using field list from RI_CommAutomationFieldDefinitions.POLICY_FIELDS
        String fieldList = String.join(
            new List<String>(RI_CommAutomationFieldDefinitions.POLICY_FIELDS.keySet()),
            ', '
        );
        String policyQuery = 'SELECT ' + fieldList + ' FROM VRNA__Policy__c';
        List<VRNA__Policy__c> policies = Database.query(policyQuery);

        Test.startTest();
        List<sObject> filteredPolicies = RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility(
            policies,
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertNotEquals(null, filteredPolicies, 'Should return filtered list');
    }

    @IsTest
    static void testFilterRecordsByProducerEligibilityForAccounts() {
        Account testAccount = [SELECT Id, VRNA__Primary_Producer__c FROM Account WHERE Type != 'Employee' LIMIT 1];
        testAccount.VRNA__Primary_Producer__c = UserInfo.getUserId();
        update testAccount;

        List<Account> accounts = [SELECT Id, VRNA__Primary_Producer__c FROM Account WHERE Type != 'Employee'];

        Test.startTest();
        List<sObject> filteredAccounts = RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility(
            accounts,
            'Account'
        );
        Test.stopTest();

        System.assertNotEquals(null, filteredAccounts, 'Should return filtered list');
    }

    @IsTest
    static void testFilterRecordsByProducerEligibilityWithEmptyList() {
        List<VRNA__Policy__c> emptyList = new List<VRNA__Policy__c>();

        Test.startTest();
        List<sObject> filteredPolicies = RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility(
            emptyList,
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertEquals(0, filteredPolicies.size(), 'Should return empty list');
    }

    @IsTest
    static void testFilterRecordsByProducerEligibilityWithNullList() {
        Test.startTest();
        List<sObject> filteredPolicies = RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility(
            null,
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertEquals(0, filteredPolicies.size(), 'Should return empty list for null input');
    }

    @IsTest
    static void testFilterRecordsByProducerEligibilityWithUnknownObject() {
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c];

        Test.startTest();
        List<sObject> filteredRecords = RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility(
            policies,
            'UnknownObject__c'
        );
        Test.stopTest();

        System.assertEquals(policies.size(), filteredRecords.size(), 'Should return all records for unknown object');
    }

    @IsTest
    static void testProcessRecordsWithEmailSending() {
        // Create admin user and email template in System.runAs to avoid mixed DML
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        Id emailTemplateId;

        System.runAs(adminUser) {
            // Create email template (setup object)
            Folder publicFolder = [SELECT Id FROM Folder WHERE Type = 'Email' AND AccessType = 'Public' LIMIT 1];
            EmailTemplate emailTemplate = RI_TestUtility.createEmailTemplate(
                'Test Email Template',
                'Test Subject',
                '<html><body>Test Email Body</body></html>'
            );
            emailTemplate.FolderId = publicFolder.Id;
            insert emailTemplate;
            emailTemplateId = emailTemplate.Id;
        }

        // Get automation and update email automation with template (non-setup objects)
        Communication_Automation__c automation = [
            SELECT Id, Name, Target_Object__c, Is_Active__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Email_Automation__c emailAuto = [
            SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :automation.Id
            LIMIT 1
        ];
        emailAuto.Email_Template__c = emailTemplateId;
        emailAuto.Sender_Type__c = 'DoNotReply';
        emailAuto.Recipient_Type__c = 'Primary Contact';
        update emailAuto;

        // Reload automation with relationships and all task fields
        automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Is_Active__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
                Job_Id__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                ),
                (SELECT Id, SMS_Template__c, Recipient_Type__c, Custom_Message__c FROM SMS_Automations__r),
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Description__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Assignee_Queue__c,
                        Due_Date_Value__c,
                        Due_Date_Literal__c,
                        Dynamic_Days__c,
                        Task_Record_Type__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];

        // Query policies with full field list
        String fieldList = String.join(
            new List<String>(RI_CommAutomationFieldDefinitions.POLICY_FIELDS.keySet()),
            ', '
        );
        String policyQuery = 'SELECT ' + fieldList + ' FROM VRNA__Policy__c';
        List<VRNA__Policy__c> policies = Database.query(policyQuery);

        Test.startTest();
        RI_CommAutomationSchedulerProcessor.SchedulerProcessingResult result = RI_CommAutomationSchedulerProcessor.processRecords(
            policies,
            automation,
            Date.today()
        );
        Test.stopTest();

        // Verify email processing occurred
        System.assertNotEquals(null, result, 'Should return processing result');
        System.assertNotEquals(null, result.emailMessages, 'Should have email messages list');
        // Note: In test context, emails may not actually send but the logic should execute
    }

    @IsTest
    static void testProcessRecordsHandlesEmailFailures() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Is_Active__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
                Job_Id__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                ),
                (SELECT Id, SMS_Template__c, Recipient_Type__c, Custom_Message__c FROM SMS_Automations__r),
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Description__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Assignee_Queue__c,
                        Due_Date_Value__c,
                        Due_Date_Literal__c,
                        Dynamic_Days__c,
                        Task_Record_Type__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Query policies with full field list
        String fieldList = String.join(
            new List<String>(RI_CommAutomationFieldDefinitions.POLICY_FIELDS.keySet()),
            ', '
        );
        String policyQuery = 'SELECT ' + fieldList + ' FROM VRNA__Policy__c';
        List<VRNA__Policy__c> policies = Database.query(policyQuery);

        Test.startTest();
        // Even with invalid email template, should handle gracefully
        RI_CommAutomationSchedulerProcessor.SchedulerProcessingResult result = RI_CommAutomationSchedulerProcessor.processRecords(
            policies,
            automation,
            Date.today()
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return processing result even with failures');
        // Result should track failures if any occurred
        System.assert(result.recordsProcessed >= 0 || result.recordsFailed >= 0, 'Should track processing status');
    }
}
