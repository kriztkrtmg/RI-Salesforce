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

    /**
     * @description Catch-up window baseline must be anchored at insert so that the first daily
     *              fire after creation has lookback = 0 biz days (no catch-up sweep on a brand-new
     *              automation). Mirrors RI_CommAutomationScheduler.finish() touch-point.
     */
    @IsTest
    static void testSaveAutomationSetsCatchupBaselineTimeOnInsert() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.automationName = 'Test Catchup Baseline On Insert';
        automationData.targetObject = 'VRNA__Policy__c';
        automationData.lifecycleStage = 'New Business';
        automationData.period = 'Onboarding';
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;
        automationData.description = 'Verifies Catchup_Baseline_Time__c anchored on create';
        automationData.whereClause = 'Id = \'' + testPolicy.Id + '\'';
        automationData.enableEmail = true;
        automationData.emailTemplateId = 'test-template-id';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Primary_Contact__c';
        automationData.ownerId = UserInfo.getUserId();

        Test.startTest();
        String newId = RI_CommAutomationSaveHelper.saveAutomation(automationData);
        Test.stopTest();

        Communication_Automation__c saved = [
            SELECT Catchup_Baseline_Time__c
            FROM Communication_Automation__c
            WHERE Id = :newId
        ];
        Assert.areNotEqual(
            null,
            saved.Catchup_Baseline_Time__c,
            'saveAutomation insert must set Catchup_Baseline_Time__c'
        );
        Assert.isTrue(
            saved.Catchup_Baseline_Time__c.getTime() > DateTime.now().addMinutes(-5).getTime(),
            'Catchup_Baseline_Time__c must be ~now()'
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

    /**
     * @description Bug ref: subscription-scope spec, integration with saveAutomation.
     *              Saving with targetProducers populated should create activation rows
     *              for the owner plus each producer.
     */
    @IsTest
    static void testSaveAutomationWithTargetProducers() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Two extra users so we can populate targetProducers
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User producerA;
        User producerB;
        // Wrap User inserts in System.runAs to avoid MIXED_DML_OPERATION errors
        System.runAs(new User(Id = UserInfo.getUserId())) {
            producerA = new User(
                FirstName = 'Producer',
                LastName = 'A',
                Email = 'producer-a@example.invalid',
                Username = 'producer-a@example.invalid.' + System.currentTimeMillis(),
                Alias = 'pa',
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = p.Id,
                IsActive = true
            );
            producerB = new User(
                FirstName = 'Producer',
                LastName = 'B',
                Email = 'producer-b@example.invalid',
                Username = 'producer-b@example.invalid.' + System.currentTimeMillis(),
                Alias = 'pb',
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = p.Id,
                IsActive = true
            );
            insert new List<User>{ producerA, producerB };
        }

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.automationName = 'Test Save With Producers';
        automationData.targetObject = 'VRNA__Policy__c';
        automationData.lifecycleStage = 'New Business';
        automationData.period = 'Onboarding';
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;
        automationData.description = 'integration test for targetProducers fan-out';
        automationData.whereClause = 'Id = \'' + testPolicy.Id + '\'';
        automationData.enableEmail = true;
        automationData.emailTemplateId = 'test-template-id';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Primary_Contact__c';
        automationData.ownerId = UserInfo.getUserId();
        automationData.targetProducers = String.valueOf(producerA.Id) + ',' + String.valueOf(producerB.Id);

        Test.startTest();
        String automationId = RI_CommAutomationSaveHelper.saveAutomation(automationData);
        Test.stopTest();

        Set<Id> actual = new Set<Id>();
        for (Communication_Automation_User_Activation__c r : [
            SELECT User__c
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :automationId
        ]) {
            actual.add(r.User__c);
        }
        System.assertEquals(3, actual.size(), 'Expected owner + 2 producers.');
        System.assert(actual.contains(UserInfo.getUserId()), 'Owner must be present.');
        System.assert(actual.contains(producerA.Id), 'Producer A must be present.');
        System.assert(actual.contains(producerB.Id), 'Producer B must be present.');
    }

    /**
     * @description Bug ref: subscription-scope spec, wipe-and-recreate semantics on update.
     *              First save with producer A → activations contain A. Update to producers B+C →
     *              activations contain B and C (and owner), no A.
     */
    @IsTest
    static void testUpdateAutomationSwapsSubscribers() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User producerA;
        User producerB;
        User producerC;
        // Wrap User inserts in System.runAs to avoid MIXED_DML_OPERATION errors
        System.runAs(new User(Id = UserInfo.getUserId())) {
            producerA = new User(
                FirstName = 'Swap',
                LastName = 'A',
                Email = 'swap-a@example.invalid',
                Username = 'swap-a@example.invalid.' + System.currentTimeMillis(),
                Alias = 'sa',
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = p.Id,
                IsActive = true
            );
            producerB = new User(
                FirstName = 'Swap',
                LastName = 'B',
                Email = 'swap-b@example.invalid',
                Username = 'swap-b@example.invalid.' + System.currentTimeMillis(),
                Alias = 'sb',
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = p.Id,
                IsActive = true
            );
            producerC = new User(
                FirstName = 'Swap',
                LastName = 'C',
                Email = 'swap-c@example.invalid',
                Username = 'swap-c@example.invalid.' + System.currentTimeMillis(),
                Alias = 'sc',
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = p.Id,
                IsActive = true
            );
            insert new List<User>{ producerA, producerB, producerC };
        }

        RI_CommAutomationWrapperHelper.AutomationData automationData = new RI_CommAutomationWrapperHelper.AutomationData();
        automationData.automationName = 'Test Swap Subscribers';
        automationData.targetObject = 'VRNA__Policy__c';
        automationData.lifecycleStage = 'New Business';
        automationData.period = 'Onboarding';
        automationData.scheduleFrequency = 'Daily';
        automationData.executionTime = '2025-12-31T10:00:00.000Z';
        automationData.isActive = true;
        automationData.description = 'integration test for update swap';
        automationData.whereClause = 'Id = \'' + testPolicy.Id + '\'';
        automationData.enableEmail = true;
        automationData.emailTemplateId = 'test-template-id';
        automationData.emailSenderType = 'DoNotReply';
        automationData.emailRecipientType = 'Primary Contact';
        automationData.emailContactField = 'Primary_Contact__c';
        automationData.ownerId = UserInfo.getUserId();
        automationData.targetProducers = String.valueOf(producerA.Id);

        Test.startTest();
        // Initial save: producer A
        String automationId = RI_CommAutomationSaveHelper.saveAutomation(automationData);

        // Update: swap to producers B and C
        automationData.targetProducers = String.valueOf(producerB.Id) + ',' + String.valueOf(producerC.Id);
        RI_CommAutomationSaveHelper.updateAutomation(automationId, automationData);
        Test.stopTest();

        Set<Id> actual = new Set<Id>();
        for (Communication_Automation_User_Activation__c r : [
            SELECT User__c
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :automationId
        ]) {
            actual.add(r.User__c);
        }
        System.assertEquals(3, actual.size(), 'After swap: owner + B + C = 3 (A wiped).');
        System.assert(actual.contains(UserInfo.getUserId()), 'Owner must remain after update.');
        System.assert(actual.contains(producerB.Id), 'Producer B must be present after swap.');
        System.assert(actual.contains(producerC.Id), 'Producer C must be present after swap.');
        System.assert(!actual.contains(producerA.Id), 'Producer A must NOT be present after swap.');
    }
}
