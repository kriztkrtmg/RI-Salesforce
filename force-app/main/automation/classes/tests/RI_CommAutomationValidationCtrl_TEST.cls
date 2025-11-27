/**
 * @description Comprehensive test class for RI_CommAutomationValidationController
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationValidationCtrl_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test automation using RI_TestUtility
        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        insert testAutomation;

        // Create email automation using RI_TestUtility
        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
        emailAuto.Contact_Field__c = 'Email';
        insert emailAuto;
    }

    @IsTest
    static void testValidateConditionWithEmptyWhereClause() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'VRNA__Policy__c',
            '',
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
    }

    @IsTest
    static void testValidateConditionWithInvalidObject() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'Account',
            'Name != null',
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
    }

    @IsTest
    static void testValidateConditionWithInvalidWhereClause() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            'VRNA__Policy__c',
            'invalidField__c = true',
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
    }

    @IsTest
    static void testValidateConditionWithNullParameters() {
        Test.startTest();

        RI_CommAutomationWrapperHelper.ConditionValidationResult result = RI_CommAutomationValidationController.validateCondition(
            null,
            null,
            null,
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
            'Id = null',
            null,
            null,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return validation result');
    }
}
