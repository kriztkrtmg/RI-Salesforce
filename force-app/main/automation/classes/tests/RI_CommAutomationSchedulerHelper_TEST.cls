/**
 * @description Test class for RI_CommAutomationSchedulerHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationSchedulerHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.Automated_Insured_Communication__c = true;
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;

        // Create test automation
        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'VRNA__Status__c = \'Active\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;

        // Create email automation
        Email_Automation__c emailAuto = new Email_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Email_Template__c = 'test-template-id',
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
            Task_Type__c = 'Call',
            Task_Priority__c = 'Normal',
            Assignee_Type__c = 'Record Owner'
        );
        insert taskAuto;
    }

    @IsTest
    static void testLoadAutomationWithValidId() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();
        Communication_Automation__c result = RI_CommAutomationSchedulerHelper.loadAutomation(automation.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should load automation successfully');
        System.assertEquals(automation.Id, result.Id, 'Should return the correct automation');
        System.assertEquals('Test Automation', result.Name, 'Should have correct name');
        System.assertEquals('VRNA__Policy__c', result.Target_Object__c, 'Should have correct target object');
        System.assertNotEquals(null, result.Email_Automations__r, 'Should have email automations');
        System.assertNotEquals(null, result.Task_Automations__r, 'Should have task automations');
    }

    @IsTest
    static void testLoadAutomationWithNullId() {
        Test.startTest();
        Communication_Automation__c result = RI_CommAutomationSchedulerHelper.loadAutomation(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for null ID');
    }

    @IsTest
    static void testLoadAutomationWithInvalidId() {
        Test.startTest();
        Communication_Automation__c result = RI_CommAutomationSchedulerHelper.loadAutomation(
            RI_TestUtility.getFakeId(Schema.Communication_Automation__c.SObjectType)
        );
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for invalid ID');
    }

    @IsTest
    static void testBuildTargetQueryWithValidAutomation() {
        Communication_Automation__c automation = [
            SELECT Id, Name, Target_Object__c, Where_Clause__c
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();
        String query = RI_CommAutomationSchedulerHelper.buildTargetQuery(automation);
        Test.stopTest();

        System.assertNotEquals(null, query, 'Should build query successfully');
        System.assert(query.contains('Id') && query.contains('Name'), 'Should contain Id and Name fields');
        System.assert(query.contains('FROM VRNA__Policy__c'), 'Should target correct object');
        System.assert(query.contains('WHERE'), 'Should contain WHERE clause');
    }

    @IsTest
    static void testBuildTargetQueryWithNullAutomation() {
        Test.startTest();
        String query = RI_CommAutomationSchedulerHelper.buildTargetQuery(null);
        Test.stopTest();

        System.assertEquals(
            'SELECT Id FROM Account WHERE Id = null',
            query,
            'Should return default query for null automation'
        );
    }

    @IsTest
    static void testBuildTargetQueryWithAccountTarget() {
        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'Account Automation',
            Target_Object__c = 'Account',
            Where_Clause__c = 'Name = \'Test Account\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert automation;

        Test.startTest();
        String query = RI_CommAutomationSchedulerHelper.buildTargetQuery(automation);
        Test.stopTest();

        System.assertNotEquals(null, query, 'Should build query successfully');
        System.assert(query.contains('FROM Account'), 'Should target Account object');
        System.assert(
            query.contains('Phone') && query.contains('BillingEmail__c') && query.contains('OwnerId'),
            'Should contain Account-specific fields'
        );
    }

    @IsTest
    static void testBuildTargetQueryWithContactTarget() {
        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'Contact Automation',
            Target_Object__c = 'Contact',
            Where_Clause__c = 'Email != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert automation;

        Test.startTest();
        String query = RI_CommAutomationSchedulerHelper.buildTargetQuery(automation);
        Test.stopTest();

        System.assertNotEquals(null, query, 'Should build query successfully');
        System.assert(query.contains('FROM Contact'), 'Should target Contact object');
        System.assert(
            query.contains('Email') && query.contains('Phone') && query.contains('AccountId'),
            'Should contain Contact-specific fields'
        );
    }

    @IsTest
    static void testBuildTargetQueryWithTaskTarget() {
        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'Task Automation',
            Target_Object__c = 'Task',
            Where_Clause__c = 'Status = \'Not Started\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert automation;

        Test.startTest();
        String query = RI_CommAutomationSchedulerHelper.buildTargetQuery(automation);
        Test.stopTest();

        System.assertNotEquals(null, query, 'Should build query successfully');
        System.assert(query.contains('FROM Task'), 'Should target Task object');
        System.assert(
            query.contains('Subject') && query.contains('Description') && query.contains('WhatId'),
            'Should contain Task-specific fields'
        );
    }

    @IsTest
    static void testBuildTargetQueryWithEmptyWhereClause() {
        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'Empty Where Automation',
            Target_Object__c = 'Account',
            Where_Clause__c = '',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert automation;

        Test.startTest();
        String query = RI_CommAutomationSchedulerHelper.buildTargetQuery(automation);
        Test.stopTest();

        System.assertNotEquals(null, query, 'Should build query successfully');
        System.assert(query.contains('FROM Account'), 'Should target Account object');
    }

    @IsTest
    static void testCollectBulkDataWithValidScope() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        List<sObject> scope = new List<sObject>{ policy };

        Test.startTest();
        Map<String, Object> bulkData = RI_CommAutomationSchedulerHelper.collectBulkData(scope, automation);
        Test.stopTest();

        System.assertNotEquals(null, bulkData, 'Should return bulk data map');
        // The exact contents depend on the automation configuration and what data is needed
    }

    @IsTest
    static void testCollectBulkDataWithEmptyScope() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        List<sObject> scope = new List<sObject>();

        Test.startTest();
        Map<String, Object> bulkData = RI_CommAutomationSchedulerHelper.collectBulkData(scope, automation);
        Test.stopTest();

        System.assertNotEquals(null, bulkData, 'Should return bulk data map even with empty scope');
    }

    @IsTest
    static void testCollectBulkDataWithNullScope() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();
        Map<String, Object> bulkData = RI_CommAutomationSchedulerHelper.collectBulkData(null, automation);
        Test.stopTest();

        System.assertNotEquals(null, bulkData, 'Should return bulk data map even with null scope');
    }

    @IsTest
    static void testGetNextExecutionTimeFromJobWithValidId() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();
        DateTime result = RI_CommAutomationSchedulerHelper.getNextExecutionTimeFromJob(automation.Id);
        Test.stopTest();

        // In test context, there won't be any scheduled jobs, so result should be null
        System.assertEquals(null, result, 'Should return null when no scheduled job exists');
    }

    @IsTest
    static void testGetNextExecutionTimeFromJobWithNullId() {
        Test.startTest();
        DateTime result = RI_CommAutomationSchedulerHelper.getNextExecutionTimeFromJob(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for null ID');
    }

    @IsTest
    static void testExtractAutomationIdFromJobNameWithValidFormat() {
        String fakeId = RI_TestUtility.getFakeId(Schema.Communication_Automation__c.SObjectType);
        String jobName = 'Communication Automation - Test Automation (' + fakeId + ')';

        Test.startTest();
        Id result = RI_CommAutomationSchedulerHelper.extractAutomationIdFromJobName(jobName);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should extract ID from valid job name');
        System.assertEquals(fakeId, String.valueOf(result), 'Should extract correct ID');
    }

    @IsTest
    static void testExtractAutomationIdFromJobNameWithInvalidFormat() {
        String jobName = 'Invalid Job Name Format';

        Test.startTest();
        Id result = RI_CommAutomationSchedulerHelper.extractAutomationIdFromJobName(jobName);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for invalid job name format');
    }

    @IsTest
    static void testExtractAutomationIdFromJobNameWithNullName() {
        Test.startTest();
        Id result = RI_CommAutomationSchedulerHelper.extractAutomationIdFromJobName(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for null job name');
    }

    @IsTest
    static void testExtractAutomationIdFromJobNameWithEmptyName() {
        Test.startTest();
        Id result = RI_CommAutomationSchedulerHelper.extractAutomationIdFromJobName('');
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for empty job name');
    }

    @IsTest
    static void testAppendCommunicationFlagsWithAccountObject() {
        String whereClause = 'Name = \'Test Account\'';
        String targetObject = 'Account';

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(whereClause, targetObject);
        Test.stopTest();

        // In test context, the method returns the original whereClause
        System.assertEquals(whereClause, result, 'Should return original where clause in test context');
    }

    @IsTest
    static void testAppendCommunicationFlagsWithPolicyObject() {
        String whereClause = 'VRNA__Status__c = \'Active\'';
        String targetObject = 'VRNA__Policy__c';

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(whereClause, targetObject);
        Test.stopTest();

        // In test context, the method returns the original whereClause
        System.assertEquals(whereClause, result, 'Should return original where clause in test context');
    }

    @IsTest
    static void testAppendCommunicationFlagsWithEmptyWhereClause() {
        String whereClause = '';
        String targetObject = 'Account';

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(whereClause, targetObject);
        Test.stopTest();

        // In test context, the method returns the original whereClause
        System.assertEquals(whereClause, result, 'Should return original where clause in test context');
    }

    @IsTest
    static void testAppendCommunicationFlagsWithNullWhereClause() {
        String whereClause = null;
        String targetObject = 'Account';

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(whereClause, targetObject);
        Test.stopTest();

        // In test context, the method returns the original whereClause
        System.assertEquals(whereClause, result, 'Should return original where clause in test context');
    }

    @IsTest
    static void testAppendCommunicationFlagsWithUnsupportedObject() {
        String whereClause = 'Name = \'Test\'';
        String targetObject = 'Custom_Object__c';

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(whereClause, targetObject);
        Test.stopTest();

        // In test context, the method returns the original whereClause
        System.assertEquals(whereClause, result, 'Should return original where clause in test context');
    }
}
