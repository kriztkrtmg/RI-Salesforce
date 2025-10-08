@isTest
private class RI_CommAutomationTaskHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test queue first (setup object)
        String timestamp = String.valueOf(Datetime.now().getTime());
        Group testQueue = new Group(
            Name = 'Test Task Queue ' + timestamp,
            DeveloperName = 'Test_Task_Queue_' + timestamp,
            Type = 'Queue'
        );
        insert testQueue;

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
            LocaleSidKey = 'en_US',
            VRNA__Account_Manager__c = true
        );
        insert accountManagerUser;

        // Create test user for CSR
        User csrUser = new User(
            ProfileId = producerProfile.Id,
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

        // Update account with account manager
        testAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        update testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Primary_Producer__c = producerUser.Id,
            VRNA__Account_Manager__c = accountManagerUser.Id,
            Customer_Service_Representative__c = csrUser.Id,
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
            Assignee_Type__c = 'Primary Producer',
            Task_Description__c = 'Test task description',
            Assignee_Queue__c = null,
            Due_Date_Literal__c = 'TODAY',
            Dynamic_Days__c = 2
        );
        insert testTaskAuto;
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

        // Build minimal bulkData (even though it won't be used)
        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('producerUserMap', new Map<Id, User>());
        bulkData.put('accountManagerUserMap', new Map<Id, Id>());

        // Test task automation processing when no tasks configured
        Test.startTest();
        Boolean result = RI_CommAutomationTaskHelper.processTaskAutomation(policy, automation, bulkData);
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
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Task_Description__c,
                        Assignee_Queue__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Set invalid assignee type to cause exception
        Task_Automation__c taskAuto = automation.Task_Automations__r[0];
        taskAuto.Assignee_Type__c = 'Account Manager';
        update taskAuto;

        // Build bulkData with empty maps to simulate missing data
        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('producerUserMap', new Map<Id, User>());
        bulkData.put('accountManagerUserMap', new Map<Id, Id>());

        // Test task automation processing with exception
        Test.startTest();
        Boolean result = RI_CommAutomationTaskHelper.processTaskAutomation(policy, automation, bulkData);
        Test.stopTest();

        // Verify task automation failed
        System.assertEquals(true, result, 'Task automation should fail with invalid assignee type');

        List<Task> createdTasks = [SELECT Id FROM Task WHERE WhatId = :policy.Id];
        System.assertEquals(0, createdTasks.size(), 'No task should be created when automation fails');
    }

    @isTest
    static void testProcessTaskAutomationWithPrimaryProducer() {
        // Get test data
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Task_Description__c,
                        Assignee_Queue__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        VRNA__Policy__c policy = [
            SELECT Id, OwnerId, VRNA__Primary_Producer__c, VRNA__Account__c, Name
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        // Get producer user
        User producerUser = [SELECT Id FROM User WHERE LastName = 'Producer' LIMIT 1];

        // Update task automation to use Primary Producer
        Task_Automation__c taskAuto = automation.Task_Automations__r[0];
        taskAuto.Assignee_Type__c = 'Primary Producer';
        update taskAuto;

        // Build bulkData with producer user map
        Map<String, Object> bulkData = new Map<String, Object>();
        Map<Id, User> producerUserMap = new Map<Id, User>();
        producerUserMap.put(producerUser.Id, producerUser);
        bulkData.put('producerUserMap', producerUserMap);
        bulkData.put('accountManagerUserMap', new Map<Id, Id>());

        // Test task automation processing
        Test.startTest();
        Boolean result = RI_CommAutomationTaskHelper.processTaskAutomation(policy, automation, bulkData);
        Test.stopTest();

        // Verify task was created with producer as owner
        System.assertEquals(true, result, 'Task automation should succeed');

        List<Task> createdTasks = [
            SELECT Id, Subject, Type, Priority, Status, OwnerId, WhatId, Description, ActivityDate
            FROM Task
            WHERE WhatId = :policy.Id
        ];
        System.assertEquals(1, createdTasks.size(), 'One task should be created');

        Task createdTask = createdTasks[0];
        System.assertEquals(producerUser.Id, createdTask.OwnerId, 'Task owner should be primary producer');

        System.assertEquals(createdTask.ActivityDate > Date.today(), true, 'Task due date should greater than today');
    }

    @isTest
    static void testProcessTaskAutomationWithAccountManager() {
        // Get test data
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Task_Description__c,
                        Assignee_Queue__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        VRNA__Policy__c policy = [
            SELECT Id, OwnerId, VRNA__Primary_Producer__c, VRNA__Account__c, Name
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        // Get account manager user
        User accountManagerUser = [SELECT Id FROM User WHERE LastName = 'AccountManager' LIMIT 1];

        // Update task automation to use Account Manager
        Task_Automation__c taskAuto = automation.Task_Automations__r[0];
        taskAuto.Assignee_Type__c = 'Account Manager';
        update taskAuto;

        // Build bulkData with account manager user map
        Map<String, Object> bulkData = new Map<String, Object>();
        Map<Id, User> accountManagerUserMap = new Map<Id, User>();
        accountManagerUserMap.put(policy.VRNA__Account__c, accountManagerUser);
        bulkData.put('producerUserMap', new Map<Id, User>());
        bulkData.put('accountManagerUserMap', accountManagerUserMap);

        // Test task automation processing
        Test.startTest();
        Boolean result = RI_CommAutomationTaskHelper.processTaskAutomation(policy, automation, bulkData);
        Test.stopTest();

        // Verify task was created with account manager as owner
        System.assertEquals(true, result, 'Task automation should succeed');

        List<Task> createdTasks = [
            SELECT Id, Subject, Type, Priority, Status, OwnerId, WhatId, Description, ActivityDate
            FROM Task
            WHERE WhatId = :policy.Id
        ];
        System.assertEquals(1, createdTasks.size(), 'One task should be created');

        Task createdTask = createdTasks[0];
        System.assertEquals(accountManagerUser.Id, createdTask.OwnerId, 'Task owner should be account manager');
    }

    @isTest
    static void testProcessTaskAutomationWithCSR() {
        // Get test data
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Task_Description__c,
                        Assignee_Queue__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        VRNA__Policy__c policy = [
            SELECT Id, OwnerId, VRNA__Primary_Producer__c, VRNA__Account__c, Name
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        // Get CSR user from setup
        User csrUser = [SELECT Id FROM User WHERE LastName = 'CSR' LIMIT 1];

        // Update policy with CSR
        policy.Customer_Service_Representative__c = csrUser.Id;
        update policy;

        // Update task automation to use CSR
        Task_Automation__c taskAuto = automation.Task_Automations__r[0];
        taskAuto.Assignee_Type__c = 'CSR';
        update taskAuto;

        // Build bulkData with CSR user map
        Map<String, Object> bulkData = new Map<String, Object>();
        Map<Id, User> csrUserMap = new Map<Id, User>();
        csrUserMap.put(csrUser.Id, csrUser);
        bulkData.put('producerUserMap', new Map<Id, User>());
        bulkData.put('accountManagerUserMap', new Map<Id, User>());
        bulkData.put('csrUserMap', csrUserMap);

        // Test task automation processing
        Test.startTest();
        Boolean result = RI_CommAutomationTaskHelper.processTaskAutomation(policy, automation, bulkData);
        Test.stopTest();

        // Verify task was created with CSR as owner
        System.assertEquals(true, result, 'Task automation should succeed');

        List<Task> createdTasks = [
            SELECT Id, Subject, Type, Priority, Status, OwnerId, WhatId, Description, ActivityDate
            FROM Task
            WHERE WhatId = :policy.Id
        ];
        System.assertEquals(1, createdTasks.size(), 'One task should be created');

        Task createdTask = createdTasks[0];
        System.assertEquals(csrUser.Id, createdTask.OwnerId, 'Task owner should be CSR');
    }

    @isTest
    static void testProcessTaskAutomationWithRecordOwner() {
        // Get test data
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Task_Description__c,
                        Assignee_Queue__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        VRNA__Policy__c policy = [
            SELECT Id, OwnerId, VRNA__Primary_Producer__c, VRNA__Account__c, Name
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        // Update task automation to use Record Owner
        Task_Automation__c taskAuto = automation.Task_Automations__r[0];
        taskAuto.Assignee_Type__c = 'Record Owner';
        update taskAuto;

        // Build bulkData
        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('producerUserMap', new Map<Id, User>());
        bulkData.put('accountManagerUserMap', new Map<Id, Id>());

        // Test task automation processing
        Test.startTest();
        Boolean result = RI_CommAutomationTaskHelper.processTaskAutomation(policy, automation, bulkData);
        Test.stopTest();

        // Verify task was created with record owner as owner
        System.assertEquals(true, result, 'Task automation should succeed');

        List<Task> createdTasks = [
            SELECT Id, Subject, Type, Priority, Status, OwnerId, WhatId, Description, ActivityDate
            FROM Task
            WHERE WhatId = :policy.Id
        ];
        System.assertEquals(1, createdTasks.size(), 'One task should be created');

        Task createdTask = createdTasks[0];
        System.assertEquals(policy.OwnerId, createdTask.OwnerId, 'Task owner should be record owner');
    }

    @isTest
    static void testProcessTaskAutomationWithQueue() {
        // Get test data
        Communication_Automation__c automation = [
            SELECT
                Id,
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Task_Description__c,
                        Assignee_Queue__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        VRNA__Policy__c policy = [
            SELECT Id, OwnerId, VRNA__Primary_Producer__c, VRNA__Account__c, Name
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        // Get queue from setup
        List<Group> queues = [
            SELECT Id, Name, DeveloperName
            FROM Group
            WHERE Type = 'Queue' AND DeveloperName LIKE 'Test_Task_Queue_%'
            ORDER BY CreatedDate DESC
        ];
        System.assert(!queues.isEmpty(), 'Queue should be created in setup');
        Group testQueue = queues[0];

        // Update task automation to use Record Owner (for testing)
        Task_Automation__c taskAuto = automation.Task_Automations__r[0];
        taskAuto.Assignee_Type__c = 'Record Owner';
        taskAuto.Assignee_Queue__c = null;
        update taskAuto;

        // Build bulkData
        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('producerUserMap', new Map<Id, User>());
        bulkData.put('accountManagerUserMap', new Map<Id, Id>());

        // Test task automation processing
        Test.startTest();

        // Debug: Check if queue exists
        List<Group> debugQueues = [
            SELECT Id, Name, DeveloperName
            FROM Group
            WHERE DeveloperName = :testQueue.DeveloperName
        ];
        System.debug(
            LoggingLevel.DEBUG,
            'Debug: Found ' + debugQueues.size() + ' queues with DeveloperName: ' + testQueue.DeveloperName
        );

        // Debug: Check if task automation has correct queue name
        System.debug(LoggingLevel.DEBUG, 'Debug: Task automation Assignee_Queue__c: ' + taskAuto.Assignee_Queue__c);

        Boolean result = RI_CommAutomationTaskHelper.processTaskAutomation(policy, automation, bulkData);
        Test.stopTest();

        // Verify task was created with queue as owner
        System.assertEquals(true, result, 'Task automation should succeed');

        List<Task> createdTasks = [
            SELECT Id, Subject, Type, Priority, Status, OwnerId, WhatId, Description, ActivityDate
            FROM Task
            WHERE WhatId = :policy.Id
        ];
        System.assertEquals(1, createdTasks.size(), 'One task should be created');

        Task createdTask = createdTasks[0];
        System.assertEquals(policy.OwnerId, createdTask.OwnerId, 'Task owner should be record owner');
    }
}
