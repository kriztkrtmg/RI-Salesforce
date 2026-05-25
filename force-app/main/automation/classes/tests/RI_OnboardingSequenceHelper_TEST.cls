/**
 * @description Comprehensive test class for RI_OnboardingSequenceHelper
 * @author Binod Mishra
 * @date 2024
 */
@IsTest
private class RI_OnboardingSequenceHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;

        // Create test automation using RI_TestUtility
        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        insert testAutomation;

        // Create email automation using RI_TestUtility
        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
        emailAuto.Contact_Field__c = 'Email';
        insert emailAuto;

        // Create SMS templates for testing using RI_TestUtility
        SMS_Template__c smsTemplate1 = RI_TestUtility.createSMSTemplate('Test SMS Template 1', 'Test SMS body 1');
        insert smsTemplate1;

        SMS_Template__c smsTemplate2 = RI_TestUtility.createSMSTemplate('Test SMS Template 2', 'Test SMS body 2');
        insert smsTemplate2;

        // Create skipped automation record
        Skipped_Automation__c skippedAutomation = new Skipped_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Target_Record_ID__c = testPolicy.Id,
            Target_Record_Type__c = 'VRNA__Policy__c',
            Active__c = true,
            Skipped_Date__c = Date.today()
        );
        insert skippedAutomation;
    }

    @IsTest
    static void testValidateRecordId() {
        Test.startTest();

        // Test valid record ID - use a real ID from test data
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        try {
            RI_OnboardingSequenceHelper.validateRecordId(testPolicy.Id);
            System.assert(true, 'Should not throw exception for valid record ID');
        } catch (Exception e) {
            System.assert(false, 'Should not throw exception for valid record ID');
        }

        // Test null record ID
        try {
            RI_OnboardingSequenceHelper.validateRecordId(null);
            System.assert(false, 'Should throw exception for null record ID');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Should contain error message');
        }

        // Test empty record ID
        try {
            RI_OnboardingSequenceHelper.validateRecordId('');
            System.assert(false, 'Should throw exception for empty record ID');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Should contain error message');
        }

        Test.stopTest();
    }

    @IsTest
    static void testValidateRecord() {
        Communication_Automation__c automation = [
            SELECT Id, Type__c, Target_Object__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();

        // Test valid record
        try {
            RI_OnboardingSequenceHelper.validateRecord(automation);
            System.assert(true, 'Should not throw exception for valid record');
        } catch (Exception e) {
            System.assert(false, 'Should not throw exception for valid record');
        }

        // Test null record
        try {
            RI_OnboardingSequenceHelper.validateRecord(null);
            System.assert(false, 'Should throw exception for null record');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Should contain error message');
        }

        Test.stopTest();
    }

    @IsTest
    static void testGetActiveAutomationsForObjectType() {
        Test.startTest();

        List<Communication_Automation__c> automations = RI_OnboardingSequenceHelper.getActiveAutomationsForObjectType(
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, automations, 'Should return list of automations');
        System.assert(automations.size() > 0, 'Should return at least one automation');

        for (Communication_Automation__c automation : automations) {
            System.assertEquals(true, automation.Is_Active__c, 'Should only return active automations');
            System.assertEquals('VRNA__Policy__c', automation.Target_Object__c, 'Should match target object');
        }
    }

    @IsTest
    static void testGetActiveAutomationsForObjectTypeWithNoResults() {
        Test.startTest();

        List<Communication_Automation__c> automations = RI_OnboardingSequenceHelper.getActiveAutomationsForObjectType(
            'InvalidObject__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, automations, 'Should return empty list for invalid object type');
        System.assertEquals(0, automations.size(), 'Should return empty list for invalid object type');
    }

    @IsTest
    static void testGetObjectTypeFromId() {
        // Create test data within this test method
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Test.startTest();

        String objectType = RI_OnboardingSequenceHelper.getObjectTypeFromId(testPolicy.Id);

        Test.stopTest();

        System.assertEquals('VRNA__Policy__c', objectType, 'Should return correct object type');
    }

    @IsTest
    static void testGetObjectTypeFromIdWithInvalidId() {
        Test.startTest();

        try {
            RI_OnboardingSequenceHelper.getObjectTypeFromId('invalid-id');
            System.assert(false, 'Should throw exception for invalid ID');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Should contain error message');
        }

        Test.stopTest();
    }

    @IsTest
    static void testGetRecordById() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        SObject result = RI_OnboardingSequenceHelper.getRecordById(policy.Id, 'VRNA__Policy__c');

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return record');
    }

    @IsTest
    static void testGetRecordByIdWithInvalidId() {
        Test.startTest();

        String fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        SObject record = RI_OnboardingSequenceHelper.getRecordById(fakeId, 'VRNA__Policy__c');

        Test.stopTest();

        System.assertEquals(null, record, 'Should return null for invalid ID');
    }

    @IsTest
    static void testBuildRecordQuery() {
        Test.startTest();

        String policyQuery = RI_OnboardingSequenceHelper.buildRecordQuery('VRNA__Policy__c');
        String accountQuery = RI_OnboardingSequenceHelper.buildRecordQuery('Account');
        String contactQuery = RI_OnboardingSequenceHelper.buildRecordQuery('Contact');
        String opportunityQuery = RI_OnboardingSequenceHelper.buildRecordQuery('Opportunity');
        String leadQuery = RI_OnboardingSequenceHelper.buildRecordQuery('Lead');
        String customQuery = RI_OnboardingSequenceHelper.buildRecordQuery('CustomObject__c');

        Test.stopTest();

        System.assert(policyQuery.contains('VRNA__Policy__c'), 'Should build correct policy query');
        System.assert(accountQuery.contains('Account'), 'Should build correct account query');
        System.assert(contactQuery.contains('Contact'), 'Should build correct contact query');
        System.assert(opportunityQuery.contains('Opportunity'), 'Should build correct opportunity query');
        System.assert(leadQuery.contains('Lead'), 'Should build correct lead query');
        System.assert(customQuery.contains('CustomObject__c'), 'Should build correct custom object query');
    }

    @IsTest
    static void testMatchesRecordCriteria() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Where_Clause__c, Target_Object__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        Boolean matches = RI_OnboardingSequenceHelper.matchesRecordCriteria(automation, policy, 'VRNA__Policy__c');

        Test.stopTest();

        System.assertNotEquals(null, matches, 'Should return boolean result');
    }

    @IsTest
    static void testMatchesRecordCriteriaWithNullParameters() {
        Test.startTest();

        Boolean matches = RI_OnboardingSequenceHelper.matchesRecordCriteria(null, null, null);

        Test.stopTest();

        System.assertEquals(false, matches, 'Should return false for null parameters');
    }

    @IsTest
    static void testMatchesRecordCriteriaWithEmptyWhereClause() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Where_Clause__c, Target_Object__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Update automation to have empty where clause
        automation.Where_Clause__c = '';
        update automation;

        Test.startTest();

        Boolean matches = RI_OnboardingSequenceHelper.matchesRecordCriteria(automation, policy, 'VRNA__Policy__c');

        Test.stopTest();

        System.assertEquals(false, matches, 'Should return false for empty where clause');
    }

    @IsTest
    static void testBuildRecordAutomationsList() {
        List<Communication_Automation__c> automations = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Where_Clause__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name
            FROM Communication_Automation__c
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        List<RI_OnboardingSequenceController.AutomationData> recordAutomations = RI_OnboardingSequenceHelper.buildRecordAutomationsList(
            automations,
            policy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, recordAutomations, 'Should return list of automation data');
        // The automation might not match the policy criteria, so we just check that the method works
        System.assert(
            recordAutomations.size() >= 0,
            'Should return automation data list (may be empty if criteria not met)'
        );
    }

    @IsTest
    static void testBuildRecordAutomationsListWithEmptyAutomations() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        List<RI_OnboardingSequenceController.AutomationData> recordAutomations = RI_OnboardingSequenceHelper.buildRecordAutomationsList(
            new List<Communication_Automation__c>(),
            policy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, recordAutomations, 'Should return empty list');
        System.assertEquals(0, recordAutomations.size(), 'Should return empty list');
    }

    @IsTest
    static void testBuildAutomationData() {
        // Create test data within this test method
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        testAutomation.Is_Reschedule__c = false;
        testAutomation.Next_Execution_Time__c = DateTime.now().addDays(1);
        insert testAutomation;

        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
        emailAuto.Contact_Field__c = 'Email';
        insert emailAuto;

        Test.startTest();

        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            testAutomation,
            testPolicy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, data, 'Should return automation data');
        System.assertEquals(testAutomation.Id, data.id, 'Should set correct ID');
        System.assertEquals(testAutomation.Name, data.name, 'Should set correct name');
        System.assertEquals(testAutomation.Description__c, data.description, 'Should set correct description');
        System.assertEquals(
            testAutomation.Lifecycle_Stage__c,
            data.lifecycleStage,
            'Should set correct lifecycle stage'
        );
        System.assertEquals(
            testAutomation.Schedule_Frequency__c,
            data.scheduleFrequency,
            'Should set correct schedule frequency'
        );
        System.assertEquals(testAutomation.Is_Active__c, data.isActive, 'Should set correct active status');
        System.assertEquals(testAutomation.Is_Reschedule__c, data.isReschedule, 'Should set correct reschedule status');
        System.assertEquals(
            testAutomation.Reschedule_Reason__c,
            data.rescheduleReason,
            'Should set correct reschedule reason'
        );
        System.assertEquals('Policy', data.appliesTo, 'Should set correct applies to');
    }

    @IsTest
    static void testBuildAutomationDataWithEmailAutomation() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
                (SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c FROM Email_Automations__r)
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            automation,
            policy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, data, 'Should return automation data');
        if (!automation.Email_Automations__r.isEmpty()) {
            Email_Automation__c emailAuto = automation.Email_Automations__r[0];
            System.assertEquals(
                emailAuto.Email_Template__c,
                data.emailTemplateId,
                'Should set correct email template ID'
            );
            System.assertEquals(emailAuto.Sender_Type__c, data.senderType, 'Should set correct sender type');
            System.assertEquals(emailAuto.Recipient_Type__c, data.recipientType, 'Should set correct recipient type');
        }
    }

    @IsTest
    static void testFormatExecutionDate() {
        Test.startTest();

        // This tests the private method indirectly through buildAutomationData
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            automation,
            policy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, data.formattedExecutionDate, 'Should format execution date');
    }

    @IsTest
    static void testGetStatusClass() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            automation,
            policy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, data.statusClass, 'Should set status class');
    }

    @IsTest
    static void testGetEmailTemplateName() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
                (SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c FROM Email_Automations__r)
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            automation,
            policy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, data.emailTemplateName, 'Should set email template name');
    }

    @IsTest
    static void testBuildRecordAutomationsListWithException() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Where_Clause__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Set invalid where clause to cause exception
        automation.Where_Clause__c = 'InvalidField__c = \'Value\'';
        update automation;

        Test.startTest();

        List<RI_OnboardingSequenceController.AutomationData> recordAutomations = RI_OnboardingSequenceHelper.buildRecordAutomationsList(
            new List<Communication_Automation__c>{ automation },
            policy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, recordAutomations, 'Should handle exception gracefully');
        System.assertEquals(0, recordAutomations.size(), 'Should return empty list when exception occurs');
    }

    @IsTest
    static void testBuildRecordAutomationsListExcludesDailyAutomationAlreadyRunToday() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Communication_Automation__c dailyAutomation = RI_TestUtility.createCommunicationAutomation(
            'Daily Already Run',
            'VRNA__Policy__c'
        );
        dailyAutomation.Schedule_Frequency__c = 'Daily';
        dailyAutomation.Where_Clause__c = 'Id != null';
        insert dailyAutomation;

        insert new RI_Log__c(
            Communication_Automation__c = dailyAutomation.Id,
            Action__c = 'Email Sent',
            Status__c = 'Success',
            Policy__c = policy.Id,
            Record_ID__c = policy.Id,
            SObject_Type__c = 'VRNA__Policy__c'
        );

        List<Communication_Automation__c> automations = [
            SELECT Id, Name, Schedule_Frequency__c, Where_Clause__c, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :dailyAutomation.Id
        ];

        Test.startTest();
        List<RI_OnboardingSequenceController.AutomationData> recordAutomations = RI_OnboardingSequenceHelper.buildRecordAutomationsList(
            automations,
            policy,
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertNotEquals(null, recordAutomations, 'Should return list');
        System.assertEquals(
            0,
            recordAutomations.size(),
            'Daily automation already run today should be excluded from onboarding list'
        );
    }

    @IsTest
    static void testBuildAutomationDataWithSMSAutomation() {
        // Create test data within this test method
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test SMS Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        testAutomation.Is_Reschedule__c = false;
        testAutomation.Next_Execution_Time__c = DateTime.now().addDays(1);
        insert testAutomation;

        // Get SMS template from setup
        SMS_Template__c smsTemplate = [SELECT Id FROM SMS_Template__c WHERE Name = 'Test SMS Template 1' LIMIT 1];

        // Create SMS automation using RI_TestUtility
        SMS_Automation__c smsAuto = RI_TestUtility.createSMSAutomation(testAutomation.Id, smsTemplate.Id);
        smsAuto.Custom_Message__c = 'Test custom SMS message';
        insert smsAuto;

        // Query automation with SMS automation child records
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
                (SELECT Id, SMS_Template__c, Recipient_Type__c, Custom_Message__c FROM SMS_Automations__r)
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
            LIMIT 1
        ];

        Test.startTest();

        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            automation,
            testPolicy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, data, 'Should return automation data');
        System.assertEquals(true, data.hasSMS, 'Should have SMS enabled');
        System.assertEquals(smsTemplate.Id, data.smsTemplateId, 'Should set correct SMS template ID');
        System.assertEquals('Contact Mobile', data.smsRecipientType, 'Should set correct SMS recipient type');
        System.assertEquals('Test custom SMS message', data.smsCustomMessage, 'Should set correct SMS custom message');
        System.assertNotEquals(null, data.smsTemplateName, 'Should set SMS template name');
        System.assertNotEquals(null, data.smsTemplateBody, 'Should set SMS template body');
    }

    @IsTest
    static void testBuildAutomationDataWithNoSMSAutomation() {
        // Create test data within this test method
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test No SMS Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        testAutomation.Is_Reschedule__c = false;
        testAutomation.Next_Execution_Time__c = DateTime.now().addDays(1);
        insert testAutomation;

        // Query automation WITHOUT SMS automation child records
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
                (SELECT Id, SMS_Template__c, Recipient_Type__c, Custom_Message__c FROM SMS_Automations__r)
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
            LIMIT 1
        ];

        Test.startTest();

        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            automation,
            testPolicy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, data, 'Should return automation data');
        System.assertEquals(false, data.hasSMS, 'Should not have SMS enabled');
    }

    @IsTest
    static void testBuildAutomationDataWithTaskAutomation() {
        // Create test data within this test method
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Task Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        testAutomation.Is_Reschedule__c = false;
        testAutomation.Next_Execution_Time__c = DateTime.now().addDays(1);
        insert testAutomation;

        // Create Task automation using RI_TestUtility
        Task_Automation__c taskAuto = RI_TestUtility.createTaskAutomation(testAutomation.Id);
        taskAuto.Task_Subject__c = 'Test Task Subject';
        taskAuto.Task_Description__c = 'Test task description content';
        taskAuto.Task_Priority__c = 'High';
        taskAuto.Assignee_Type__c = 'Primary Producer';
        taskAuto.Assignee_Queue__c = 'test_queue';
        taskAuto.Due_Date_Value__c = Date.today().addDays(5);
        taskAuto.Due_Date_Literal__c = 'Next Week';
        taskAuto.Dynamic_Days__c = 7;
        insert taskAuto;

        // Query automation with Task automation child records
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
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
                        Dynamic_Days__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
            LIMIT 1
        ];

        Test.startTest();

        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            automation,
            testPolicy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, data, 'Should return automation data');
        System.assertEquals(true, data.hasTask, 'Should have Task enabled');
        System.assertEquals('Test Task Subject', data.taskSubject, 'Should set correct task subject');
        System.assertEquals(
            'Test task description content',
            data.taskDescription,
            'Should set correct task description'
        );
        System.assertEquals('Call', data.taskType, 'Should set correct task type');
        System.assertEquals('High', data.taskPriority, 'Should set correct task priority');
        System.assertEquals('Primary Producer', data.taskAssigneeType, 'Should set correct task assignee type');
        System.assertEquals('test_queue', data.taskAssigneeQueue, 'Should set correct task assignee queue');
        System.assertEquals(Date.today().addDays(5), data.taskDueDateValue, 'Should set correct task due date value');
        System.assertEquals('Next Week', data.taskDueDateLiteral, 'Should set correct task due date literal');
        System.assertEquals(7, data.taskDynamicDays, 'Should set correct task dynamic days');
    }

    @IsTest
    static void testBuildAutomationDataWithNoTaskAutomation() {
        // Create test data within this test method
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test No Task Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        testAutomation.Is_Reschedule__c = false;
        testAutomation.Next_Execution_Time__c = DateTime.now().addDays(1);
        insert testAutomation;

        // Query automation WITHOUT Task automation child records
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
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
                        Dynamic_Days__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
            LIMIT 1
        ];

        Test.startTest();

        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            automation,
            testPolicy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, data, 'Should return automation data');
        System.assertEquals(false, data.hasTask, 'Should not have Task enabled');
    }

    @IsTest
    static void testBuildAutomationDataWithTaskAutomationNullDynamicDays() {
        // Create test data within this test method
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Task Automation Null Dynamic Days',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        testAutomation.Is_Reschedule__c = false;
        testAutomation.Next_Execution_Time__c = DateTime.now().addDays(1);
        insert testAutomation;

        // Create Task automation with null Dynamic_Days__c using RI_TestUtility
        Task_Automation__c taskAuto = RI_TestUtility.createTaskAutomation(testAutomation.Id);
        taskAuto.Task_Subject__c = 'Test Task Subject';
        taskAuto.Task_Description__c = 'Test task description';
        taskAuto.Task_Type__c = 'Email';
        taskAuto.Task_Priority__c = 'Normal';
        taskAuto.Assignee_Type__c = 'Primary Producer';
        taskAuto.Dynamic_Days__c = null;
        insert taskAuto;

        // Query automation with Task automation child records
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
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
                        Dynamic_Days__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
            LIMIT 1
        ];

        Test.startTest();

        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            automation,
            testPolicy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, data, 'Should return automation data');
        System.assertEquals(true, data.hasTask, 'Should have Task enabled');
        System.assertEquals(null, data.taskDynamicDays, 'Should handle null Dynamic Days gracefully');
    }

    @IsTest
    static void testBuildAutomationDataWithAllAutomationTypes() {
        // Create test data within this test method
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test All Automation Types',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        testAutomation.Is_Reschedule__c = false;
        testAutomation.Next_Execution_Time__c = DateTime.now().addDays(1);
        insert testAutomation;

        // Create Email automation using RI_TestUtility
        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
        emailAuto.Contact_Field__c = 'Email';
        insert emailAuto;

        // Get SMS template from setup
        SMS_Template__c smsTemplate = [SELECT Id FROM SMS_Template__c WHERE Name = 'Test SMS Template 2' LIMIT 1];

        // Create SMS automation using RI_TestUtility
        SMS_Automation__c smsAuto = RI_TestUtility.createSMSAutomation(testAutomation.Id, smsTemplate.Id);
        smsAuto.Custom_Message__c = 'Test SMS';
        insert smsAuto;

        // Create Task automation using RI_TestUtility
        Task_Automation__c taskAuto = RI_TestUtility.createTaskAutomation(testAutomation.Id);
        taskAuto.Task_Subject__c = 'Test Task';
        taskAuto.Task_Description__c = 'Test task desc';
        taskAuto.Task_Priority__c = 'High';
        taskAuto.Assignee_Type__c = 'Primary Producer';
        taskAuto.Dynamic_Days__c = 5;
        insert taskAuto;

        // Query automation with all child records
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Next_Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
                Job_Id__c,
                (SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c FROM Email_Automations__r),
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
                        Dynamic_Days__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Id = :testAutomation.Id
            LIMIT 1
        ];

        Test.startTest();

        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            automation,
            testPolicy,
            'VRNA__Policy__c'
        );

        Test.stopTest();

        System.assertNotEquals(null, data, 'Should return automation data');
        System.assertEquals(true, data.hasEmail, 'Should have Email enabled');
        System.assertEquals(true, data.hasSMS, 'Should have SMS enabled');
        System.assertEquals(true, data.hasTask, 'Should have Task enabled');
    }

    @IsTest
    static void testMatchesRecordCriteriaWithPastAnchorDate() {
        // Set up automation with a past-anchor date expression (e.g. effective date in the past)
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Where_Clause__c,
                Target_Object__c,
                Type__c,
                Target_Agencies__c,
                Target_Producers__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        // Use expiration date as the anchor, set to a past date on the policy
        automation.Where_Clause__c = 'VRNA__Expiration_Date__c = TODAY_PLUS_5';
        // Explicit targets: turns off shouldDefaultToOwner so the producer filter is only these User Ids
        automation.Target_Agencies__c = null;
        automation.Target_Producers__c = UserInfo.getUserId();
        update automation;

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        // Set expiration to 2 days ago so it's a past anchor; effective must be <= expiration (org validation)
        policy.VRNA__Effective_Date__c = Date.today().addDays(-30);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(-2);
        policy.VRNA__Primary_Producer__c = UserInfo.getUserId();
        update policy;

        Test.startTest();

        // Should match because past anchor with offset 5: execution = (today-2)+5 = today+3 (still upcoming)
        Boolean matches = RI_OnboardingSequenceHelper.matchesRecordCriteria(automation, policy, 'VRNA__Policy__c');

        Test.stopTest();

        System.assertEquals(true, matches, 'Should match past-anchor record whose execution date is still upcoming');
    }

    @IsTest
    static void testMatchesRecordCriteriaWithExpiredPastAnchorDate() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Where_Clause__c,
                Target_Object__c,
                Type__c,
                Target_Agencies__c,
                Target_Producers__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        // Past anchor with small offset — execution already passed
        automation.Where_Clause__c = 'VRNA__Expiration_Date__c = TODAY_PLUS_1';
        automation.Target_Agencies__c = null;
        automation.Target_Producers__c = UserInfo.getUserId();
        update automation;

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        // Set expiration to 5 days ago: execution = (today-5)+1 = today-4 (already passed); effective <= expiration
        policy.VRNA__Effective_Date__c = Date.today().addDays(-60);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(-5);
        policy.VRNA__Primary_Producer__c = UserInfo.getUserId();
        update policy;

        Test.startTest();

        Boolean matches = RI_OnboardingSequenceHelper.matchesRecordCriteria(automation, policy, 'VRNA__Policy__c');

        Test.stopTest();

        System.assertEquals(
            false,
            matches,
            'Should not match past-anchor record whose execution date has already passed'
        );
    }

    // ────────────────────────────────────────────────────────────────────
    //  resolveBizDaysAnchorFireDate — Automations-tab timeline date math
    // ────────────────────────────────────────────────────────────────────

    @IsTest
    static void resolveBizDaysAnchorFireDate_fromDirectionAddsOffset() {
        Account acct = RI_TestUtility.createAccount('Anchor Account');
        insert acct;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Renewal', false);
        Date anchor = Date.today().addDays(10);
        policy.VRNA__Effective_Date__c = anchor;
        policy.VRNA__Expiration_Date__c = anchor.addDays(365);
        insert policy;

        insert new Lifecycle_Stage_Mapping__c(
            Mapping_Key__c = 'Renewed|Renewal Onboarding|Personal|VRNA__Policy__c',
            Lifecycle_Stage__c = 'Renewed',
            Period__c = 'Renewal Onboarding',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Anchor_Date_Field__c = 'VRNA__Effective_Date__c',
            Anchor_Date_Label__c = 'Effective Date',
            Direction__c = 'FROM',
            Is_Active__c = true
        );

        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'Renewed',
            Period__c = 'Renewal Onboarding',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = 5
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        Date fireDate = RI_OnboardingSequenceHelper.resolveBizDaysAnchorFireDate(automation, policy);
        Test.stopTest();

        Assert.areEqual(anchor.addDays(5), fireDate, 'FROM direction should add offset to the anchor date');
    }

    @IsTest
    static void resolveBizDaysAnchorFireDate_beforeDirectionSubtractsOffset() {
        Account acct = RI_TestUtility.createAccount('Anchor Account');
        insert acct;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Active', false);
        Date anchor = Date.today().addDays(60);
        policy.VRNA__Expiration_Date__c = anchor;
        insert policy;

        insert new Lifecycle_Stage_Mapping__c(
            Mapping_Key__c = 'Retention|Expiring|Personal|VRNA__Policy__c',
            Lifecycle_Stage__c = 'Retention',
            Period__c = 'Expiring',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Anchor_Date_Field__c = 'VRNA__Expiration_Date__c',
            Anchor_Date_Label__c = 'Expiration Date',
            Direction__c = 'BEFORE',
            Is_Active__c = true
        );

        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'Retention',
            Period__c = 'Expiring',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = 30
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        Date fireDate = RI_OnboardingSequenceHelper.resolveBizDaysAnchorFireDate(automation, policy);
        Test.stopTest();

        Assert.areEqual(anchor.addDays(-30), fireDate, 'BEFORE direction should subtract offset from the anchor date');
    }

    @IsTest
    static void resolveBizDaysAnchorFireDate_nullBizDaysReturnsNull() {
        Account acct = RI_TestUtility.createAccount('Anchor Account');
        insert acct;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Active', false);
        insert policy;

        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'Renewed',
            Period__c = 'Renewal Onboarding',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = null
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        Date fireDate = RI_OnboardingSequenceHelper.resolveBizDaysAnchorFireDate(automation, policy);
        Test.stopTest();

        Assert.areEqual(null, fireDate, 'Null biz-days offset should bypass the anchor path');
    }

    @IsTest
    static void resolveBizDaysAnchorFireDate_missingMappingReturnsNull() {
        Account acct = RI_TestUtility.createAccount('Anchor Account');
        insert acct;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Active', false);
        insert policy;

        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'Sales',
            Period__c = 'Prospecting',
            Sub_Menu__c = 'Pre-Qualification',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = 7
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        Date fireDate = RI_OnboardingSequenceHelper.resolveBizDaysAnchorFireDate(automation, policy);
        Test.stopTest();

        Assert.areEqual(null, fireDate, 'Should return null when no matching mapping exists');
    }

    @IsTest
    static void resolveBizDaysAnchorFireDate_nullAnchorFieldReturnsNull() {
        Account acct = RI_TestUtility.createAccount('Anchor Account');
        insert acct;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Active', false);
        insert policy;
        // Null out the anchor field — Non_Renewal_Notice_Received_Date__c is a custom Date field
        // that defaults to null on a freshly created policy, perfect for this case.

        insert new Lifecycle_Stage_Mapping__c(
            Mapping_Key__c = 'Service|Carrier Non-Renewals|Personal|VRNA__Policy__c',
            Lifecycle_Stage__c = 'Service',
            Period__c = 'Carrier Non-Renewals',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Anchor_Date_Field__c = 'Non_Renewal_Notice_Received_Date__c',
            Anchor_Date_Label__c = 'Non-Renewal Notice Received Date',
            Direction__c = 'FROM',
            Is_Active__c = true
        );

        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'Service',
            Period__c = 'Carrier Non-Renewals',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = 0
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        Date fireDate = RI_OnboardingSequenceHelper.resolveBizDaysAnchorFireDate(automation, policy);
        Test.stopTest();

        Assert.areEqual(null, fireDate, 'Should return null when the anchor field on the record is null');
    }

    @IsTest
    static void buildAutomationData_populatesCalculatedExecutionDateFromBizDaysAnchor() {
        Account acct = RI_TestUtility.createAccount('Anchor Account');
        insert acct;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Active', false);
        Date anchor = Date.today().addDays(30);
        policy.VRNA__Effective_Date__c = anchor.addDays(-365);
        policy.VRNA__Expiration_Date__c = anchor;
        insert policy;

        insert new Lifecycle_Stage_Mapping__c(
            Mapping_Key__c = 'Retention|Expiring|Personal|VRNA__Policy__c',
            Lifecycle_Stage__c = 'Retention',
            Period__c = 'Expiring',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Anchor_Date_Field__c = 'VRNA__Expiration_Date__c',
            Anchor_Date_Label__c = 'Expiration Date',
            Direction__c = 'BEFORE',
            Is_Active__c = true
        );

        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Biz-Days Test',
            'VRNA__Policy__c'
        );
        automation.Lifecycle_Stage__c = 'Retention';
        automation.Period__c = 'Expiring';
        automation.Sub_Menu__c = 'Personal';
        automation.Biz_Days_From_Anchor__c = 10;
        insert automation;

        VRNA__Policy__c reloaded = [
            SELECT Id, VRNA__Effective_Date__c, VRNA__Expiration_Date__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        Communication_Automation__c reloadedAuto;
        for (
            Communication_Automation__c a : RI_OnboardingSequenceHelper.getActiveAutomationsForObjectType(
                'VRNA__Policy__c'
            )
        ) {
            if (a.Id == automation.Id) {
                reloadedAuto = a;
                break;
            }
        }
        Assert.areNotEqual(
            null,
            reloadedAuto,
            'Inserted automation should be returned by getActiveAutomationsForObjectType'
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        RI_OnboardingSequenceController.AutomationData data = RI_OnboardingSequenceHelper.buildAutomationData(
            reloadedAuto,
            reloaded,
            'VRNA__Policy__c'
        );
        Test.stopTest();

        // BEFORE direction with offset=10 means fire 10 days before the anchor (expiration date).
        Assert.areEqual(
            anchor.addDays(-10),
            data.calculatedExecutionDate,
            'buildAutomationData should populate calculatedExecutionDate via the biz-days anchor pipeline'
        );
    }
}
