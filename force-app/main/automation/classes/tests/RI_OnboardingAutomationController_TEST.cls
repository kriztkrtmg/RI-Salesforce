/**
 * @description Comprehensive test class for RI_OnboardingAutomationController
 * @author Binod Mishra
 * @date 2025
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
    static void testHandleOnboardingToggleEnable() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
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
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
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
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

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
    static void testGetOnboardingStatusEnabled() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.getOnboardingStatus(automation.Id, policy.Id);

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true when no skipped records exist');
    }

    @IsTest
    static void testGetOnboardingStatusWithSkippedRecord() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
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
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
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
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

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
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();

        Boolean result = RI_OnboardingAutomationController.getOnboardingStatus(automation.Id, testAccount.Id);

        Test.stopTest();

        System.assertEquals(true, result, 'Should return true for different record type');
    }

    @IsTest
    static void testHandleOnboardingToggleWithException() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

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
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];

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
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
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
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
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
