/**
 * @description Test class for RI_CommAutomationOptionsController
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.AvoidDebugStatements, PMD.DebugsShouldUseLoggingLevel')
@IsTest
private class RI_CommAutomationOptionsController_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Create SMS templates first using RI_TestUtility (if Folder__c field exists)
            SMS_Template__c onboardingTemplate = RI_TestUtility.createSMSTemplate(
                'Test Onboarding SMS',
                'Hi [!VRNA__Policy__c.VRNA__Account__r.Name], your policy [!VRNA__Policy__c.VRNA__Policy_Number__c] is active. Account Type: [!Account.Type]'
            );
            onboardingTemplate.Category__c = 'Notification';

            // Set Folder__c if it exists
            if (Schema.sObjectType.SMS_Template__c.fields.getMap().containsKey('Folder__c')) {
                onboardingTemplate.put('Folder__c', 'Onboarding');
            }
            insert onboardingTemplate;

            SMS_Template__c renewalTemplate = RI_TestUtility.createSMSTemplate(
                'Test Renewal SMS',
                'Your policy renewal is coming up. Contact: [!Contact.FirstName]'
            );
            renewalTemplate.Category__c = 'Reminder';

            // Set Folder__c if it exists
            if (Schema.sObjectType.SMS_Template__c.fields.getMap().containsKey('Folder__c')) {
                renewalTemplate.put('Folder__c', 'Renewal');
            }
            insert renewalTemplate;

            // Create test account
            Account testAccount = RI_TestUtility.createAccount(RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT);
            testAccount.VRNA__Email__c = 'testCommAutomationOptionsController@example.com';
            insert testAccount;

            // Create test policy
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            insert testPolicy;

            // Create test contact using RI_TestUtility
            Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
            testContact.FirstName = 'John';
            testContact.LastName = 'Doe';
            testContact.Email = 'john.doe@test.com';
            testContact.MobilePhone = '555-1234';
            insert testContact;
        }
    }

    @IsTest
    static void testGetPolicyFieldOptions() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Map<String, Object>> fieldOptions = RI_CommAutomationOptionsController.getPolicyFieldOptions();
            Test.stopTest();

            // Verify field options were retrieved
            System.assertNotEquals(null, fieldOptions, 'Field options should not be null');
            System.assert(fieldOptions.size() > 0, 'Should have field options');

            // Verify field option structure
            Map<String, Object> firstField = fieldOptions[0];
            System.assert(firstField.containsKey('label'), 'Field should have label');
            System.assert(firstField.containsKey('value'), 'Field should have value');
            System.assert(firstField.containsKey('dataType'), 'Field should have dataType');
        }
    }

    @IsTest
    static void testGetPolicyFieldOptionsWithCacheable() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            // Test that the cacheable method works
            List<Map<String, Object>> fieldOptions1 = RI_CommAutomationOptionsController.getPolicyFieldOptions();
            List<Map<String, Object>> fieldOptions2 = RI_CommAutomationOptionsController.getPolicyFieldOptions();
            Test.stopTest();

            // Verify both calls return the same result (cached)
            System.assertEquals(fieldOptions1.size(), fieldOptions2.size(), 'Cached results should be the same');
        }
    }

    @IsTest
    static void testGetFieldOptionsWithValidObject() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Map<String, Object>> fieldOptions = RI_CommAutomationOptionsController.getFieldOptions(
                'VRNA__Policy__c'
            );
            Test.stopTest();

            // Verify field options were retrieved
            System.assertNotEquals(null, fieldOptions, 'Field options should not be null');
            System.assert(fieldOptions.size() > 0, 'Should have field options for Policy object');

            // Verify field option structure
            Map<String, Object> firstField = fieldOptions[0];
            System.assert(firstField.containsKey('label'), 'Field should have label');
            System.assert(firstField.containsKey('value'), 'Field should have value');
            System.assert(firstField.containsKey('dataType'), 'Field should have dataType');
        }
    }

    @IsTest
    static void testGetSMSTemplatesWithFolder() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Map<String, String>> smsTemplates = RI_CommAutomationOptionsController.getSMSTemplates('Onboarding');
            Test.stopTest();

            // Verify SMS templates were retrieved
            System.assertNotEquals(null, smsTemplates, 'SMS templates should not be null');

            // If Folder__c field exists, should filter by folder
            if (Schema.sObjectType.SMS_Template__c.fields.getMap().containsKey('Folder__c')) {
                System.assert(smsTemplates.size() > 0, 'Should have SMS templates for Onboarding folder');

                // Verify template structure
                if (smsTemplates.size() > 0) {
                    Map<String, String> firstTemplate = smsTemplates[0];
                    System.assert(firstTemplate.containsKey('label'), 'Template should have label');
                    System.assert(firstTemplate.containsKey('value'), 'Template should have value');
                    System.assert(firstTemplate.containsKey('body'), 'Template should have body');
                }
            }
        }
    }

    @IsTest
    static void testGetSMSTemplatesWithDifferentFolder() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Map<String, String>> renewalTemplates = RI_CommAutomationOptionsController.getSMSTemplates('Renewal');
            Test.stopTest();

            // Verify SMS templates were retrieved
            System.assertNotEquals(null, renewalTemplates, 'SMS templates should not be null');

            // If Folder__c field exists, should filter by folder
            if (Schema.sObjectType.SMS_Template__c.fields.getMap().containsKey('Folder__c')) {
                System.assert(renewalTemplates.size() > 0, 'Should have SMS templates for Renewal folder');
            }
        }
    }

    @IsTest
    static void testGetSMSTemplatesWithNullFolder() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Map<String, String>> smsTemplates = RI_CommAutomationOptionsController.getSMSTemplates(null);
            Test.stopTest();

            // Verify SMS templates were retrieved (should return all active templates)
            System.assertNotEquals(null, smsTemplates, 'SMS templates should not be null');
        }
    }

    @IsTest
    static void testGetSMSTemplatePreviewWithPolicyRecord() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            SMS_Template__c template = [SELECT Id FROM SMS_Template__c WHERE Name = 'Test Onboarding SMS' LIMIT 1];

            Test.startTest();
            String preview = RI_CommAutomationOptionsController.getSMSTemplatePreview(template.Id, testPolicy.Id);
            Test.stopTest();

            // Verify preview was generated
            System.assertNotEquals(null, preview, 'Preview should not be null');
            System.assert(preview.length() > 0, 'Preview should have content');

            // Verify merge fields were resolved (should not contain merge field syntax)
            System.assert(
                !preview.contains('[!VRNA__Policy__c.VRNA__Account__r.Name]'),
                'Should resolve Account name merge field'
            );
        }
    }

    @IsTest
    static void testGetSMSTemplatePreviewWithAccountRecord() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Account testAccount = [
                SELECT Id
                FROM Account
                WHERE VRNA__Email__c = 'testCommAutomationOptionsController@example.com'
                LIMIT 1
            ];

            SMS_Template__c template = [SELECT Id FROM SMS_Template__c WHERE Name = 'Test Onboarding SMS' LIMIT 1];

            Test.startTest();
            String preview = RI_CommAutomationOptionsController.getSMSTemplatePreview(template.Id, testAccount.Id);
            Test.stopTest();

            // Verify preview was generated
            System.assertNotEquals(null, preview, 'Preview should not be null');
            System.assert(preview.length() > 0, 'Preview should have content');

            // Verify Account merge fields were resolved
            System.assert(!preview.contains('[!Account.Type]'), 'Should resolve Account Type merge field');
        }
    }

    @IsTest
    static void testGetSMSTemplatePreviewWithBlankTemplateId() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

            Test.startTest();
            String preview = RI_CommAutomationOptionsController.getSMSTemplatePreview('', testPolicy.Id);
            Test.stopTest();

            // Should return error message
            System.assertNotEquals(null, preview, 'Preview should not be null');
            System.assertEquals('No template selected', preview, 'Should return no template message');
        }
    }

    @IsTest
    static void testGetSMSTemplatePreviewWithNoRecordId() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            SMS_Template__c template = [SELECT Id FROM SMS_Template__c WHERE Name = 'Test Onboarding SMS' LIMIT 1];

            Test.startTest();
            String preview = RI_CommAutomationOptionsController.getSMSTemplatePreview(template.Id, null);
            Test.stopTest();

            // Should return template body without merge field resolution
            System.assertNotEquals(null, preview, 'Preview should not be null');
            System.assert(
                preview.contains('[!VRNA__Policy__c.VRNA__Account__r.Name]'),
                'Should keep merge field syntax when no recordId'
            );
        }
    }
}
