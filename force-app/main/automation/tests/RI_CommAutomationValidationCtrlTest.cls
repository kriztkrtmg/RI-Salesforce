/**
 * @description Comprehensive test class for RI_CommAutomationValidationController
 * @author Assistant
 * @date 2024
 */
@IsTest
private class RI_CommAutomationValidationCtrlTest {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', true);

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
    }

    @IsTest
    static void testValidateCondition() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'VRNA__Policy__c',
            'Status__c = \'Active\''
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
        System.assertNotEquals(null, result.success, 'Should have success property');
        System.assertNotEquals(null, result.recordCount, 'Should have record count');
    }

    @IsTest
    static void testValidateConditionWithEmptyWhereClause() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'VRNA__Policy__c',
            ''
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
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
    }

    @IsTest
    static void testValidateConditionWithInvalidWhereClause() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'VRNA__Policy__c',
            'InvalidField__c = \'Value\''
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
    }

    @IsTest
    static void testValidateConditionWithNullParameters() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
    }

    @IsTest
    static void testValidateConditionWithComplexWhereClause() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'VRNA__Policy__c',
            'Status__c = \'Active\' AND CreatedDate = TODAY'
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
    }

    @IsTest
    static void testCheckDuplicateAutomation() {
        Test.startTest();

        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'VRNA__Policy__c',
            'Status__c = \'Active\'',
            'Onboarding',
            true,
            false,
            false,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('existingAutomations'), 'Should contain existingAutomations key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithExclusion() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'VRNA__Policy__c',
            'Status__c = \'Active\'',
            'Onboarding',
            true,
            false,
            false,
            automation.Id
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('existingAutomations'), 'Should contain existingAutomations key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithDifferentCommunicationTypes() {
        Test.startTest();

        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'VRNA__Policy__c',
            'Status__c = \'Active\'',
            'Onboarding',
            false,
            true,
            false,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('existingAutomations'), 'Should contain existingAutomations key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithAllCommunicationTypes() {
        Test.startTest();

        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'VRNA__Policy__c',
            'Status__c = \'Active\'',
            'Onboarding',
            true,
            true,
            true,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('existingAutomations'), 'Should contain existingAutomations key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithNullParameters() {
        Test.startTest();

        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            null,
            null,
            null,
            null,
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('existingAutomations'), 'Should contain existingAutomations key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithEmptyParameters() {
        Test.startTest();

        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            '',
            '',
            '',
            false,
            false,
            false,
            ''
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('existingAutomations'), 'Should contain existingAutomations key');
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
        System.assert(result.containsKey('existingAutomations'), 'Should contain existingAutomations key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithDifferentLifecycleStage() {
        Test.startTest();

        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'VRNA__Policy__c',
            'Status__c = \'Active\'',
            'Renewal',
            true,
            false,
            false,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('existingAutomations'), 'Should contain existingAutomations key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithComplexWhereClause() {
        Test.startTest();

        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'VRNA__Policy__c',
            'Status__c = \'Active\' AND CreatedDate = TODAY',
            'Onboarding',
            true,
            false,
            false,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('existingAutomations'), 'Should contain existingAutomations key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithInvalidWhereClause() {
        Test.startTest();

        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'VRNA__Policy__c',
            'InvalidField__c = \'Value\'',
            'Onboarding',
            true,
            false,
            false,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('existingAutomations'), 'Should contain existingAutomations key');
    }

    @IsTest
    static void testCheckDuplicateAutomationWithInvalidExcludeId() {
        Test.startTest();

        Map<String, Object> result = RI_CommAutomationValidationController.checkDuplicateAutomation(
            'VRNA__Policy__c',
            'Status__c = \'Active\'',
            'Onboarding',
            true,
            false,
            false,
            'invalid-id'
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return duplicate check result');
        System.assert(result.containsKey('hasDuplicates'), 'Should contain hasDuplicates key');
        System.assert(result.containsKey('existingAutomations'), 'Should contain existingAutomations key');
    }
}
