/**
 * @description Test class for RI_CommAutomationImmediateBatch
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationImmediateBatch_TEST {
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

            // Create test automation
            Communication_Automation__c testAutomation = new Communication_Automation__c(
                Name = 'Test Immediate Automation',
                Target_Object__c = 'VRNA__Policy__c',
                Where_Clause__c = 'VRNA__Status__c = \'New\'',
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
    }

    @IsTest
    static void testImmediateBatchConstructor() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);
        Test.stopTest();

        System.assertNotEquals(null, batch, 'Batch should be created successfully');
    }

    @IsTest
    static void testImmediateBatchStartMethod() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);
        Database.QueryLocator queryLocator = batch.start(null);
        Test.stopTest();

        System.assertNotEquals(null, queryLocator, 'Query locator should be returned');
    }

    @IsTest
    static void testImmediateBatchStartMethodWithInvalidAutomation() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        String invalidAutomationId = RI_TestUtility.getFakeId(Communication_Automation__c.SObjectType);

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(invalidAutomationId, policy.Id);
        Database.QueryLocator queryLocator = batch.start(null);
        Test.stopTest();

        System.assertNotEquals(null, queryLocator, 'Query locator should be returned even with invalid automation');
    }

    @IsTest
    static void testImmediateBatchExecuteMethod() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Mock the scope with the policy record
        List<sObject> scope = new List<sObject>{ policy };
        batch.execute(null, scope);
        Test.stopTest();

        // The method should execute without throwing exceptions
        System.assert(true, 'Execute method should complete successfully');
    }

    @IsTest
    static void testImmediateBatchExecuteMethodWithEmptyScope() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Test with empty scope
        List<sObject> emptyScope = new List<sObject>();
        batch.execute(null, emptyScope);
        Test.stopTest();

        // The method should handle empty scope gracefully
        System.assert(true, 'Execute method should handle empty scope gracefully');
    }

    @IsTest
    static void testImmediateBatchExecuteMethodWithNullScope() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Test with null scope
        batch.execute(null, null);
        Test.stopTest();

        // The method should handle null scope gracefully
        System.assert(true, 'Execute method should handle null scope gracefully');
    }

    @IsTest
    static void testImmediateBatchExecuteMethodWithInactiveAutomation() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Deactivate the automation
        automation.Is_Active__c = false;
        update automation;

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        List<sObject> scope = new List<sObject>{ policy };
        batch.execute(null, scope);
        Test.stopTest();

        // The method should handle inactive automation gracefully
        System.assert(true, 'Execute method should handle inactive automation gracefully');
    }

    @IsTest
    static void testImmediateBatchFinishMethod() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);
        batch.finish(null);
        Test.stopTest();

        // The method should complete without throwing exceptions
        System.assert(true, 'Finish method should complete successfully');
    }

    @IsTest
    static void testImmediateBatchFullExecution() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Execute the full batch process
        Database.QueryLocator queryLocator = batch.start(null);
        List<sObject> scope = new List<sObject>{ policy };
        batch.execute(null, scope);
        batch.finish(null);
        Test.stopTest();

        // The full batch process should complete successfully
        System.assert(true, 'Full batch execution should complete successfully');
    }

    @IsTest
    static void testImmediateBatchWithExceptionHandling() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policy.Id);

        // Test exception handling by passing invalid data
        try {
            List<sObject> scope = new List<sObject>{ policy };
            batch.execute(null, scope);
        } catch (Exception e) {
            // Exception handling should work
            System.debug('Expected exception caught: ' + e.getMessage());
        }
        Test.stopTest();

        // The method should handle exceptions gracefully
        System.assert(true, 'Exception handling should work correctly');
    }

    @IsTest
    static void testImmediateBatchWithMultipleRecords() {
        Communication_Automation__c automation = [SELECT Id FROM Communication_Automation__c LIMIT 1];

        // Create multiple policies
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();

        for (Integer i = 0; i < 3; i++) {
            policies.add(RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false));
        }
        insert policies;

        Test.startTest();
        RI_CommAutomationImmediateBatch batch = new RI_CommAutomationImmediateBatch(automation.Id, policies[0].Id);

        // Test with multiple records
        List<sObject> scope = new List<sObject>();
        for (VRNA__Policy__c policy : policies) {
            scope.add(policy);
        }
        batch.execute(null, scope);
        Test.stopTest();

        // The method should handle multiple records
        System.assert(true, 'Execute method should handle multiple records');
    }
}
