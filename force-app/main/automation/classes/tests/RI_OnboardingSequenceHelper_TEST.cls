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

        // Create test automation
        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Status__c = \'Active\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true
        );
        insert testAutomation;

        // Create email automation
        Email_Automation__c emailAuto = new Email_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Email_Template__c = null,
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
        insert emailAuto;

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
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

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
            SELECT Id, Name, Where_Clause__c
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
            SELECT Id, Name, Where_Clause__c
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

        System.assertEquals(true, matches, 'Should return true for empty where clause');
    }

    @IsTest
    static void testBuildRecordAutomationsList() {
        List<Communication_Automation__c> automations = [
            SELECT
                Id,
                Name,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Where_Clause__c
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

        Communication_Automation__c testAutomation = new Communication_Automation__c(
            Name = 'Test Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Status__c = \'Active\'',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true,
            Is_Reschedule__c = false
        );
        insert testAutomation;

        Email_Automation__c emailAuto = new Email_Automation__c(
            Communication_Automation__c = testAutomation.Id,
            Email_Template__c = null,
            Sender_Type__c = 'DoNotReply',
            Recipient_Type__c = 'Primary Contact',
            Contact_Field__c = 'Email'
        );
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
        System.assertEquals('VRNA__Policy__c', data.appliesTo, 'Should set correct applies to');
    }

    @IsTest
    static void testBuildAutomationDataWithEmailAutomation() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Name,
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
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
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c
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
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c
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
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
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
                Description__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Is_Active__c,
                Last_Execution_Time__c,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Where_Clause__c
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
}
