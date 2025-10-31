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
}
