/**
 * @description Test class for RI_CommAutomationSaveHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationSaveHelper_TEST {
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
    static void testSaveAutomationSuccess() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create automation data
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.automationName = 'Test Save Automation';
        automationData.targetObject = 'VRNA__Policy__c';
        automationData.lifecycleStage = 'New Business';
        automationData.period = 'Onboarding';
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;
        automationData.description = 'Test automation for saving';
        automationData.whereClause = 'Id = \'' + testPolicy.Id + '\'';
        automationData.enableEmail = true;
        automationData.emailTemplateId = 'test-template-id';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Primary_Contact__c';
        automationData.ownerId = UserInfo.getUserId();

        Test.startTest();
        String automationId = RI_CommAutomationSaveHelper.saveAutomation(automationData);
        Test.stopTest();

        // Verify the result
        System.assertNotEquals(null, automationId, 'Save automation should return an ID');
        System.assertNotEquals('', automationId, 'Save automation should return a non-empty ID');

        // Verify automation was created
        Communication_Automation__c savedAutomation = [
            SELECT Id, Name, Target_Object__c, Lifecycle_Stage__c, Schedule_Frequency__c, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
        ];
        System.assertEquals('Test Save Automation', savedAutomation.Name, 'Automation name should match');
        System.assertEquals('VRNA__Policy__c', savedAutomation.Target_Object__c, 'Target object should match');
        System.assertEquals('New Business', savedAutomation.Lifecycle_Stage__c, 'Lifecycle stage should match');
        System.assertEquals('Daily', savedAutomation.Schedule_Frequency__c, 'Schedule frequency should match');
        System.assertEquals(true, savedAutomation.Is_Active__c, 'Active status should match');

        // Admin owners are now auto-subscribed (previously skipped) so drawer-created
        // automations don't show "0 target records" before any user opts in. Re-evaluate
        // when the drawer ships explicit targeting UI.
        System.assertEquals(
            1,
            [
                SELECT COUNT()
                FROM Communication_Automation_User_Activation__c
                WHERE Communication_Automation__c = :automationId
            ],
            'Expected a self-activation record for the admin owner'
        );
    }

    @IsTest
    static void testSaveAutomationOnDemand() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create automation data for on-demand
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.automationName = 'Test On-Demand Automation';
        automationData.targetObject = 'VRNA__Policy__c';
        automationData.lifecycleStage = 'New Business';
        automationData.period = 'Onboarding';
        automationData.scheduleFrequency = 'Once';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = false;
        automationData.description = 'Test on-demand automation';
        automationData.whereClause = 'Id = \'' + testPolicy.Id + '\'';

        Test.startTest();
        String automationId = RI_CommAutomationSaveHelper.saveAutomation(automationData);
        Test.stopTest();

        // Verify the result
        System.assertNotEquals(null, automationId, 'Save automation should return an ID');

        // Verify automation was created
        Communication_Automation__c savedAutomation = [
            SELECT Id, Name, Schedule_Frequency__c, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
        ];
        System.assertEquals('Test On-Demand Automation', savedAutomation.Name, 'Automation name should match');
        System.assertEquals('Once', savedAutomation.Schedule_Frequency__c, 'Schedule frequency should match');
        System.assertEquals(false, savedAutomation.Is_Active__c, 'Active status should match');
    }

    @IsTest
    static void testSaveAutomationWithInvalidInput() {
        Test.startTest();
        try {
            RI_CommAutomationSaveHelper.saveAutomation(null);
            System.assert(false, 'Should have thrown an exception for null input');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testSaveAutomationWithBlankName() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create automation data with blank name
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.automationName = '';
        automationData.targetObject = 'VRNA__Policy__c';
        automationData.lifecycleStage = 'New Business';
        automationData.period = 'Onboarding';
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;
        automationData.description = 'Test automation with blank name';
        automationData.whereClause = 'Id = \'' + testPolicy.Id + '\'';

        Test.startTest();
        try {
            RI_CommAutomationSaveHelper.saveAutomation(automationData);
            System.assert(false, 'Should have thrown an exception for blank name');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testUpdateAutomationSuccess() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        // Create automation data
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.automationName = 'Test Update Automation';
        automationData.targetObject = 'VRNA__Policy__c';
        automationData.lifecycleStage = 'New Business';
        automationData.period = 'Onboarding';
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;
        automationData.description = 'Test automation for updating';
        automationData.whereClause = 'Id = \'' + testPolicy.Id + '\'';

        // Save the automation first
        String automationId = RI_CommAutomationSaveHelper.saveAutomation(automationData);

        // Update the automation data
        automationData.automationName = 'Updated Test Automation';
        automationData.description = 'Updated description';
        automationData.isActive = false;

        Test.startTest();
        String updatedAutomationId = RI_CommAutomationSaveHelper.updateAutomation(automationId, automationData);
        Test.stopTest();

        // Verify the result
        System.assertEquals(automationId, updatedAutomationId, 'Update should return the same ID');

        // Verify automation was updated
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Name, Description__c, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
        ];
        System.assertEquals('Updated Test Automation', updatedAutomation.Name, 'Automation name should be updated');
        System.assertEquals('Updated description', updatedAutomation.Description__c, 'Description should be updated');
        System.assertEquals(false, updatedAutomation.Is_Active__c, 'Active status should be updated');
    }

    @IsTest
    static void testUpdateAutomationWithInvalidId() {
        // Create automation data
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.automationName = 'Test Update Automation';
        automationData.targetObject = 'VRNA__Policy__c';
        automationData.lifecycleStage = 'New Business';
        automationData.period = 'Onboarding';
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;
        automationData.description = 'Test automation for updating';
        automationData.whereClause = 'Id = \'test\'';

        Test.startTest();
        try {
            RI_CommAutomationSaveHelper.updateAutomation('invalid-id', automationData);
            System.assert(false, 'Should have thrown an exception for invalid ID');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected exception was thrown: ' + e.getMessage());
            Test.stopTest();
        }
    }

    @IsTest
    static void testUpdateAutomationWithNullData() {
        Test.startTest();
        try {
            RI_CommAutomationSaveHelper.updateAutomation('test-id', null);
            System.assert(false, 'Should have thrown an exception for null data');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testUpdateAutomationWithDailyFrequencyNoExecutionTime() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        // Create automation data
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.automationName = 'Test Daily Automation';
        automationData.targetObject = 'VRNA__Policy__c';
        automationData.lifecycleStage = 'New Business';
        automationData.period = 'Onboarding';
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;
        automationData.description = 'Test daily automation';
        automationData.whereClause = 'Id = \'' + testPolicy.Id + '\'';

        // Save the automation first
        String automationId = RI_CommAutomationSaveHelper.saveAutomation(automationData);

        // Update with null execution time for daily frequency
        automationData.executionTime = null;

        Test.startTest();
        try {
            RI_CommAutomationSaveHelper.updateAutomation(automationId, automationData);
            System.assert(false, 'Should have thrown an exception for daily frequency without execution time');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testUpdateAutomationWithNonDailyFrequency() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        // Create automation data
        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.automationName = 'Test Weekly Automation';
        automationData.targetObject = 'VRNA__Policy__c';
        automationData.lifecycleStage = 'New Business';
        automationData.period = 'Onboarding';
        automationData.scheduleFrequency = 'Weekly';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;
        automationData.description = 'Test weekly automation';
        automationData.whereClause = 'Id = \'' + testPolicy.Id + '\'';

        // Save the automation first
        String automationId = RI_CommAutomationSaveHelper.saveAutomation(automationData);

        // Update with null execution time for weekly frequency (should be allowed)
        automationData.executionTime = null;
        automationData.description = 'Updated weekly automation';

        Test.startTest();
        String updatedAutomationId = RI_CommAutomationSaveHelper.updateAutomation(automationId, automationData);
        Test.stopTest();

        // Verify the result
        System.assertEquals(automationId, updatedAutomationId, 'Update should return the same ID');

        // Verify automation was updated
        Communication_Automation__c updatedAutomation = [
            SELECT Id, Description__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
        ];
        System.assertEquals(
            'Updated weekly automation',
            updatedAutomation.Description__c,
            'Description should be updated'
        );
    }
}
