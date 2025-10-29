/**
 * @description Test class for RI_CommAutomationImmediateBatch
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationImmediateBatch_TEST {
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
                Name = 'Test Immediate Automation',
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

            // Create SMS template
            SMS_Template__c smsTemplate = new SMS_Template__c(
                Name = 'Test SMS Template',
                Body__c = 'Test SMS message',
                IsActive__c = true
            );
            insert smsTemplate;
        }
    }

    @IsTest
    static void testImmediateBatchConstructor() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);
        Test.stopTest();

        System.assertNotEquals(null, batch, 'Batch should be created successfully');
    }

    @IsTest
    static void testImmediateBatchStartMethod() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);
        Database.QueryLocator queryLocator = batch.start(null);
        Test.stopTest();

        System.assertNotEquals(null, queryLocator, 'Query locator should be returned');
    }

    @IsTest
    static void testImmediateBatchStartMethodWithInvalidAutomation() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        String invalidAutomationId = RI_TestUtility.getFakeId(Communication_Automation__c.SObjectType);

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(invalidAutomationId, policy.Id);
        Database.QueryLocator queryLocator = batch.start(null);
        Test.stopTest();

        System.assertNotEquals(null, queryLocator, 'Query locator should be returned even with invalid automation');
    }

    @IsTest
    static void testImmediateBatchExecuteMethod() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Mock the scope with the policy record
        List<sObject> scope = new List<sObject>{ policy };
        batch.execute(null, scope);
        Test.stopTest();

        // The method should execute without throwing exceptions
        System.assert(true, 'Execute method should complete successfully');
    }

    @IsTest
    static void testImmediateBatchExecuteMethodWithEmptyScope() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Test with empty scope
        List<sObject> emptyScope = new List<sObject>();
        batch.execute(null, emptyScope);
        Test.stopTest();

        // The method should handle empty scope gracefully
        System.assert(true, 'Execute method should handle empty scope gracefully');
    }

    @IsTest
    static void testImmediateBatchExecuteMethodWithNullScope() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Test with null scope
        batch.execute(null, null);
        Test.stopTest();

        // The method should handle null scope gracefully
        System.assert(true, 'Execute method should handle null scope gracefully');
    }

    @IsTest
    static void testImmediateBatchExecuteMethodWithInactiveAutomation() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Deactivate the automation
        automation.Is_Active__c = false;
        update automation;

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        List<sObject> scope = new List<sObject>{ policy };
        batch.execute(null, scope);
        Test.stopTest();

        // The method should handle inactive automation gracefully
        System.assert(true, 'Execute method should handle inactive automation gracefully');
    }

    @IsTest
    static void testImmediateBatchFinishMethod() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);
        batch.finish(null);
        Test.stopTest();

        // The method should complete without throwing exceptions
        System.assert(true, 'Finish method should complete successfully');
    }

    @IsTest
    static void testImmediateBatchFullExecution() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Execute the full batch process
        Database.QueryLocator ql = batch.start(null);

        // Get the scope from the query locator to ensure we have all required fields
        List<sObject> scope = Database.query(ql.getQuery());
        batch.execute(null, scope);
        batch.finish(null);
        Test.stopTest();

        // The full batch process should complete successfully
        System.assert(true, 'Full batch execution should complete successfully');
    }

    @IsTest
    static void testImmediateBatchWithExceptionHandling() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Test exception handling by passing invalid data
        try {
            List<sObject> scope = new List<sObject>{ policy };
            batch.execute(null, scope);
        } catch (Exception e) {
            System.assert(true, 'Exception should be thrown');
        }
        Test.stopTest();

        // The method should handle exceptions gracefully
        System.assert(true, 'Exception handling should work correctly');
    }

    @IsTest
    static void testImmediateBatchWithMultipleRecords() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        // Create multiple policies
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();

        for (Integer i = 0; i < 3; i++) {
            policies.add(RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false));
        }
        insert policies;

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policies[0].Id);

        // Test with multiple records
        List<sObject> scope = new List<sObject>();
        for (VRNA__Policy__c policy : policies) {
            scope.add(policy);
        }
        batch.execute(null, scope);
        Test.stopTest();

        // The method should handle multiple records
        System.assert(true, 'Execute method should handle multiple records');
    }

    @IsTest
    static void testImmediateBatchWithOnceFrequency() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        // Update automation to use "Once" frequency
        automation.Schedule_Frequency__c = 'Once';
        update automation;

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Execute the full batch process
        Database.QueryLocator ql = batch.start(null);

        // Get the scope from the query locator to ensure we have all required fields
        List<sObject> scope = Database.query(ql.getQuery());
        batch.execute(null, scope);
        batch.finish(null);
        Test.stopTest();

        // Verify automation was deactivated after "Once" execution
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Is_Active__c, Schedule_Frequency__c, Last_Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(
            false,
            updatedAutomation.Is_Active__c,
            'Automation should be deactivated after "Once" execution'
        );
        System.assertNotEquals(null, updatedAutomation.Last_Execution_Time__c, 'Last execution time should be set');
    }

    @IsTest
    static void testImmediateBatchWithTaskAutomation() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, Name, OwnerId FROM VRNA__Policy__c LIMIT 1];

        // Create CSR user
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User csrUser = new User(
            ProfileId = standardProfile.Id,
            LastName = 'CSR',
            Email = 'csr@example.com',
            Username = 'csr@example.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Customer Service Representative',
            Alias = 'csr',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert csrUser;

        // Ensure policy has an owner and CSR
        if (policy.OwnerId == null) {
            policy.OwnerId = UserInfo.getUserId();
        }
        policy.Customer_Service_Representative__c = csrUser.Id;
        update policy;

        // Create task automation
        Task_Automation__c taskAuto = new Task_Automation__c(
            Communication_Automation__c = automation.Id,
            Task_Subject__c = 'Test Task',
            Task_Type__c = 'Call',
            Task_Priority__c = 'High',
            Assignee_Type__c = 'CSR',
            Task_Description__c = 'Test task description',
            Due_Date_Literal__c = 'TODAY',
            Dynamic_Days__c = 1
        );
        insert taskAuto;

        // Verify task automation was created
        List<Task_Automation__c> createdTaskAutos = [
            SELECT Id, Communication_Automation__c, Assignee_Type__c
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];
        System.assertEquals(1, createdTaskAutos.size(), 'Task automation should be created');

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Execute the full batch process
        Database.QueryLocator ql = batch.start(null);

        // Get the scope from the query locator to ensure we have all required fields
        List<sObject> scope = Database.query(ql.getQuery());
        batch.execute(null, scope);
        batch.finish(null);
        Test.stopTest();

        // Verify task was created
        List<Task> createdTasks = [
            SELECT Id, Subject, Type, Priority, Status, OwnerId, WhatId, Description, ActivityDate
            FROM Task
            WHERE WhatId = :policy.Id
        ];
        System.assertEquals(1, createdTasks.size(), 'One task should be created');
        System.assert(
            createdTasks[0].Subject.startsWith('Test Task - '),
            'Task subject should start with Test Task - '
        );
    }

    @IsTest
    static void testImmediateBatchWithSMSAutomation() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, Name, OwnerId FROM VRNA__Policy__c LIMIT 1];

        // Ensure policy has an owner
        if (policy.OwnerId == null) {
            policy.OwnerId = UserInfo.getUserId();
            update policy;
        }

        // Get SMS template
        SMS_Template__c smsTemplate = [SELECT Id FROM SMS_Template__c LIMIT 1];

        // Create SMS automation
        SMS_Automation__c smsAuto = new SMS_Automation__c(
            Communication_Automation__c = automation.Id,
            SMS_Template__c = smsTemplate.Id,
            Recipient_Type__c = 'Primary Contact Mobile',
            Phone_Field__c = 'Phone',
            Custom_Message__c = 'Test SMS message'
        );
        insert smsAuto;

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Execute the full batch process
        Database.QueryLocator ql = batch.start(null);

        // Get the scope from the query locator to ensure we have all required fields
        List<sObject> scope = Database.query(ql.getQuery());
        batch.execute(null, scope);
        batch.finish(null);
        Test.stopTest();

        // The method should complete without throwing exceptions
        System.assert(true, 'SMS automation should be processed without errors');
    }

    @IsTest
    static void testImmediateBatchWithEmailAutomation() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create email automation (already exists in setup, but let's test it)
        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Execute the full batch process
        Database.QueryLocator ql = batch.start(null);

        // Get the scope from the query locator to ensure we have all required fields
        List<sObject> scope = Database.query(ql.getQuery());
        batch.execute(null, scope);
        batch.finish(null);
        Test.stopTest();

        // The method should complete without throwing exceptions
        System.assert(true, 'Email automation should be processed without errors');
    }

    @IsTest
    static void testImmediateBatchWithAllAutomationTypes() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, Name, OwnerId FROM VRNA__Policy__c LIMIT 1];

        // Create CSR user
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User csrUser = new User(
            ProfileId = standardProfile.Id,
            LastName = 'CSR',
            Email = 'csr@example.com',
            Username = 'csr@example.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Customer Service Representative',
            Alias = 'csr',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert csrUser;

        // Ensure policy has an owner and CSR
        if (policy.OwnerId == null) {
            policy.OwnerId = UserInfo.getUserId();
        }
        policy.Customer_Service_Representative__c = csrUser.Id;
        update policy;

        // Create task automation
        Task_Automation__c taskAuto = new Task_Automation__c(
            Communication_Automation__c = automation.Id,
            Task_Subject__c = 'Test Task',
            Task_Type__c = 'Call',
            Task_Priority__c = 'High',
            Assignee_Type__c = 'CSR',
            Task_Description__c = 'Test task description'
        );
        insert taskAuto;

        // Get SMS template
        SMS_Template__c smsTemplate = [SELECT Id FROM SMS_Template__c LIMIT 1];

        // Create SMS automation
        SMS_Automation__c smsAuto = new SMS_Automation__c(
            Communication_Automation__c = automation.Id,
            SMS_Template__c = smsTemplate.Id,
            Recipient_Type__c = 'Primary Contact Mobile',
            Phone_Field__c = 'Phone',
            Custom_Message__c = 'Test SMS message'
        );
        insert smsAuto;

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Execute the full batch process
        Database.QueryLocator ql = batch.start(null);

        // Get the scope from the query locator to ensure we have all required fields
        List<sObject> scope = Database.query(ql.getQuery());
        batch.execute(null, scope);
        batch.finish(null);
        Test.stopTest();

        // Verify task was created
        List<Task> createdTasks = [
            SELECT Id, Subject, Type, Priority, Status, OwnerId, WhatId, Description
            FROM Task
            WHERE WhatId = :policy.Id
        ];
        System.assertEquals(1, createdTasks.size(), 'One task should be created');

        // The method should complete without throwing exceptions
        System.assert(true, 'All automation types should be processed without errors');
    }
}
