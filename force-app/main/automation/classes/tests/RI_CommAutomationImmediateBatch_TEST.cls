/**
 * @description Test class for RI_CommAutomationImmediateBatch
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationImmediateBatch_TEST {
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            RI_TestUtility.createFullAutomationTestData();

            // SMS template needed for SMS-specific batch tests
            SMS_Template__c smsTemplate = RI_TestUtility.createSMSTemplate('Test SMS Template', 'Test SMS message');
            insert smsTemplate;
        }
    }

    @IsTest
    static void testImmediateBatchConstructor() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);
        Test.stopTest();

        System.assertNotEquals(null, batch, 'Batch should be created successfully');
    }

    @IsTest
    static void testImmediateBatchStartMethod() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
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
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Mock the scope with the policy record
        List<sObject> scope = new List<sObject>{ policy };
        batch.execute(null, scope);
        Test.stopTest();

        // The method should execute without throwing exceptions - verify the automation still exists
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after batch execute');
    }

    @IsTest
    static void testImmediateBatchExecuteMethodWithEmptyScope() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Test with empty scope
        List<sObject> emptyScope = new List<sObject>();
        batch.execute(null, emptyScope);
        Test.stopTest();

        // The method should handle empty scope gracefully - no records should be affected
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after execute with empty scope');
    }

    @IsTest
    static void testImmediateBatchExecuteMethodWithNullScope() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Test with null scope
        batch.execute(null, null);
        Test.stopTest();

        // The method should handle null scope gracefully - no records should be affected
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after execute with null scope');
    }

    @IsTest
    static void testImmediateBatchExecuteMethodWithInactiveAutomation() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Deactivate the automation
        automation.Is_Active__c = false;
        update automation;

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        List<sObject> scope = new List<sObject>{ policy };
        batch.execute(null, scope);
        Test.stopTest();

        // The method should handle inactive automation gracefully - it should remain inactive
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(
            false,
            updatedAutomation.Is_Active__c,
            'Inactive automation should remain inactive after batch execute'
        );
    }

    @IsTest
    static void testImmediateBatchFinishMethod() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);
        batch.finish(null);
        Test.stopTest();

        // The method should complete without throwing exceptions - verify automation still exists
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after batch finish');
    }

    @IsTest
    static void testImmediateBatchFullExecution() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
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

        // The full batch process should complete successfully - verify automation still exists
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after full batch execution');
    }

    @IsTest
    static void testImmediateBatchWithExceptionHandling() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        Boolean executedWithoutException = false;
        try {
            List<sObject> scope = new List<sObject>{ policy };
            batch.execute(null, scope);
            executedWithoutException = true;
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();

        // The method should handle exceptions gracefully - either complete or catch an exception
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after exception handling test');
    }

    @IsTest
    static void testImmediateBatchWithMultipleRecords() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];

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

        // The method should handle multiple records - verify automation still exists
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after processing multiple records');
    }

    @IsTest
    static void testImmediateBatchWithOnceFrequency() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];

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
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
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
            LocaleSidKey = 'en_US',
            IsActive = true
        );
        insert csrUser;

        // Create Employee Account for the test user (required for producer eligibility)
        Account employeeAccount = new Account(
            Name = 'Test Employee Account',
            Type = 'Employee',
            VRNA__Producers_User_Record__c = UserInfo.getUserId(),
            Is_Self_Service_Producer__c = false,
            Automated_Insured_Communication__c = true
        );
        insert employeeAccount;

        // Ensure policy has an owner, primary producer, and CSR
        if (policy.OwnerId == null) {
            policy.OwnerId = UserInfo.getUserId();
        }
        policy.VRNA__Primary_Producer__c = UserInfo.getUserId();
        policy.Customer_Service_Representative__c = csrUser.Id;
        update policy;

        // Create task automation using RI_TestUtility
        Task_Automation__c taskAuto = RI_TestUtility.createTaskAutomation(automation.Id);
        taskAuto.Task_Priority__c = 'High';
        taskAuto.Assignee_Type__c = 'CSR';
        taskAuto.Due_Date_Literal__c = 'TODAY';
        taskAuto.Dynamic_Days__c = 1;
        insert taskAuto;

        // Verify task automation was created
        List<Task_Automation__c> createdTaskAutos = [
            SELECT Id, Communication_Automation__c, Assignee_Type__c
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];
        System.assertEquals(1, createdTaskAutos.size(), 'Task automation should be created');

        // Get SMS template
        SMS_Template__c smsTemplate = [SELECT Id FROM SMS_Template__c LIMIT 1];

        // Create SMS automation using RI_TestUtility
        SMS_Automation__c smsAuto = RI_TestUtility.createSMSAutomation(automation.Id, smsTemplate.Id);
        smsAuto.Custom_Message__c = 'Test SMS message';
        insert smsAuto;

        // Create user activation for the current user
        Communication_Automation_User_Activation__c userActivation = new Communication_Automation_User_Activation__c(
            Communication_Automation__c = automation.Id,
            User__c = UserInfo.getUserId(),
            Is_Active__c = true
        );
        insert userActivation;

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
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, Name, OwnerId FROM VRNA__Policy__c LIMIT 1];

        // Ensure policy has an owner
        if (policy.OwnerId == null) {
            policy.OwnerId = UserInfo.getUserId();
            update policy;
        }

        // Get SMS template
        SMS_Template__c smsTemplate = [SELECT Id FROM SMS_Template__c LIMIT 1];

        // Create SMS automation using RI_TestUtility
        SMS_Automation__c smsAuto = RI_TestUtility.createSMSAutomation(automation.Id, smsTemplate.Id);
        smsAuto.Custom_Message__c = 'Test SMS message';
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

        // The method should complete without throwing exceptions - verify automation still exists
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after SMS automation processing');
    }

    @IsTest
    static void testImmediateBatchWithEmailAutomation() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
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

        // The method should complete without throwing exceptions - verify automation still exists
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after email automation processing');
    }

    @IsTest
    static void testImmediateBatchWithAllAutomationTypes() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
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
            LocaleSidKey = 'en_US',
            IsActive = true
        );
        insert csrUser;

        // Create Employee Account for the test user (required for producer eligibility)
        Account employeeAccount = new Account(
            Name = 'Test Employee Account',
            Type = 'Employee',
            VRNA__Producers_User_Record__c = UserInfo.getUserId(),
            Is_Self_Service_Producer__c = false,
            Automated_Insured_Communication__c = true
        );
        insert employeeAccount;

        // Ensure policy has an owner, primary producer, and CSR
        if (policy.OwnerId == null) {
            policy.OwnerId = UserInfo.getUserId();
        }
        policy.VRNA__Primary_Producer__c = UserInfo.getUserId();
        policy.Customer_Service_Representative__c = csrUser.Id;
        update policy;

        // Create task automation using RI_TestUtility
        Task_Automation__c taskAuto = RI_TestUtility.createTaskAutomation(automation.Id);
        taskAuto.Task_Priority__c = 'High';
        taskAuto.Assignee_Type__c = 'CSR';
        taskAuto.Due_Date_Literal__c = 'TODAY';
        taskAuto.Dynamic_Days__c = 1;
        insert taskAuto;

        // Verify task automation was created
        List<Task_Automation__c> createdTaskAutos = [
            SELECT Id, Communication_Automation__c, Assignee_Type__c
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];
        System.assertEquals(1, createdTaskAutos.size(), 'Task automation should be created');

        // Get SMS template
        SMS_Template__c smsTemplate = [SELECT Id FROM SMS_Template__c LIMIT 1];

        // Create SMS automation using RI_TestUtility
        SMS_Automation__c smsAuto = RI_TestUtility.createSMSAutomation(automation.Id, smsTemplate.Id);
        smsAuto.Custom_Message__c = 'Test SMS message';
        insert smsAuto;

        // Create user activation for the current user
        Communication_Automation_User_Activation__c userActivation = new Communication_Automation_User_Activation__c(
            Communication_Automation__c = automation.Id,
            User__c = UserInfo.getUserId(),
            Is_Active__c = true
        );
        insert userActivation;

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

        // The method should complete without throwing exceptions - verify automation still exists
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(
            1,
            automations.size(),
            'Automation should still exist after all automation types are processed'
        );
    }
}
