/**
 * @description Test class for RI_CommAutomationBatchProcessor
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationBatchProcessor_TEST {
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

        // Create test users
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
            Name = 'Test Batch Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;

        // Create email automation
        Email_Automation__c emailAuto = new Email_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Email_Template__c = RI_TestUtility.getFakeId(EmailTemplate.SObjectType),
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

        // Create task automation
        Task_Automation__c taskAuto = new Task_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Task_Subject__c = 'Test Task',
            Task_Description__c = 'Test Description',
            Assignee_Type__c = 'CSR',
            Task_Priority__c = 'Normal',
            Task_Type__c = 'Call',
            Dynamic_Days__c = 1
        );
        insert taskAuto;
    }

    @IsTest
    static void testProcessRecordsWithEmailAndTask() {
        // Get test data
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Where_Clause__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                ),
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Description__c,
                        Assignee_Type__c,
                        Task_Priority__c,
                        Task_Type__c,
                        Dynamic_Days__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        VRNA__Policy__c policy = [
            SELECT
                Id,
                Name,
                VRNA__Account__c,
                VRNA__Primary_Producer__c,
                OwnerId,
                VRNA__Account_Manager__c,
                Customer_Service_Representative__c
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        List<sObject> scope = new List<sObject>{ policy };

        Test.startTest();
        Set<String> processedIds = RI_CommAutomationBatchProcessor.processRecords(scope, automation);
        Test.stopTest();

        // Verify that the record was processed
        System.assert(processedIds.contains(policy.Id), 'Policy should be in processed IDs');
        System.assertEquals(1, processedIds.size(), 'Should have processed 1 record');
    }

    @IsTest
    static void testProcessRecordsWithMultipleRecords() {
        // Get automation
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                ),
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Description__c,
                        Assignee_Type__c,
                        Task_Priority__c,
                        Task_Type__c,
                        Dynamic_Days__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Create additional policies
        Account account = [SELECT Id FROM Account LIMIT 1];
        User producer = [SELECT Id FROM User WHERE LastName = 'Producer' LIMIT 1];

        List<VRNA__Policy__c> additionalPolicies = new List<VRNA__Policy__c>{
            new VRNA__Policy__c(
                Name = 'Test Policy 2',
                VRNA__Account__c = account.Id,
                VRNA__Primary_Producer__c = producer.Id
            ),
            new VRNA__Policy__c(
                Name = 'Test Policy 3',
                VRNA__Account__c = account.Id,
                VRNA__Primary_Producer__c = producer.Id
            )
        };
        insert additionalPolicies;

        // Get all policies
        List<VRNA__Policy__c> allPolicies = [
            SELECT
                Id,
                Name,
                VRNA__Account__c,
                VRNA__Primary_Producer__c,
                OwnerId,
                VRNA__Account_Manager__c,
                Customer_Service_Representative__c
            FROM VRNA__Policy__c
        ];

        Test.startTest();
        Set<String> processedIds = RI_CommAutomationBatchProcessor.processRecords(allPolicies, automation);
        Test.stopTest();

        // Verify all records were processed
        System.assertEquals(3, processedIds.size(), 'Should have processed 3 records');
    }

    @IsTest
    static void testProcessRecordsWithEmailOnly() {
        // Get automation and remove task automation
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Delete task automation
        delete [SELECT Id FROM Task_Automation__c WHERE Communication_Automation__c = :automation.Id];

        VRNA__Policy__c policy = [
            SELECT
                Id,
                Name,
                VRNA__Account__c,
                VRNA__Primary_Producer__c,
                OwnerId,
                VRNA__Account_Manager__c,
                Customer_Service_Representative__c
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        List<sObject> scope = new List<sObject>{ policy };

        Test.startTest();
        Set<String> processedIds = RI_CommAutomationBatchProcessor.processRecords(scope, automation);
        Test.stopTest();

        // Verify record was processed
        System.assert(processedIds.contains(policy.Id), 'Policy should be processed');
    }

    @IsTest
    static void testProcessRecordsWithTaskOnly() {
        // Get automation and remove email automation
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                (
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Description__c,
                        Assignee_Type__c,
                        Task_Priority__c,
                        Task_Type__c,
                        Dynamic_Days__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Delete email automation
        delete [SELECT Id FROM Email_Automation__c WHERE Communication_Automation__c = :automation.Id];

        VRNA__Policy__c policy = [
            SELECT
                Id,
                Name,
                VRNA__Account__c,
                VRNA__Primary_Producer__c,
                OwnerId,
                VRNA__Account_Manager__c,
                Customer_Service_Representative__c
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        List<sObject> scope = new List<sObject>{ policy };

        Test.startTest();
        Set<String> processedIds = RI_CommAutomationBatchProcessor.processRecords(scope, automation);
        Test.stopTest();

        // Verify record was processed
        System.assert(processedIds.contains(policy.Id), 'Policy should be processed');
    }

    @IsTest
    static void testProcessRecordsWithEmptyScope() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        List<sObject> emptyScope = new List<sObject>();

        Test.startTest();
        Set<String> processedIds = RI_CommAutomationBatchProcessor.processRecords(emptyScope, automation);
        Test.stopTest();

        // Verify no records were processed
        System.assertEquals(0, processedIds.size(), 'Should have processed 0 records');
    }

    @IsTest
    static void testProcessRecordsWithNullEmailMessage() {
        // Create automation without email template to trigger null email message
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            LIMIT 1
        ];

        // Set email template to null
        Email_Automation__c emailAuto = automation.Email_Automations__r[0];
        emailAuto.Email_Template__c = null;
        update emailAuto;

        // Re-query to get updated automation
        automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
            LIMIT 1
        ];

        VRNA__Policy__c policy = [
            SELECT
                Id,
                Name,
                VRNA__Account__c,
                VRNA__Primary_Producer__c,
                OwnerId,
                VRNA__Account_Manager__c,
                Customer_Service_Representative__c
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        List<sObject> scope = new List<sObject>{ policy };

        Test.startTest();
        Set<String> processedIds = RI_CommAutomationBatchProcessor.processRecords(scope, automation);
        Test.stopTest();

        // Verify record was still processed (null email message is handled gracefully)
        System.assert(processedIds.contains(policy.Id), 'Policy should be processed even with null email message');
    }

    @IsTest
    static void testBatchProcessingResultConstructor() {
        List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
        List<Task> tasks = new List<Task>();
        List<TwilioSF.TwilioSendSMS.SmsDetail> smsDetails = new List<TwilioSF.TwilioSendSMS.SmsDetail>();
        Set<String> recordIds = new Set<String>{ '001000000000001', '001000000000002' };
        Map<Id, Id> targetRecordIds = new Map<Id, Id>();

        Test.startTest();
        RI_CommAutomationBatchProcessor.BatchProcessingResult result = new RI_CommAutomationBatchProcessor.BatchProcessingResult(
            emailMessages,
            tasks,
            new List<RI_CommAutomationSMSHelper.SMSDetailWrapper>(),
            recordIds
        );
        Test.stopTest();

        // Verify the result was constructed correctly
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(emailMessages, result.emailMessages, 'Email messages should match');
        System.assertEquals(tasks, result.tasksToInsert, 'Tasks should match');
        System.assertEquals(recordIds, result.processedRecordIds, 'Processed record IDs should match');
    }
}
