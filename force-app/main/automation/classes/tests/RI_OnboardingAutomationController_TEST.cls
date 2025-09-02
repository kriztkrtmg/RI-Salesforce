/**
 * @description Comprehensive test class for RI_OnboardingAutomationController
 * @author Binod Mishra
 * @date 2024
 */
@IsTest
private class RI_OnboardingAutomationController_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;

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
    static void testHandleOnboardingToggleEnable() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.handleOnboardingToggle(
            automation.Id,
            policy.Id,
            'VRNA__Policy__c',
            true
        );

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for successful toggle enable');
    }

    @IsTest
    static void testHandleOnboardingToggleDisable() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.handleOnboardingToggle(
            automation.Id,
            policy.Id,
            'VRNA__Policy__c',
            false
        );

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for successful toggle disable');
    }

    @IsTest
    static void testHandleOnboardingToggleWithInvalidAutomationId() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.handleOnboardingToggle(
            'invalid-id',
            policy.Id,
            'VRNA__Policy__c',
            true
        );

        Test.stopTest();

        System.assertEquals(false, result, 'Should return false for invalid automation ID');
    }

    @IsTest
    static void testHandleOnboardingToggleWithInvalidRecordId() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.handleOnboardingToggle(
            automation.Id,
            'invalid-id',
            'VRNA__Policy__c',
            true
        );

        Test.stopTest();

        // The method returns true even with invalid record IDs as it handles exceptions gracefully
        System.assertEquals(true, result, 'Should return true for invalid record ID');
    }

    @IsTest
    static void testHandleOnboardingToggleWithNullParameters() {
        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.handleOnboardingToggle(null, null, null, null);

        Test.stopTest();

        System.assertEquals(false, result, 'Should return false for null parameters');
    }

    @IsTest
    static void testHandlePolicyOnboardingToggleEnable() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.handlePolicyOnboardingToggle(automation.Id, policy.Id, true);

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for successful policy toggle enable');
    }

    @IsTest
    static void testHandlePolicyOnboardingToggleDisable() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.handlePolicyOnboardingToggle(
            automation.Id,
            policy.Id,
            false
        );

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for successful policy toggle disable');
    }

    @IsTest
    static void testHandlePolicyOnboardingToggleWithInvalidIds() {
        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.handlePolicyOnboardingToggle(
            'invalid-automation-id',
            'invalid-policy-id',
            true
        );

        Test.stopTest();

        System.assertEquals(false, result, 'Should return false for invalid IDs');
    }

    @IsTest
    static void testGetOnboardingStatusEnabled() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.getOnboardingStatus(automation.Id, policy.Id);

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true when no skipped records exist');
    }

    @IsTest
    static void testGetOnboardingStatusWithSkippedRecord() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create a skipped automation record
        Skipped_Automation__c skippedRecord = new Skipped_Automation__c(
            Communication_Automation__c = automation.Id,
            Target_Record_ID__c = policy.Id,
            Target_Record_Type__c = 'VRNA__Policy__c',
            Skipped_Date__c = Date.today(),
            Next_Execution_Date__c = Date.today().addDays(1),
            Active__c = true
        );
        insert skippedRecord;

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.getOnboardingStatus(automation.Id, policy.Id);

        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when skipped record exists');
    }

    @IsTest
    static void testGetOnboardingStatusWithInactiveSkippedRecord() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create an inactive skipped automation record
        Skipped_Automation__c skippedRecord = new Skipped_Automation__c(
            Communication_Automation__c = automation.Id,
            Target_Record_ID__c = policy.Id,
            Target_Record_Type__c = 'VRNA__Policy__c',
            Skipped_Date__c = Date.today(),
            Next_Execution_Date__c = Date.today().addDays(1),
            Active__c = false
        );
        insert skippedRecord;

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.getOnboardingStatus(automation.Id, policy.Id);

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true when skipped record is inactive');
    }

    @IsTest
    static void testGetOnboardingStatusWithInvalidAutomationId() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.getOnboardingStatus('invalid-id', policy.Id);

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for invalid automation ID');
    }

    @IsTest
    static void testGetOnboardingStatusWithInvalidRecordId() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.getOnboardingStatus(automation.Id, 'invalid-id');

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for invalid record ID');
    }

    @IsTest
    static void testGetOnboardingStatusWithNullParameters() {
        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.getOnboardingStatus(null, null);

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for null parameters');
    }

    @IsTest
    static void testGetOnboardingStatusWithDifferentRecordType() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.getOnboardingStatus(automation.Id, testAccount.Id);

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for different record type');
    }

    @IsTest
    static void testHandleOnboardingToggleWithException() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.handleOnboardingToggle(
            automation.Id,
            null, // This will cause an exception
            'VRNA__Policy__c',
            true
        );

        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when exception occurs');
    }

    @IsTest
    static void testGetOnboardingStatusWithException() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.getOnboardingStatus(
            automation.Id,
            null // This will cause an exception
        );

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true when exception occurs');
    }

    @IsTest
    static void testHandleOnboardingToggleWithAccountRecord() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.handleOnboardingToggle(
            automation.Id,
            testAccount.Id,
            'Account',
            true
        );

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for account record toggle');
    }

    @IsTest
    static void testHandleOnboardingToggleWithContactRecord() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Create a test contact
        Contact testContact = new Contact(FirstName = 'Test', LastName = 'Contact', AccountId = testAccount.Id);
        insert testContact;

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.handleOnboardingToggle(
            automation.Id,
            testContact.Id,
            'Contact',
            true
        );

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for contact record toggle');
    }
}
