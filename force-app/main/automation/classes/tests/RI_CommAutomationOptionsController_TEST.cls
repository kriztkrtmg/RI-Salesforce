/**
 * @description Test class for RI_CommAutomationOptionsController
 * @author Binod Mishra
 * @date 2024
 */
@SuppressWarnings('PMD.AvoidDebugStatements, PMD.DebugsShouldUseLoggingLevel')
@IsTest
private class RI_CommAutomationOptionsController_TEST {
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
        }
    }

    @IsTest
    static void testGetEmailTemplates() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Map<String, String>> emailTemplates = RI_CommAutomationOptionsController.getEmailTemplates();
            Test.stopTest();

            // Verify email templates were retrieved
            System.assertNotEquals(null, emailTemplates, 'Email templates should not be null');
            // Note: In test context, there might not be any email templates, so we just verify the method doesn't throw an exception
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
    static void testGetEmailTemplatesWithCacheable() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            // Test that the cacheable method works
            List<Map<String, String>> emailTemplates1 = RI_CommAutomationOptionsController.getEmailTemplates();
            List<Map<String, String>> emailTemplates2 = RI_CommAutomationOptionsController.getEmailTemplates();
            Test.stopTest();

            // Verify both calls return the same result (cached)
            System.assertEquals(emailTemplates1.size(), emailTemplates2.size(), 'Cached results should be the same');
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
}
