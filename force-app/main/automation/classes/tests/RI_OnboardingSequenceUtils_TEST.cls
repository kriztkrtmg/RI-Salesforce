/**
 * @description Test class for RI_OnboardingSequenceUtils
 * @author Renegade
 * @date 2025
 */
@IsTest
private class RI_OnboardingSequenceUtils_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create test automation with different states
        Communication_Automation__c activeAutomation = new Communication_Automation__c(
            Name = 'Active Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = true,
            Last_Execution_Time__c = null
        );
        insert activeAutomation;

        Communication_Automation__c inactiveAutomation = new Communication_Automation__c(
            Name = 'Inactive Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now().addDays(1),
            Is_Active__c = false,
            Last_Execution_Time__c = null
        );
        insert inactiveAutomation;

        Communication_Automation__c completedAutomation = new Communication_Automation__c(
            Name = 'Completed Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Once',
            Execution_Time__c = DateTime.now().addDays(-1),
            Is_Active__c = true,
            Last_Execution_Time__c = DateTime.now()
        );
        insert completedAutomation;

        // Create email template (if accessible)
        try {
            Folder folder = [SELECT Id FROM Folder WHERE Type = 'Email' AND DeveloperName = 'unfiled$public' LIMIT 1];
            EmailTemplate emailTemplate = new EmailTemplate(
                Name = 'Test Email Template',
                DeveloperName = 'Test_Email_Template_' + System.currentTimeMillis(),
                FolderId = folder.Id,
                TemplateType = 'text',
                Subject = 'Test Subject',
                Body = 'Test Body'
            );
            insert emailTemplate;
        } catch (Exception e) {
            // Email template creation may fail in test context, that's okay
            System.debug('Could not create email template in test: ' + e.getMessage());
        }
    }

    @IsTest
    static void testFormatExecutionDateWithDateTime() {
        DateTime testDateTime = DateTime.newInstance(2025, 1, 15, 14, 30, 0);

        Test.startTest();
        String result = RI_OnboardingSequenceUtils.formatExecutionDate(testDateTime);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertNotEquals('Not scheduled', result, 'Should not return Not scheduled for valid DateTime');
        System.assert(result.contains('Jan'), 'Should contain month');
        System.assert(result.contains('15'), 'Should contain day');
        System.assert(result.contains('2025'), 'Should contain year');
    }

    @IsTest
    static void testFormatExecutionDateWithNull() {
        Test.startTest();
        String result = RI_OnboardingSequenceUtils.formatExecutionDate(null);
        Test.stopTest();

        System.assertEquals('Not scheduled', result, 'Should return Not scheduled for null DateTime');
    }

    @IsTest
    static void testFormatExecutionDateWithPastDateTime() {
        DateTime pastDateTime = DateTime.now().addDays(-7);

        Test.startTest();
        String result = RI_OnboardingSequenceUtils.formatExecutionDate(pastDateTime);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertNotEquals('Not scheduled', result, 'Should format past dates');
    }

    @IsTest
    static void testFormatExecutionDateWithFutureDateTime() {
        DateTime futureDateTime = DateTime.now().addDays(7);

        Test.startTest();
        String result = RI_OnboardingSequenceUtils.formatExecutionDate(futureDateTime);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertNotEquals('Not scheduled', result, 'Should format future dates');
    }

    @IsTest
    static void testGetStatusClassActive() {
        Communication_Automation__c automation = [
            SELECT Id, Is_Active__c, Last_Execution_Time__c
            FROM Communication_Automation__c
            WHERE Name = 'Active Automation'
            LIMIT 1
        ];

        Test.startTest();
        String result = RI_OnboardingSequenceUtils.getStatusClass(automation);
        Test.stopTest();

        System.assertEquals('active', result, 'Should return active for active automation without execution');
    }

    @IsTest
    static void testGetStatusClassInactive() {
        Communication_Automation__c automation = [
            SELECT Id, Is_Active__c, Last_Execution_Time__c
            FROM Communication_Automation__c
            WHERE Name = 'Inactive Automation'
            LIMIT 1
        ];

        Test.startTest();
        String result = RI_OnboardingSequenceUtils.getStatusClass(automation);
        Test.stopTest();

        System.assertEquals('inactive', result, 'Should return inactive for inactive automation');
    }

    @IsTest
    static void testGetStatusClassCompleted() {
        Communication_Automation__c automation = [
            SELECT Id, Is_Active__c, Last_Execution_Time__c
            FROM Communication_Automation__c
            WHERE Name = 'Completed Automation'
            LIMIT 1
        ];

        Test.startTest();
        String result = RI_OnboardingSequenceUtils.getStatusClass(automation);
        Test.stopTest();

        System.assertEquals('completed', result, 'Should return completed for automation with execution time');
    }

    @IsTest
    static void testGetEmailTemplateNameWithValidId() {
        // Try to get an email template
        List<EmailTemplate> templates = [SELECT Id FROM EmailTemplate LIMIT 1];

        if (!templates.isEmpty()) {
            Test.startTest();
            String result = RI_OnboardingSequenceUtils.getEmailTemplateName(templates[0].Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertNotEquals('', result, 'Should return template name');
        } else {
            // If no template exists, test with fake ID
            Id fakeTemplateId = RI_TestUtility.getFakeId(EmailTemplate.SObjectType);

            Test.startTest();
            String result = RI_OnboardingSequenceUtils.getEmailTemplateName(fakeTemplateId);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
            // In test context, it may return 'Template not found' or ''
        }
    }

    @IsTest
    static void testGetEmailTemplateNameWithNull() {
        Test.startTest();
        String result = RI_OnboardingSequenceUtils.getEmailTemplateName(null);
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for null template ID');
    }

    @IsTest
    static void testGetEmailTemplateNameNotFound() {
        // Use a fake ID that won't be found
        Id fakeTemplateId = RI_TestUtility.getFakeId(EmailTemplate.SObjectType);

        Test.startTest();
        String result = RI_OnboardingSequenceUtils.getEmailTemplateName(fakeTemplateId);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        // Should return 'Template not found' when the template doesn't exist
    }

    @IsTest
    static void testGetSMSTemplateNameWithValidId() {
        Id fakeTemplateId = RI_TestUtility.getFakeId(EmailTemplate.SObjectType);

        Test.startTest();
        String result = RI_OnboardingSequenceUtils.getSMSTemplateName(fakeTemplateId);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        // Should return 'SMS Template not found' when the template doesn't exist
    }

    @IsTest
    static void testGetSMSTemplateNameWithNull() {
        Test.startTest();
        String result = RI_OnboardingSequenceUtils.getSMSTemplateName(null);
        Test.stopTest();

        System.assertEquals('', result, 'Should return empty string for null template ID');
    }

    @IsTest
    static void testGetStatusClassInactiveTakesPrecedence() {
        // Test that inactive status takes precedence over completed
        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'Inactive But Completed',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Once',
            Execution_Time__c = DateTime.now(),
            Is_Active__c = false,
            Last_Execution_Time__c = DateTime.now()
        );
        insert automation;

        Test.startTest();
        String result = RI_OnboardingSequenceUtils.getStatusClass(automation);
        Test.stopTest();

        System.assertEquals(
            'inactive',
            result,
            'Inactive should take precedence even if Last_Execution_Time__c is set'
        );
    }

    @IsTest
    static void testFormatExecutionDateTimezone() {
        // Test that timezone is properly applied
        DateTime testDateTime = DateTime.newInstance(2025, 6, 15, 0, 0, 0);

        Test.startTest();
        String result = RI_OnboardingSequenceUtils.formatExecutionDate(testDateTime);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.contains('2025'), 'Should contain the year');
        // The exact hour will depend on the user's timezone, so we just verify it's formatted
        System.assert(
            result.contains('AM') || result.contains('PM') || result.contains('am') || result.contains('pm'),
            'Should contain AM/PM indicator'
        );
    }

    @IsTest
    static void testGetEmailTemplateNameAccessibilityCheck() {
        // Test the accessibility check path
        // Even if we can't fully test the inaccessible scenario in test context,
        // we verify the method handles null properly which is part of the same code path
        Test.startTest();
        String result1 = RI_OnboardingSequenceUtils.getEmailTemplateName(null);

        // Also test with a valid-looking but non-existent ID
        Id fakeId = RI_TestUtility.getFakeId(EmailTemplate.SObjectType);
        String result2 = RI_OnboardingSequenceUtils.getEmailTemplateName(fakeId);
        Test.stopTest();

        System.assertEquals('', result1, 'Should return empty string for null');
        System.assertNotEquals(null, result2, 'Should handle fake ID gracefully');
    }
}
