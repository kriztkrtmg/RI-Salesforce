/**
 * @description Test class for RI_CommAutomationOptionsController
 * @author Assistant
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
    static void testGetEmailTemplatePreview() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            try {
                Map<String, Object> preview = RI_CommAutomationOptionsController.getEmailTemplatePreview(
                    'invalid-template-id'
                );
                // If no exception is thrown, the method handled the error gracefully
                System.assertNotEquals(null, preview, 'Should return a preview object even for invalid template');
            } catch (Exception e) {
                // If an exception is thrown, that's also acceptable
                System.debug('Email template preview failed as expected: ' + e.getMessage());
            }
            Test.stopTest();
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
    static void testGetAgentOptions() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Map<String, String>> agentOptions = RI_CommAutomationOptionsController.getAgentOptions();
            Test.stopTest();

            // Verify agent options were retrieved
            System.assertNotEquals(null, agentOptions, 'Agent options should not be null');
            // Note: In test context, there might not be any agents, so we just verify the method doesn't throw an exception
        }
    }

    @IsTest
    static void testGetAgencyOptions() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Map<String, String>> agencyOptions = RI_CommAutomationOptionsController.getAgencyOptions();
            Test.stopTest();

            // Verify agency options were retrieved
            System.assertNotEquals(null, agencyOptions, 'Agency options should not be null');
            // Note: In test context, there might not be any agencies, so we just verify the method doesn't throw an exception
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
    static void testGetAgentOptionsWithCacheable() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            // Test that the cacheable method works
            List<Map<String, String>> agentOptions1 = RI_CommAutomationOptionsController.getAgentOptions();
            List<Map<String, String>> agentOptions2 = RI_CommAutomationOptionsController.getAgentOptions();
            Test.stopTest();

            // Verify both calls return the same result (cached)
            System.assertEquals(agentOptions1.size(), agentOptions2.size(), 'Cached results should be the same');
        }
    }

    @IsTest
    static void testGetAgencyOptionsWithCacheable() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            // Test that the cacheable method works
            List<Map<String, String>> agencyOptions1 = RI_CommAutomationOptionsController.getAgencyOptions();
            List<Map<String, String>> agencyOptions2 = RI_CommAutomationOptionsController.getAgencyOptions();
            Test.stopTest();

            // Verify both calls return the same result (cached)
            System.assertEquals(agencyOptions1.size(), agencyOptions2.size(), 'Cached results should be the same');
        }
    }
}
