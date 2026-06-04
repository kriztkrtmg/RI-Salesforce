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

    // ────────────────────────────────────────────────────────────────────
    //  applyBizDaysAnchorCondition coverage (Biz_Days_From_Anchor feature)
    // ────────────────────────────────────────────────────────────────────

    @IsTest
    static void applyBizDaysAnchorCondition_nullBizDaysReturnsClauseUnchanged() {
        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'New Business',
            Period__c = 'Onboarding',
            Sub_Menu__c = 'New Customer',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = null
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition(
            'VRNA__Status__c = \'New\'',
            automation
        );
        Test.stopTest();

        Assert.areEqual('VRNA__Status__c = \'New\'', result);
    }

    @IsTest
    static void applyBizDaysAnchorCondition_fromDirectionAppendsMinusLiteral() {
        seedMapping('New Business', 'Onboarding', 'New Customer', 'VRNA__Policy__c', 'VRNA__Effective_Date__c', 'FROM');
        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'New Business',
            Period__c = 'Onboarding',
            Sub_Menu__c = 'New Customer',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = 3
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition('', automation);
        Test.stopTest();

        Assert.areEqual('VRNA__Effective_Date__c = TODAY_BIZ_DAYS_MINUS_3', result);
    }

    @IsTest
    static void applyBizDaysAnchorCondition_beforeDirectionAppendsPlusLiteral() {
        seedMapping('Retention', 'Expiring', 'Personal', 'VRNA__Policy__c', 'VRNA__Expiration_Date__c', 'BEFORE');
        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'Retention',
            Period__c = 'Expiring',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = 30
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition(
            'VRNA__Status__c = \'New\'',
            automation
        );
        Test.stopTest();

        Assert.areEqual('(VRNA__Status__c = \'New\') AND VRNA__Expiration_Date__c = TODAY_BIZ_DAYS_PLUS_30', result);
    }

    @IsTest
    static void applyBizDaysAnchorCondition_subMenuBlankFallback() {
        // Seed only a sub-menu-blank row (e.g., Birthdays which has no sub-menu in the seed CSV).
        seedMapping('Events', 'Birthdays', null, 'Contact', 'Birthdate', 'FROM');
        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'Events',
            Period__c = 'Birthdays',
            Sub_Menu__c = null,
            Target_Object__c = 'Contact',
            Biz_Days_From_Anchor__c = 0
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition('', automation);
        Test.stopTest();

        Assert.areEqual('Birthdate = TODAY_BIZ_DAYS_MINUS_0', result);
    }

    @IsTest
    static void applyBizDaysAnchorCondition_missingMappingReturnsClauseUnchanged() {
        // No mapping rows seeded for this combo — graceful pass-through.
        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'Sales',
            Period__c = 'Prospecting',
            Sub_Menu__c = 'Pre-Qualification',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = 5
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition(
            'VRNA__Status__c = \'New\'',
            automation
        );
        Test.stopTest();

        Assert.areEqual('VRNA__Status__c = \'New\'', result, 'Missing mapping should leave clause unchanged');
    }

    @IsTest
    static void applyBizDaysAnchorCondition_nullAutomationReturnsClauseUnchanged() {
        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition('A = \'B\'', null);
        Test.stopTest();
        Assert.areEqual('A = \'B\'', result);
    }

    // ────────────────────────────────────────────────────────────────────
    //  Catch-up window coverage (Task 8 — expands `= literal` to IN-list
    //  when computeLookbackBizDays > 0). See:
    //  docs/superpowers/specs/2026-06-03-automation-catch-up-window-design.md §5
    // ────────────────────────────────────────────────────────────────────

    @IsTest
    static void applyBizDaysAnchorCondition_emitsExactEqualityWhenLookbackZero() {
        // Feature flag off → computeLookbackBizDays returns 0 → legacy `= literal` shape preserved.
        seedMapping('Retention', 'Expiring', 'Personal', 'VRNA__Policy__c', 'VRNA__Expiration_Date__c', 'BEFORE');
        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'Retention',
            Period__c = 'Expiring',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = 30,
            Schedule_Frequency__c = 'Daily',
            Catchup_Baseline_Time__c = DateTime.now().addDays(-5)
            // Feature flag intentionally NOT enabled.
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition('Status = \'Active\'', automation);
        Test.stopTest();

        Assert.isTrue(result.contains('= TODAY_BIZ_DAYS_'), 'Expected exact-equality literal; got ' + result);
        Assert.isTrue(
            !result.contains(' OR '),
            'Lookback=0 must emit a single equality, not OR-of-equalities; got ' + result
        );
    }

    @IsTest
    static void applyBizDaysAnchorCondition_emitsOrOfEqualitiesWhenLookbackPositive() {
        // Feature flag on + Daily + non-null baseline in the past → lookback > 0 → OR-of-equalities shape.
        // Note: we deliberately emit `field = lit OR field = lit OR ...` rather than `field IN (...)` so
        // that processTodayBizDaysPlus/MinusFormat Phase 1 expands each equality on DateTime anchor
        // fields into a day-range (the IN-list shape is not recognized by that expansion).
        enableCatchupFlag();
        seedMapping('Retention', 'Expiring', 'Personal', 'VRNA__Policy__c', 'VRNA__Expiration_Date__c', 'BEFORE');
        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'Retention',
            Period__c = 'Expiring',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = 30,
            Schedule_Frequency__c = 'Daily',
            Catchup_Baseline_Time__c = DateTime.now().addDays(-3)
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition('Status = \'Active\'', automation);
        Test.stopTest();

        Assert.isTrue(result.contains(' OR '), 'Expected OR-of-equalities; got ' + result);
        Assert.isTrue(
            !result.contains(' IN ('),
            'Catch-up must NOT emit IN-list (breaks DateTime anchors); got ' + result
        );
        Assert.isTrue(
            result.contains('(VRNA__Expiration_Date__c = TODAY_BIZ_DAYS_PLUS_30)'),
            'Must include the base biz-day equality (parenthesized for SOQL safety after Phase 1 range expansion); got ' +
            result
        );
        Assert.isTrue(
            result.contains('(VRNA__Expiration_Date__c = TODAY_BIZ_DAYS_PLUS_31)'),
            'Must extend by lookback days (each equality parenthesized); got ' + result
        );
    }

    @IsTest
    static void applyBizDaysAnchorCondition_lookbackPositiveButBizDaysNullPassesThrough() {
        // Even with the catch-up window active, an automation with null Biz_Days_From_Anchor__c
        // must short-circuit at the existing null guard — no IN-list, no `=` predicate, unchanged.
        enableCatchupFlag();
        seedMapping('Retention', 'Expiring', 'Personal', 'VRNA__Policy__c', 'VRNA__Expiration_Date__c', 'BEFORE');
        Communication_Automation__c automation = new Communication_Automation__c(
            Lifecycle_Stage__c = 'Retention',
            Period__c = 'Expiring',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Biz_Days_From_Anchor__c = null,
            Schedule_Frequency__c = 'Daily',
            Catchup_Baseline_Time__c = DateTime.now().addDays(-3)
        );
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        String result = RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition('Status = \'Active\'', automation);
        Test.stopTest();

        Assert.areEqual('Status = \'Active\'', result, 'Legacy automation (null Biz_Days) must pass through unchanged');
    }

    private static void enableCatchupFlag() {
        Automation_Catchup_Settings__c s = Automation_Catchup_Settings__c.getOrgDefaults();
        if (s == null || s.Id == null) {
            s = new Automation_Catchup_Settings__c(SetupOwnerId = UserInfo.getOrganizationId());
        }
        s.Enable_Anchor_Catchup__c = true;
        upsert s;
    }

    private static void seedMapping(
        String stage,
        String period,
        String subMenu,
        String target,
        String anchor,
        String direction
    ) {
        insert new Lifecycle_Stage_Mapping__c(
            Mapping_Key__c = stage + '|' + period + '|' + (subMenu == null ? '' : subMenu) + '|' + target,
            Lifecycle_Stage__c = stage,
            Period__c = period,
            Sub_Menu__c = subMenu,
            Target_Object__c = target,
            Anchor_Date_Field__c = anchor,
            Anchor_Date_Label__c = anchor,
            Direction__c = direction,
            Is_Active__c = true
        );
    }

    // ────────────────────────────────────────────────────────────────────
    //  buildTargetQuery must include the biz-days anchor field in
    //  the SELECT list so LoggingHelper and ProcessedFilter (
    //  can read the value from the returned SObject for dedup keys.
    // ────────────────────────────────────────────────────────────────────

    @IsTest
    static void buildTargetQuery_includesAnchorField_inSelectList_whenBizDaysConfigured() {
        // Use a real Policy date field that is NOT part of RI_CommAutomationFieldDefinitions.POLICY_FIELDS,
        // so we can prove the anchor field gets injected by buildTargetQuery itself (not piggy-backed
        // on the standard dynamic field list).
        String anchorField = 'Cancellation_Notice_Received_Date__c';
        seedMapping('Retention', 'Expiring', 'Personal', 'VRNA__Policy__c', anchorField, 'BEFORE');

        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'BizDays Anchor Select Test',
            Lifecycle_Stage__c = 'Retention',
            Period__c = 'Expiring',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'VRNA__Status__c = \'Active\'',
            Biz_Days_From_Anchor__c = 30,
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert automation;
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        String soql = RI_CommAutomationSchedulerHelper.buildTargetQuery(automation);
        Test.stopTest();

        // The SELECT list (between SELECT and FROM) must include the anchor field.
        String upperSoql = soql.toUpperCase();
        Integer selectIdx = upperSoql.indexOf('SELECT ');
        Integer fromIdx = upperSoql.indexOf(' FROM ');
        Assert.isTrue(selectIdx >= 0 && fromIdx > selectIdx, 'SOQL must have a SELECT...FROM shape: ' + soql);
        String selectClause = soql.substring(selectIdx + 7, fromIdx);
        Assert.isTrue(
            selectClause.toUpperCase().contains(anchorField.toUpperCase()),
            'SELECT list must include the anchor field "' + anchorField + '". Got SELECT clause: ' + selectClause
        );
    }

    @IsTest
    static void buildTargetQuery_omitsAnchorField_whenBizDaysNotConfigured() {
        // Legacy automation (no biz-days) must NOT cause an anchor-field injection.
        // Use a field that is NOT in POLICY_FIELDS so the absence assertion is meaningful.
        String anchorField = 'Cancellation_Notice_Received_Date__c';
        seedMapping('Retention', 'Expiring', 'Personal', 'VRNA__Policy__c', anchorField, 'BEFORE');

        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'Legacy No-BizDays',
            Lifecycle_Stage__c = 'Retention',
            Period__c = 'Expiring',
            Sub_Menu__c = 'Personal',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'VRNA__Status__c = \'Active\'',
            Biz_Days_From_Anchor__c = null,
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert automation;
        RI_CommAutomationSchedulerHelper.clearMappingCache();

        Test.startTest();
        String soql = RI_CommAutomationSchedulerHelper.buildTargetQuery(automation);
        Test.stopTest();

        // The SOQL must still be well-formed and must NOT include the biz-days literal in WHERE,
        // nor inject the anchor field into the SELECT list (since no biz-days config is present).
        Assert.isTrue(soql.contains('FROM VRNA__Policy__c'), 'Query must target Policy: ' + soql);
        Assert.isTrue(!soql.contains('TODAY_BIZ_DAYS_'), 'Legacy automation must not get biz-days literal: ' + soql);
        String upperSoql = soql.toUpperCase();
        Integer selectIdx = upperSoql.indexOf('SELECT ');
        Integer fromIdx = upperSoql.indexOf(' FROM ');
        String selectClause = soql.substring(selectIdx + 7, fromIdx);
        Assert.isTrue(
            !selectClause.toUpperCase().contains(anchorField.toUpperCase()),
            'Legacy automation must not inject anchor field into SELECT. Got: ' + selectClause
        );
    }
}
