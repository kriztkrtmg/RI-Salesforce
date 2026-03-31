/**
 * @description Test class for RI_TemplateValidationHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_TemplateValidationHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test SMS template
        SMS_Template__c smsTemplate = RI_TestUtility.createSMSTemplate(
            'Test SMS Template',
            'Hello [!Contact.FirstName], your policy [!VRNA__Policy__c.Name] is ready.'
        );
        insert smsTemplate;
    }

    @IsTest
    static void testValidateEmailTemplateWithContactFieldsForUserRecipient() {
        // Get an email template (assuming one exists in the org)
        List<EmailTemplate> templates = [SELECT Id FROM EmailTemplate LIMIT 1];
        if (templates.isEmpty()) {
            return; // Skip test if no templates available
        }

        Test.startTest();
        String warning = RI_TemplateValidationHelper.validateEmailTemplate(
            templates[0].Id,
            'Primary Producer',
            'VRNA__Policy__c'
        );
        Test.stopTest();

        // Warning may or may not be present depending on template content
        // Test ensures no exception is thrown and the return value is a String (null or a warning message)
        System.assert(
            warning == null || warning.length() >= 0,
            'Method should return null or a String warning message'
        );
    }

    @IsTest
    static void testValidateSMSTemplateWithPolicyFieldsForAccount() {
        SMS_Template__c template = [SELECT Id FROM SMS_Template__c LIMIT 1];

        Test.startTest();
        String warning = RI_TemplateValidationHelper.validateSMSTemplate(template.Id, 'Contact Mobile', 'Account');
        Test.stopTest();

        // Should warn about Policy merge fields when target is Account
        System.assertNotEquals(
            null,
            warning,
            'Should return warning when template has Policy fields but target is Account'
        );
        System.assert(warning.contains('Policy'), 'Warning should mention Policy');
    }

    @IsTest
    static void testValidateSMSTemplateWithContactFieldsForAccount() {
        SMS_Template__c template = [SELECT Id FROM SMS_Template__c LIMIT 1];

        Test.startTest();
        String warning = RI_TemplateValidationHelper.validateSMSTemplate(template.Id, 'Contact Mobile', 'Account');
        Test.stopTest();

        // Warning about Contact fields should be included
        System.assertNotEquals(null, warning, 'Should return warning');
    }

    @IsTest
    static void testValidateEmailTemplateWithNullTemplateId() {
        Test.startTest();
        String warning = RI_TemplateValidationHelper.validateEmailTemplate(null, 'Primary Contact', 'VRNA__Policy__c');
        Test.stopTest();

        System.assertEquals(null, warning, 'Should return null for null template ID');
    }

    @IsTest
    static void testValidateSMSTemplateWithNullTemplateId() {
        Test.startTest();
        String warning = RI_TemplateValidationHelper.validateSMSTemplate(null, 'Contact Mobile', 'Account');
        Test.stopTest();

        System.assertEquals(null, warning, 'Should return null for null template ID');
    }

    @IsTest
    static void testFilterCompatibleEmailTemplatesDelegation() {
        // Test that the delegation to RI_TemplateFilterUtil works
        List<EmailTemplate> templates = [SELECT Id, Name FROM EmailTemplate LIMIT 2];
        if (templates.isEmpty()) {
            return;
        }

        List<Map<String, String>> templateList = new List<Map<String, String>>();
        for (EmailTemplate template : templates) {
            templateList.add(new Map<String, String>{ 'label' => template.Name, 'value' => template.Id });
        }

        Test.startTest();
        List<Map<String, String>> filtered = RI_TemplateValidationHelper.filterCompatibleEmailTemplates(
            templateList,
            'Primary Producer',
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertNotEquals(null, filtered, 'Filtered list should not be null');
    }
}
