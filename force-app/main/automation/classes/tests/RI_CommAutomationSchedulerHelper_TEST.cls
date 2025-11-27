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

        // Create test automation using RI_TestUtility
        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'Active\'';
        insert testAutomation;

        // Create email automation using RI_TestUtility
        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
        emailAuto.Email_Template__c = 'test-template-id';
        emailAuto.Contact_Field__c = 'Email';
        insert emailAuto;

        // Create task automation using RI_TestUtility
        Task_Automation__c taskAuto = RI_TestUtility.createTaskAutomation(testAutomation.Id);
        taskAuto.Task_Description__c = 'Test Description';
        taskAuto.Assignee_Type__c = 'CSR';
        insert taskAuto;
    }

    @IsTest
    static void testLoadAutomationWithValidId() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];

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
            SELECT
                Id,
                Job_Id__c,
                Name,
                Target_Object__c,
                Where_Clause__c,
                Target_Agencies__c,
                Target_Producers__c,
                OwnerId,
                Owner.Profile.Name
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
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Account Automation',
            'Account'
        );
        automation.Where_Clause__c = 'Name = \'Test Account\'';
        insert automation;

        Test.startTest();
        String query = RI_CommAutomationSchedulerHelper.buildTargetQuery(automation);
        Test.stopTest();

        System.assertNotEquals(null, query, 'Should build query successfully');
        System.assert(query.contains('FROM Account'), 'Should target Account object');
    }

    @IsTest
    static void testBuildTargetQueryWithContactTarget() {
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Contact Automation',
            'Contact'
        );
        automation.Where_Clause__c = 'Email != null';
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
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Task Automation',
            'Task'
        );
        automation.Where_Clause__c = 'Status = \'Not Started\'';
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
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Empty Where Automation',
            'Account'
        );
        automation.Where_Clause__c = '';
        insert automation;

        Test.startTest();
        String query = RI_CommAutomationSchedulerHelper.buildTargetQuery(automation);
        Test.stopTest();

        System.assertNotEquals(null, query, 'Should build query successfully');
        System.assert(query.contains('FROM Account'), 'Should target Account object');
    }

    @IsTest
    static void testCollectBulkDataWithValidScope() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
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
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
        List<sObject> scope = new List<sObject>();

        Test.startTest();
        Map<String, Object> bulkData = RI_CommAutomationSchedulerHelper.collectBulkData(scope, automation);
        Test.stopTest();

        System.assertNotEquals(null, bulkData, 'Should return bulk data map even with empty scope');
    }

    @IsTest
    static void testCollectBulkDataWithNullScope() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

        Test.startTest();
        Map<String, Object> bulkData = RI_CommAutomationSchedulerHelper.collectBulkData(null, automation);
        Test.stopTest();

        System.assertNotEquals(null, bulkData, 'Should return bulk data map even with null scope');
    }

    @IsTest
    static void testGetNextExecutionTimeFromJobWithValidId() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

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
