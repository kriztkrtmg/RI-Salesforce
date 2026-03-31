/**
 * @description Test class for RI_CommAutomationValidationController
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutoValidationController_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Create test account first
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.Automated_Insured_Communication__c = true;
            insert testAccount;

            // Create test automation using RI_TestUtility
            Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
                'Test Validation Automation',
                'Account'
            );
            testAutomation.Where_Clause__c = 'Id = \'' + testAccount.Id + '\'';
            insert testAutomation;

            // Create email automation configuration using RI_TestUtility
            Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
            emailAuto.Email_Template__c = 'test-template-id';
            emailAuto.Contact_Field__c = 'Primary_Contact__c';
            insert emailAuto;
        }
    }

    @IsTest
    static void testValidateConditionSuccess() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'Account',
            'Id != null',
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
        System.assertNotEquals(null, result.recordCount, 'Should return record count');
        System.assertNotEquals(null, result.success, 'Should return validity status');
    }

    @IsTest
    static void testValidateConditionWithComplexWhereClause() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'Account',
            'Name != null AND Phone != null',
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
        System.assertNotEquals(null, result.recordCount, 'Should return record count');
        System.assertNotEquals(null, result.success, 'Should return validity status');
    }

    @IsTest
    static void testValidateConditionWithInvalidObject() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'InvalidObject__c',
            'Id != null',
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
        System.assertEquals(0, result.recordCount, 'Should return 0 records for invalid object');
        System.assertEquals(false, result.success, 'Should indicate invalid condition');
    }

    @IsTest
    static void testValidateConditionWithEmptyWhereClause() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'Account',
            '',
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
        System.assertNotEquals(null, result.recordCount, 'Should return record count');
        System.assertNotEquals(null, result.success, 'Should return validity status');
    }

    @IsTest
    static void testValidateConditionWithNullWhereClause() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'Account',
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
        System.assertNotEquals(null, result.recordCount, 'Should return record count');
        System.assertNotEquals(null, result.success, 'Should return validity status');
    }

    @IsTest
    static void testValidateConditionWithNullObject() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            null,
            'Id != null',
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
        System.assertEquals(0, result.recordCount, 'Should return 0 records for null object');
        System.assertEquals(false, result.success, 'Should indicate invalid condition');
    }

    @IsTest
    static void testCheckDuplicateAutomationSuccess() {
        Test.startTest();
        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'Account',
            'Id != null',
            'Onboarding',
            true,
            false,
            false,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('duplicates'), 'Should contain duplicates key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithExcludeId() {
        Communication_Automation__c testAutomation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Test Validation Automation'
            LIMIT 1
        ];

        Test.startTest();
        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'Account',
            'Id != null',
            'Onboarding',
            true,
            false,
            false,
            testAutomation.Id,
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('duplicates'), 'Should contain duplicates key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithDifferentLifecycleStage() {
        Test.startTest();
        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'Account',
            'Id != null',
            'Renewal',
            true,
            false,
            false,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('duplicates'), 'Should contain duplicates key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithAllCommunicationTypes() {
        Test.startTest();
        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'Account',
            'Id != null',
            'Onboarding',
            true,
            true,
            true,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('duplicates'), 'Should contain duplicates key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithNoCommunicationTypes() {
        Test.startTest();
        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'Account',
            'Id != null',
            'Onboarding',
            false,
            false,
            false,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('duplicates'), 'Should contain duplicates key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithNullParameters() {
        Test.startTest();
        try {
            RI_CommAutomationValidationController.checkDuplicateAutomation(
                null,
                null,
                null,
                null,
                null,
                null,
                null,
                null,
                null,
                null
            );
            System.assert(false, 'Should have thrown an exception for null parameters');
        } catch (AuraHandledException e) {
            // Exception was thrown as expected
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testCheckDuplicateAutomationWithEmptyParameters() {
        Test.startTest();
        try {
            RI_CommAutomationValidationController.checkDuplicateAutomation(
                '',
                '',
                '',
                false,
                false,
                false,
                '',
                null,
                null,
                null
            );
            System.assert(false, 'Should have thrown an exception for empty parameters');
        } catch (AuraHandledException e) {
            // Exception was thrown as expected
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testCheckDuplicateAutomationWithInvalidObject() {
        Test.startTest();
        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'InvalidObject__c',
            'Id != null',
            'Onboarding',
            true,
            false,
            false,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('duplicates'), 'Should contain duplicates key');
    }
}
