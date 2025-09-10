@isTest
private class RI_CommAutomationTaskHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account', Automated_Insured_Communication__c = true);
        insert testAccount;

        // Create test contact
        Contact testContact = new Contact(
            AccountId = testAccount.Id,
            FirstName = 'Test',
            LastName = 'Contact',
            Email = 'test@example.com'
        );
        insert testContact;

        // Create test user for producer
        Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User producerUser = new User(
            ProfileId = producerProfile.Id,
            LastName = 'Producer',
            Email = 'producer@example.com',
            Username = 'producer@example.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Producer',
            Alias = 'prod',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert producerUser;

        // Create test user for account manager
        User accountManagerUser = new User(
            ProfileId = producerProfile.Id,
            LastName = 'AccountManager',
            Email = 'am@example.com',
            Username = 'am@example.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Account Manager',
            Alias = 'am',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert accountManagerUser;

        // Update account with account manager
        testAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        update testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Primary_Producer__c = producerUser.Id,
            OwnerId = UserInfo.getUserId()
        );
        insert testPolicy;

        // Create test automation
        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Task Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Execution_Time__c = Datetime.now().addDays(1),
            Lifecycle_Stage__c = 'Prospective'
        );
        insert testAutomation;

        // Create test task automation
        Task_Automation__c testTaskAuto = new Task_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Task_Subject__c = 'Test Task',
            Task_Type__c = 'Call',
            Task_Priority__c = 'High',
            Assignee_Type__c = 'Account Owner',
            Task_Description__c = 'Test task description'
        );
        insert testTaskAuto;
    }

    @isTest
    static void testProcessTaskAutomation() {
        // Get test data
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Task_Subject__c, Task_Type__c, Task_Priority__c, Assignee_Type__c, Task_Description__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id, OwnerId FROM VRNA__Policy__c LIMIT 1];

        // Test task automation processing
        Test.startTest();
        Boolean result = RI_CommAutomationTaskHelper.processTaskAutomation(policy, automation, null);
        Test.stopTest();

        // Verify task was created
        System.assertEquals(true, result, 'Task automation should succeed');

        List<Task> createdTasks = [
            SELECT Id, Subject, Type, Priority, Status, OwnerId, WhatId, Description, ActivityDate
            FROM Task
            WHERE WhatId = :policy.Id
        ];
        System.assertEquals(1, createdTasks.size(), 'One task should be created');

        Task createdTask = createdTasks[0];
        System.assertEquals('Test Task', createdTask.Subject, 'Task subject should match');
        System.assertEquals('Call', createdTask.Type, 'Task type should match');
        System.assertEquals('High', createdTask.Priority, 'Task priority should match');
        System.assertEquals('Not Started', createdTask.Status, 'Task status should be Not Started');
        System.assertEquals(policy.OwnerId, createdTask.OwnerId, 'Task owner should be record owner');
        System.assertEquals(policy.Id, createdTask.WhatId, 'Task WhatId should be policy ID');
        System.assertEquals('Test task description', createdTask.Description, 'Task description should match');
        System.assertEquals(Date.today().addDays(1), createdTask.ActivityDate, 'Task due date should be tomorrow');
    }

    @isTest
    static void testGetTaskTypeOptions() {
        Test.startTest();
        List<Map<String, String>> options = RI_CommAutomationTaskHelper.getTaskTypeOptions();
        Test.stopTest();

        System.assertEquals(4, options.size(), 'Should return 4 task type options');
        System.assertEquals('Call', options[0].get('value'), 'First option should be Call');
    }

    @isTest
    static void testGetTaskPriorityOptions() {
        Test.startTest();
        List<Map<String, String>> options = RI_CommAutomationTaskHelper.getTaskPriorityOptions();
        Test.stopTest();

        System.assertEquals(3, options.size(), 'Should return 3 priority options');
        System.assertEquals('Normal', options[1].get('value'), 'Second option should be Normal');
    }

    @isTest
    static void testGetAssigneeTypeOptions() {
        Test.startTest();
        List<Map<String, String>> options = RI_CommAutomationTaskHelper.getAssigneeTypeOptions();
        Test.stopTest();

        System.assertEquals(6, options.size(), 'Should return 6 assignee type options');
        System.assertEquals('Primary Producer', options[1].get('value'), 'Second option should be Primary Producer');
        System.assertEquals('Account Manager', options[2].get('value'), 'Third option should be Account Manager');
        System.assertEquals('CSR', options[3].get('value'), 'Fourth option should be CSR');
    }

    @isTest
    static void testProcessTaskAutomationWithNoTaskAutomations() {
        // Get test data
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        // Delete task automation to test no tasks scenario
        List<Task_Automation__c> taskAutos = [
            SELECT Id
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];
        delete taskAutos;

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Test task automation processing when no tasks configured
        Test.startTest();
        Boolean result = RI_CommAutomationTaskHelper.processTaskAutomation(policy, automation, null);
        Test.stopTest();

        // Verify no task was created
        System.assertEquals(true, result, 'Task automation should succeed when no tasks configured');

        List<Task> createdTasks = [SELECT Id FROM Task WHERE WhatId = :policy.Id];
        System.assertEquals(0, createdTasks.size(), 'No task should be created when no tasks configured');
    }

    @isTest
    static void testProcessTaskAutomationWithException() {
        // Get test data
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT Id, Task_Subject__c, Task_Type__c, Task_Priority__c, Assignee_Type__c, Task_Description__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Set invalid assignee type to cause exception
        Task_Automation__c taskAuto = automation.Task_Automations__r[0];
        taskAuto.Assignee_Type__c = 'Invalid Type';
        update taskAuto;

        // Test task automation processing with exception
        Test.startTest();
        Boolean result = RI_CommAutomationTaskHelper.processTaskAutomation(policy, automation, null);
        Test.stopTest();

        // Verify task automation failed
        System.assertEquals(false, result, 'Task automation should fail with invalid assignee type');

        List<Task> createdTasks = [SELECT Id FROM Task WHERE WhatId = :policy.Id];
        System.assertEquals(0, createdTasks.size(), 'No task should be created when automation fails');
    }
}
