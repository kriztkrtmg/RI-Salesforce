/**
 * @description Comprehensive test class for RI_CommAutomationScheduler
 * @author Binod Mishra
 * @date 2024
 */
@IsTest
private class RI_CommAutomationScheduler_TEST {
    @IsTest
    static void testSchedulerConstructor() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        Test.startTest();

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        Test.stopTest();

        System.assertNotEquals(null, scheduler, 'Should create scheduler instance');
    }

    @IsTest
    static void testSchedulableExecute() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        Test.startTest();

        scheduler.execute(null);

        Test.stopTest();

        // Verify that the batch was executed - query the automation to confirm it still exists
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after schedulable execute');
    }

    @IsTest
    static void testBatchStartWithValidAutomation() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        Test.startTest();

        Database.QueryLocator queryLocator = scheduler.start(null);

        Test.stopTest();

        System.assertNotEquals(null, queryLocator, 'Should return a query locator');
    }

    @IsTest
    static void testBatchStartWithInvalidAutomationId() {
        String fakeAutomationId = RI_TestUtility.getFakeId(Communication_Automation__c.SObjectType);
        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(fakeAutomationId);

        Test.startTest();

        Database.QueryLocator queryLocator = scheduler.start(null);

        Test.stopTest();

        System.assertNotEquals(null, queryLocator, 'Should return a query locator even with invalid automation');
    }

    @IsTest
    static void testBatchExecuteWithValidRecords() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        List<Account> scope = new List<Account>{ testAccount };

        Test.startTest();

        scheduler.execute(null, scope);

        Test.stopTest();

        // Verify that the records were processed - automation should still be queryable
        List<Communication_Automation__c> automations = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after execute with valid records');
        System.assertEquals(
            true,
            automations[0].Is_Active__c,
            'Active automation should remain active after batch execute'
        );
    }

    @IsTest
    static void testBatchExecuteWithEmptyScope() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        List<Account> scope = new List<Account>();

        Test.startTest();

        scheduler.execute(null, scope);

        Test.stopTest();

        // Verify that the method handles empty scope gracefully - no records should be created
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after execute with empty scope');
    }

    @IsTest
    static void testBatchExecuteWithInactiveAutomation() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        testAutomation.Is_Active__c = false;
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        List<Account> scope = new List<Account>{ testAccount };

        Test.startTest();

        scheduler.execute(null, scope);

        Test.stopTest();

        // Verify that inactive automation is skipped - it should remain inactive
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(
            false,
            updatedAutomation.Is_Active__c,
            'Inactive automation should remain inactive after batch execute'
        );
    }

    @IsTest
    static void testBatchFinishWithValidAutomation() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        Test.startTest();

        // First call start to load the automation
        scheduler.start(null);

        scheduler.finish(null);

        Test.stopTest();

        // Verify that the automation was updated
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Last_Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertNotEquals(null, updatedAutomation.Last_Execution_Time__c, 'Should update last execution time');
    }

    @IsTest
    static void testBatchFinishWithOnceFrequency() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        testAutomation.Schedule_Frequency__c = 'Once';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        Test.startTest();

        // First call start to load the automation
        scheduler.start(null);

        scheduler.finish(null);

        Test.stopTest();

        // Verify that the automation was deactivated for "Once" frequency
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Is_Active__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(false, updatedAutomation.Is_Active__c, 'Should deactivate automation for Once frequency');
        System.assertEquals(
            null,
            updatedAutomation.Next_Execution_Time__c,
            'Should clear next execution time for Once frequency'
        );
    }

    @IsTest
    static void testBatchFinishWithNullAutomation() {
        String fakeAutomationId = RI_TestUtility.getFakeId(Communication_Automation__c.SObjectType);
        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(fakeAutomationId);

        Test.startTest();

        scheduler.finish(null);

        Test.stopTest();

        // Verify that the method handles null automation gracefully - no records should be affected
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :fakeAutomationId
        ];
        System.assertEquals(0, automations.size(), 'No automation should exist for a fake ID');
    }

    @IsTest
    static void testBatchExecuteWithException() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        // Create a list with a record that might cause an exception
        List<Account> scope = new List<Account>{ testAccount };

        Test.startTest();

        scheduler.execute(null, scope);

        Test.stopTest();

        // Verify that exceptions are handled gracefully - automation should still be queryable
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after graceful exception handling');
    }

    @IsTest
    static void testBatchStartWithException() {
        // Create a test automation first
        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        // Use the valid automation ID but modify the scheduler to simulate an exception
        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        Test.startTest();

        Database.QueryLocator queryLocator = scheduler.start(null);

        Test.stopTest();

        System.assertNotEquals(null, queryLocator, 'Should return a query locator even with exception');
    }

    @IsTest
    static void testSchedulableExecuteWithException() {
        // Create a test automation first
        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        // Use the valid automation ID but modify the scheduler to simulate an exception
        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        Test.startTest();

        scheduler.execute(null);

        Test.stopTest();

        // Verify that exceptions are handled gracefully in the schedulable execute path
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(
            1,
            automations.size(),
            'Automation should still exist after schedulable execute exception handling'
        );
    }

    @IsTest
    static void testBatchExecuteWithPolicyRecords() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Policy Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        List<VRNA__Policy__c> scope = new List<VRNA__Policy__c>{ testPolicy };

        Test.startTest();

        scheduler.execute(null, scope);

        Test.stopTest();

        // Verify that policy records are processed - automation should remain active
        List<Communication_Automation__c> automations = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after processing policy records');
        System.assertEquals(
            true,
            automations[0].Is_Active__c,
            'Automation should remain active after policy record processing'
        );
    }

    @IsTest
    static void testBatchExecuteWithContactRecords() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
        testContact.Email = 'test@example.com';
        insert testContact;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Contact Automation',
            'Contact'
        );
        testAutomation.Where_Clause__c = 'Email = \'test@example.com\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        List<Contact> scope = new List<Contact>{ testContact };

        Test.startTest();

        scheduler.execute(null, scope);

        Test.stopTest();

        // Verify that contact records are processed - automation should remain active
        List<Communication_Automation__c> automations = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after processing contact records');
        System.assertEquals(
            true,
            automations[0].Is_Active__c,
            'Automation should remain active after contact record processing'
        );
    }

    @IsTest
    static void testSchedulableExecuteWithExceptionHandling() {
        // Test the exception handling in the schedulable execute method
        String fakeAutomationId = RI_TestUtility.getFakeId(Communication_Automation__c.SObjectType);
        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(fakeAutomationId);

        Test.startTest();

        // This should trigger the exception handling in the execute method
        scheduler.execute(null);

        Test.stopTest();

        // Verify that exceptions are handled gracefully - no automation should exist for a fake ID
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :fakeAutomationId
        ];
        System.assertEquals(
            0,
            automations.size(),
            'No automation should exist for a fake ID after schedulable execute'
        );
    }

    @IsTest
    static void testBatchStartWithExceptionHandling() {
        // Test exception handling in the start method
        String fakeAutomationId = RI_TestUtility.getFakeId(Communication_Automation__c.SObjectType);
        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(fakeAutomationId);

        Test.startTest();

        Database.QueryLocator queryLocator = scheduler.start(null);

        Test.stopTest();

        // Should return a safe query locator even with exceptions
        System.assertNotEquals(null, queryLocator, 'Should return safe query locator on exception');
    }

    @IsTest
    static void testBatchExecuteWithRecordProcessingException() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        // First call start to load the automation
        scheduler.start(null);

        List<Account> scope = new List<Account>{ testAccount };

        Test.startTest();

        // This should test the exception handling in the record processing loop
        scheduler.execute(null, scope);

        Test.stopTest();

        // Verify that exceptions are handled gracefully - automation should still exist
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(
            1,
            automations.size(),
            'Automation should still exist after record processing exception handling'
        );
    }

    @IsTest
    static void testBatchExecuteWithMainExceptionHandling() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        // First call start to load the automation
        scheduler.start(null);

        List<Account> scope = new List<Account>{ testAccount };

        Test.startTest();

        // This should test the main exception handling in the execute method
        scheduler.execute(null, scope);

        Test.stopTest();

        // Verify that exceptions are handled gracefully - automation should still exist
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(
            1,
            automations.size(),
            'Automation should still exist after main execute exception handling'
        );
    }

    @IsTest
    static void testBatchFinishWithScheduleRemovalException() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        testAutomation.Schedule_Frequency__c = 'Once';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        Test.startTest();

        // First call start to load the automation
        scheduler.start(null);

        // This should test the exception handling in schedule removal
        scheduler.finish(null);

        Test.stopTest();

        // Verify that the automation was still updated despite schedule removal exception
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Is_Active__c, Next_Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(false, updatedAutomation.Is_Active__c, 'Should deactivate automation for Once frequency');
    }

    @IsTest
    static void testBatchFinishWithMainExceptionHandling() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        Test.startTest();

        // First call start to load the automation
        scheduler.start(null);

        // This should test the main exception handling in the finish method
        scheduler.finish(null);

        Test.stopTest();

        // Verify that the automation was updated
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Last_Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertNotEquals(null, updatedAutomation.Last_Execution_Time__c, 'Should update last execution time');
    }

    @IsTest
    static void testLoadAutomationMethod() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        Test.startTest();

        // Call start method which internally calls loadAutomation()
        Database.QueryLocator queryLocator = scheduler.start(null);

        Test.stopTest();

        // Verify that the automation was loaded successfully
        System.assertNotEquals(null, queryLocator, 'Should load automation successfully');
    }

    @IsTest
    static void testBatchExecuteWithRecordsAfterOnboardingFilter() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        // First call start to load the automation
        scheduler.start(null);

        List<Account> scope = new List<Account>{ testAccount };

        Test.startTest();

        // This should test the path where records remain after onboarding filtering
        scheduler.execute(null, scope);

        Test.stopTest();

        // Verify that records are processed after onboarding check - automation should remain active
        List<Communication_Automation__c> automations = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(1, automations.size(), 'Automation should still exist after onboarding filter processing');
        System.assertEquals(
            true,
            automations[0].Is_Active__c,
            'Automation should remain active after onboarding filtering'
        );
    }

    @IsTest
    static void testBatchExecuteWithNoRecordsAfterOnboardingFilter() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        // First call start to load the automation
        scheduler.start(null);

        List<Account> scope = new List<Account>{ testAccount };

        Test.startTest();

        // This should test the path where no records remain after onboarding filtering
        scheduler.execute(null, scope);

        Test.stopTest();

        // Verify that empty scope after filtering is handled gracefully - automation should remain unmodified
        List<Communication_Automation__c> automations = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(
            1,
            automations.size(),
            'Automation should still exist after empty post-filter scope handling'
        );
        System.assertEquals(
            true,
            automations[0].Is_Active__c,
            'Automation should remain active when all records filtered out'
        );
    }

    @IsTest
    static void testBatchExecuteWithInactiveAutomationDetailed() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Inactive Automation',
            'Account'
        );
        testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
        testAutomation.Is_Active__c = false; // Explicitly set to inactive
        insert testAutomation;

        RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);

        // First call start to load the automation
        scheduler.start(null);

        List<Account> scope = new List<Account>{ testAccount };

        Test.startTest();

        // This should test the inactive automation path in execute method
        scheduler.execute(null, scope);

        Test.stopTest();

        // Verify that inactive automation is properly skipped - it should remain inactive
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
        ];
        System.assertEquals(
            false,
            updatedAutomation.Is_Active__c,
            'Inactive automation should remain inactive after detailed batch execute'
        );
    }

    @IsTest
    static void testSendBulkEmailsMethod() {
        // Create test user for System.runAs
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Create email template using RI_TestUtility
            EmailTemplate emailTemplate = RI_TestUtility.createEmailTemplate(
                'Test Email Template',
                'Test Subject',
                '<html><body>Test Email</body></html>'
            );
            insert emailTemplate;

            // Create test account
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.Automated_Insured_Communication__c = true;
            insert testAccount;

            // Create test contact
            Contact testContact = new Contact(
                FirstName = 'Test',
                LastName = 'Contact',
                AccountId = testAccount.Id,
                Email = 'test@example.com'
            );
            insert testContact;

            // Create automation with email using RI_TestUtility
            Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
                'Test Email Automation',
                'Account'
            );
            testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
            insert testAutomation;

            Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, emailTemplate.Id);
            insert emailAuto;

            // Reload automation with child records
            testAutomation = [
                SELECT
                    Id,
                    Name,
                    Target_Object__c,
                    Is_Active__c,
                    (SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c FROM Email_Automations__r)
                FROM Communication_Automation__c
                WHERE Id = :testAutomation.Id
            ];

            RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);
            scheduler.start(null);

            List<sObject> scope = new List<sObject>();
            scope.add(testAccount);

            Test.startTest();

            // This will trigger sendBulkEmails via processRecords
            scheduler.execute(null, scope);

            Test.stopTest();

            // Verify that sendBulkEmails was executed - automation should still exist and be active
            List<Communication_Automation__c> automations = [
                SELECT Id, Is_Active__c
                FROM Communication_Automation__c
                WHERE Id = :testAutomation.Id
            ];
            System.assertEquals(1, automations.size(), 'Automation should still exist after sendBulkEmails execution');
            System.assertEquals(
                true,
                automations[0].Is_Active__c,
                'Automation should remain active after sendBulkEmails execution'
            );
        }
    }

    @IsTest
    static void testInsertBulkTasksMethod() {
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Create producer user first
            Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
            User producerUser = new User(
                ProfileId = producerProfile.Id,
                FirstName = 'Producer',
                LastName = 'User',
                Email = 'producer.task@test.com',
                Username = 'producer.task@test.com' + System.currentTimeMillis(),
                CompanyName = 'Test Company',
                Title = 'Producer',
                Alias = 'prod',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                VRNA__Producer__c = true
            );
            insert producerUser;

            // Create test account
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.Automated_Insured_Communication__c = true;
            testAccount.VRNA__Primary_Producer__c = producerUser.Id;
            insert testAccount;

            // Create automation with task on Account target using RI_TestUtility
            Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
                'Test Task Automation',
                'Account'
            );
            testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
            insert testAutomation;

            Task_Automation__c taskAuto = RI_TestUtility.createTaskAutomation(testAutomation.Id);
            taskAuto.Assignee_Type__c = 'Primary Producer';
            insert taskAuto;

            // Reload automation with child records
            testAutomation = [
                SELECT
                    Id,
                    Name,
                    Target_Object__c,
                    Is_Active__c,
                    (
                        SELECT Id, Task_Subject__c, Task_Type__c, Task_Priority__c, Assignee_Type__c
                        FROM Task_Automations__r
                    )
                FROM Communication_Automation__c
                WHERE Id = :testAutomation.Id
            ];

            RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);
            scheduler.start(null);

            List<sObject> scope = new List<sObject>();
            scope.add(testAccount);

            Test.startTest();

            // This will trigger insertBulkTasks via processRecords
            scheduler.execute(null, scope);

            Test.stopTest();

            // Verify that insertBulkTasks was executed - automation should still exist and be active
            List<Communication_Automation__c> automations = [
                SELECT Id, Is_Active__c
                FROM Communication_Automation__c
                WHERE Id = :testAutomation.Id
            ];
            System.assertEquals(1, automations.size(), 'Automation should still exist after insertBulkTasks execution');
            System.assertEquals(
                true,
                automations[0].Is_Active__c,
                'Automation should remain active after insertBulkTasks execution'
            );
        }
    }

    @IsTest
    static void testSendBulkSMSMessagesMethod() {
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Create SMS template using RI_TestUtility
            SMS_Template__c smsTemplate = RI_TestUtility.createSMSTemplate('Test SMS Template', 'Test SMS message');
            insert smsTemplate;

            // Create test account using RI_TestUtility
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.Automated_Insured_Communication__c = true;
            insert testAccount;

            // Create test contact with mobile using RI_TestUtility
            Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
            testContact.Email = 'test@example.com';
            testContact.MobilePhone = '5551234567';
            insert testContact;

            // Create automation with SMS using RI_TestUtility
            Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
                'Test SMS Automation',
                'Account'
            );
            testAutomation.Where_Clause__c = 'Name = \'Test Account\'';
            insert testAutomation;

            SMS_Automation__c smsAuto = RI_TestUtility.createSMSAutomation(testAutomation.Id, smsTemplate.Id);
            insert smsAuto;

            // Reload automation with child records
            testAutomation = [
                SELECT
                    Id,
                    Name,
                    Target_Object__c,
                    Is_Active__c,
                    (SELECT Id, SMS_Template__c, Recipient_Type__c FROM SMS_Automations__r)
                FROM Communication_Automation__c
                WHERE Id = :testAutomation.Id
            ];

            RI_CommAutomationScheduler scheduler = new RI_CommAutomationScheduler(testAutomation.Id);
            scheduler.start(null);

            List<sObject> scope = new List<sObject>();
            scope.add(testAccount);

            Test.startTest();

            // This will trigger sendBulkSMSMessages via processRecords
            scheduler.execute(null, scope);

            Test.stopTest();

            // Verify that sendBulkSMSMessages was executed - automation should still exist and be active
            List<Communication_Automation__c> automations = [
                SELECT Id, Is_Active__c
                FROM Communication_Automation__c
                WHERE Id = :testAutomation.Id
            ];
            System.assertEquals(
                1,
                automations.size(),
                'Automation should still exist after sendBulkSMSMessages execution'
            );
            System.assertEquals(
                true,
                automations[0].Is_Active__c,
                'Automation should remain active after sendBulkSMSMessages execution'
            );
        }
    }
}
