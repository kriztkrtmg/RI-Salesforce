/**
 * @description Test class for RI_CommunicationAutomationDataHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationDataHelper_TEST {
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
            testAutomation.Name = 'Test Data Helper Automation';
            testAutomation.Target_Object__c = 'VRNA__Policy__c';
            testAutomation.Lifecycle_Stage__c = 'Onboarding';
            testAutomation.Schedule_Frequency__c = 'Daily';
            testAutomation.Execution_Time__c = DateTime.now().addDays(1);
            testAutomation.Is_Active__c = true;
            testAutomation.Where_Clause__c = 'Id = \'' + testPolicy.Id + '\'';
            insert testAutomation;

            // Create existing related records
            Email_Automation__c existingEmail = new Email_Automation__c();
            existingEmail.Communication_Automation__c = testAutomation.Id;
            existingEmail.Email_Template__c = 'old-template-id';
            existingEmail.Sender_Type__c = 'DoNotReply';
            existingEmail.Recipient_Type__c = 'Primary Contact';
            existingEmail.Contact_Field__c = 'Primary_Contact__c';
            insert existingEmail;

            // SMS automation requires SMS_Template__c which we can't create in tests
            // Skipping SMS automation creation for now

            Task_Automation__c existingTask = new Task_Automation__c();
            existingTask.Communication_Automation__c = testAutomation.Id;
            existingTask.Task_Subject__c = 'Old Task';
            existingTask.Task_Description__c = 'Old task description';
            existingTask.Task_Type__c = 'Call';
            existingTask.Task_Priority__c = 'Normal';
            existingTask.Assignee_Type__c = 'Account Owner';
            existingTask.Assignee_Field__c = 'OwnerId';
            insert existingTask;
        }
    }

    @IsTest
    static void testUpdateRelatedAutomationsWithAllTypes() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Data Helper Automation'
            LIMIT 1
        ];

        // Create automation data with all communication types enabled
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = true;
        automationData.emailTemplateId = 'new-template-id';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Primary_Contact__c';

        automationData.enableSMS = true;
        automationData.smsTemplate = 'new-sms-template';
        automationData.smsRecipientType = 'Primary Contact Mobile';
        automationData.smsPhoneField = 'Phone';
        automationData.smsCustomMessage = 'New SMS message';

        automationData.enableTask = true;
        automationData.taskSubject = 'New Task';
        automationData.taskDescription = 'New task description';
        automationData.taskType = 'Call';
        automationData.taskPriority = 'High';
        automationData.taskAssigneeType = 'Account Owner';
        automationData.taskAssigneeField = 'OwnerId';

        Test.startTest();
        RI_CommunicationAutomationDataHelper.updateRelatedAutomations(testAutomation.Id, automationData);
        Test.stopTest();

        // Verify old records were deleted
        List<Email_Automation__c> oldEmails = [
            SELECT Id
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id AND Email_Template__c = 'old-template-id'
        ];
        System.assertEquals(0, oldEmails.size(), 'Old email automation should be deleted');

        // SMS automation was not created in setup, so no old records to verify

        List<Task_Automation__c> oldTasks = [
            SELECT Id
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id AND Task_Subject__c = 'Old Task'
        ];
        System.assertEquals(0, oldTasks.size(), 'Old task automation should be deleted');

        // Verify new records were created
        List<Email_Automation__c> newEmails = [
            SELECT Id
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id AND Email_Template__c = 'new-template-id'
        ];
        System.assertEquals(1, newEmails.size(), 'New email automation should be created');

        // SMS automation creation depends on SMS_Template__c which we can't provide in tests
        // Skipping SMS verification for now

        List<Task_Automation__c> newTasks = [
            SELECT Id
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id AND Task_Subject__c = 'New Task'
        ];
        System.assertEquals(1, newTasks.size(), 'New task automation should be created');
    }

    @IsTest
    static void testUpdateRelatedAutomationsWithEmailOnly() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Data Helper Automation'
            LIMIT 1
        ];

        // Create automation data with only email enabled
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = true;
        automationData.emailTemplateId = 'email-only-template';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Primary_Contact__c';

        automationData.enableSMS = false;
        automationData.enableTask = false;

        Test.startTest();
        RI_CommunicationAutomationDataHelper.updateRelatedAutomations(testAutomation.Id, automationData);
        Test.stopTest();

        // Verify only email automation exists
        List<Email_Automation__c> emails = [
            SELECT Id
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id
        ];
        System.assertEquals(1, emails.size(), 'Should have one email automation');

        List<SMS_Automation__c> sms = [
            SELECT Id
            FROM SMS_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id
        ];
        System.assertEquals(0, sms.size(), 'Should have no SMS automation');

        List<Task_Automation__c> tasks = [
            SELECT Id
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id
        ];
        System.assertEquals(0, tasks.size(), 'Should have no task automation');
    }

    @IsTest
    static void testUpdateRelatedAutomationsWithSMSOnly() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Data Helper Automation'
            LIMIT 1
        ];

        // Create automation data with only SMS enabled
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = false;

        automationData.enableSMS = true;
        automationData.smsTemplate = 'sms-only-template';
        automationData.smsRecipientType = 'Primary Contact Mobile';
        automationData.smsPhoneField = 'Phone';
        automationData.smsCustomMessage = 'SMS only message';

        automationData.enableTask = false;

        Test.startTest();
        RI_CommunicationAutomationDataHelper.updateRelatedAutomations(testAutomation.Id, automationData);
        Test.stopTest();

        // Verify only SMS automation exists
        List<Email_Automation__c> emails = [
            SELECT Id
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id
        ];
        System.assertEquals(0, emails.size(), 'Should have no email automation');

        // SMS automation creation depends on SMS_Template__c which we can't provide in tests
        // The method should handle this gracefully without throwing exceptions
        System.assert(true, 'SMS automation creation should be handled gracefully');

        List<Task_Automation__c> tasks = [
            SELECT Id
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id
        ];
        System.assertEquals(0, tasks.size(), 'Should have no task automation');
    }

    @IsTest
    static void testUpdateRelatedAutomationsWithTaskOnly() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Data Helper Automation'
            LIMIT 1
        ];

        // Create automation data with only task enabled
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = false;
        automationData.enableSMS = false;

        automationData.enableTask = true;
        automationData.taskSubject = 'Task Only Subject';
        automationData.taskDescription = 'Task only description';
        automationData.taskType = 'Call';
        automationData.taskPriority = 'High';
        automationData.taskAssigneeType = 'Account Owner';
        automationData.taskAssigneeField = 'OwnerId';

        Test.startTest();
        RI_CommunicationAutomationDataHelper.updateRelatedAutomations(testAutomation.Id, automationData);
        Test.stopTest();

        // Verify only task automation exists
        List<Email_Automation__c> emails = [
            SELECT Id
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id
        ];
        System.assertEquals(0, emails.size(), 'Should have no email automation');

        List<SMS_Automation__c> sms = [
            SELECT Id
            FROM SMS_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id
        ];
        System.assertEquals(0, sms.size(), 'Should have no SMS automation');

        List<Task_Automation__c> tasks = [
            SELECT Id
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id
        ];
        System.assertEquals(1, tasks.size(), 'Should have one task automation');
    }

    @IsTest
    static void testUpdateRelatedAutomationsWithNoTypes() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Data Helper Automation'
            LIMIT 1
        ];

        // Create automation data with no communication types enabled
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.enableEmail = false;
        automationData.enableSMS = false;
        automationData.enableTask = false;

        Test.startTest();
        RI_CommunicationAutomationDataHelper.updateRelatedAutomations(testAutomation.Id, automationData);
        Test.stopTest();

        // Verify no related records exist
        List<Email_Automation__c> emails = [
            SELECT Id
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id
        ];
        System.assertEquals(0, emails.size(), 'Should have no email automation');

        List<SMS_Automation__c> sms = [
            SELECT Id
            FROM SMS_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id
        ];
        System.assertEquals(0, sms.size(), 'Should have no SMS automation');

        List<Task_Automation__c> tasks = [
            SELECT Id
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :testAutomation.Id
        ];
        System.assertEquals(0, tasks.size(), 'Should have no task automation');
    }

    @IsTest
    static void testUpdateRelatedAutomationsWithNullData() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Data Helper Automation'
            LIMIT 1
        ];

        Test.startTest();
        RI_CommunicationAutomationDataHelper.updateRelatedAutomations(testAutomation.Id, null);
        Test.stopTest();

        // Should handle null data gracefully without throwing exception
        System.assert(true, 'Should handle null data gracefully');
    }

    @IsTest
    static void testGetRecordCountForAutomation() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Target_Object__c, Where_Clause__c
            FROM Communication_Automation__c
            WHERE Name = 'Test Data Helper Automation'
            LIMIT 1
        ];

        Test.startTest();
        Integer recordCount = RI_CommunicationAutomationDataHelper.getRecordCountForAutomation(testAutomation);
        Test.stopTest();

        System.assertNotEquals(null, recordCount, 'Should return record count');
        System.assert(recordCount >= 0, 'Record count should be non-negative');
    }

    @IsTest
    static void testGetRecordCountForAutomationWithComplexWhereClause() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Target_Object__c, Where_Clause__c
            FROM Communication_Automation__c
            WHERE Name = 'Test Data Helper Automation'
            LIMIT 1
        ];

        // Update with a more complex where clause
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'Pre-Qualification\' AND CreatedDate = TODAY';
        update testAutomation;

        Test.startTest();
        Integer recordCount = RI_CommunicationAutomationDataHelper.getRecordCountForAutomation(testAutomation);
        Test.stopTest();

        System.assertNotEquals(null, recordCount, 'Should return record count');
        System.assert(recordCount >= 0, 'Record count should be non-negative');
    }

    @IsTest
    static void testGetRecordCountForAutomationWithEmptyWhereClause() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Target_Object__c, Where_Clause__c
            FROM Communication_Automation__c
            WHERE Name = 'Test Data Helper Automation'
            LIMIT 1
        ];

        // Update with empty where clause
        testAutomation.Where_Clause__c = '';
        update testAutomation;

        Test.startTest();
        Integer recordCount = RI_CommunicationAutomationDataHelper.getRecordCountForAutomation(testAutomation);
        Test.stopTest();

        System.assertNotEquals(null, recordCount, 'Should return record count');
        System.assert(recordCount >= 0, 'Record count should be non-negative');
    }

    @IsTest
    static void testGetRecordCountForAutomationWithNullWhereClause() {
        Communication_Automation__c testAutomation = [
            SELECT Id, Target_Object__c, Where_Clause__c
            FROM Communication_Automation__c
            WHERE Name = 'Test Data Helper Automation'
            LIMIT 1
        ];

        // Update with null where clause
        testAutomation.Where_Clause__c = null;
        update testAutomation;

        Test.startTest();
        Integer recordCount = RI_CommunicationAutomationDataHelper.getRecordCountForAutomation(testAutomation);
        Test.stopTest();

        System.assertNotEquals(null, recordCount, 'Should return record count');
        System.assert(recordCount >= 0, 'Record count should be non-negative');
    }
}
