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

            // Create test automation
            Communication_Automation__c testAutomation = new Communication_Automation__c();
            testAutomation.Name = 'Test Validation Automation';
            testAutomation.Target_Object__c = 'Account';
            testAutomation.Lifecycle_Stage__c = 'Onboarding';
            testAutomation.Schedule_Frequency__c = 'Daily';
            testAutomation.Execution_Time__c = DateTime.now().addDays(1);
            testAutomation.Is_Active__c = true;
            testAutomation.Where_Clause__c = 'Id = \'' + testAccount.Id + '\'';
            insert testAutomation;

            // Create email automation configuration
            Email_Automation__c emailAuto = new Email_Automation__c();
            emailAuto.Communication_Automation__c = testAutomation.Id;
            emailAuto.Email_Template__c = 'test-template-id';
            emailAuto.Sender_Type__c = 'DoNotReply';
            emailAuto.Recipient_Type__c = 'Primary Contact';
            emailAuto.Contact_Field__c = 'Primary_Contact__c';
            insert emailAuto;
        }
    }

    @IsTest
    static void testValidateConditionSuccess() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'Account',
            'Id != null'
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
            'Name != null AND Phone != null'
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
            'Id != null'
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
            ''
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
            'Id != null'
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
            testAutomation.Id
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
            Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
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
            System.assert(true, 'Exception was thrown for null parameters');
        }
        Test.stopTest();
    }

    @IsTest
    static void testCheckDuplicateAutomationWithEmptyParameters() {
        Test.startTest();
        try {
            Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
                '',
                '',
                '',
                false,
                false,
                false,
                ''
            );
            System.assert(false, 'Should have thrown an exception for empty parameters');
        } catch (AuraHandledException e) {
            // Exception was thrown as expected
            System.assert(true, 'Exception was thrown for empty parameters');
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
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('duplicates'), 'Should contain duplicates key');
    }
}
