/**
 * @description Test class for RI_QuoteAssistController
 * @author      Ranjan Koirala
 * @date        2025-08-13
 * @group       Quote Assist
 */
@isTest
private class RI_QuoteAssistController_TEST {
    /**
     * @description Setup test data
     */
    @testSetup
    static void setup() {
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Create test Account
            Account testAccount = RI_TestUtility.createAccount('Test Account for Quote Assist');
            insert testAccount;

            // Create test Policy
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            insert testPolicy;

            // Create test Quote Specialist User
            Profile sysAdminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
            User quoteSpecialist = RI_TestUtility.createUser('Quote', 'Specialist', sysAdminProfile.Id, false);
            quoteSpecialist.Email = 'quotespecialist@test.com';
            insert quoteSpecialist;

            // Create test Carrier Account
            Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');
            carrierAccount.VRNA__Issuing_Carrier__c = true;
            insert carrierAccount;
        }
    }

    /**
     * @description Get the admin user
     * @return User The admin user
     */
    static User getAdminUser() {
        return [SELECT Id FROM User WHERE email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    /**
     * @description Test successful Quote Assist task creation for Non-Written policy
     */
    @isTest
    static void testProcessQuoteAssistNonWrittenPolicy() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            Test.startTest();
            RI_QuoteAssistController.QuoteAssistResponse response = RI_QuoteAssistController.processQuoteAssist(
                policy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier 1\nTest Carrier 2',
                'Additional test information'
            );
            Test.stopTest();

            // Verify response
            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertNotEquals(null, response.taskId, 'Task ID should not be null');
            System.assertEquals(policy.Id, response.redirectRecordId, 'Should redirect to same policy');
            System.assertEquals('same', response.redirectType, 'Redirect type should be same');
            System.assertEquals(null, response.warningMessage, 'No warning message should be present');
            System.assertEquals(true, response.shouldRedirect, 'Should redirect flag should be true');

            // Verify task was created
            Task createdTask = [
                SELECT
                    Id,
                    Subject,
                    Description,
                    Status,
                    Priority,
                    Type,
                    OwnerId,
                    Support_Type__c,
                    Carriers_Requested__c,
                    SLA_1__c,
                    ActivityDate,
                    WhatId
                FROM Task
                WHERE Id = :response.taskId
            ];

            System.assertEquals(
                'Quote Assist Request - ' + policy.Name,
                createdTask.Subject,
                'Task subject should match expected format'
            );
            System.assertEquals(policy.Id, createdTask.WhatId, 'Task should be linked to the same policy');
            System.assert(
                createdTask.Description != null && createdTask.Description.contains('Additional test information'),
                'Task description should include input'
            );
            System.assertEquals('Not Started', createdTask.Status, 'Task status should be Not Started');
            System.assertEquals('High', createdTask.Priority, 'Task priority should be High');
            System.assertEquals('Quote Assist Request', createdTask.Type, 'Task type should be Quote Assist Request');
            System.assertEquals(quoteSpecialist.Id, createdTask.OwnerId, 'Task owner should be the quote specialist');
            System.assertEquals('Quote Only', createdTask.Support_Type__c, 'Support type should match input');
            System.assertEquals(
                'Test Carrier 1\nTest Carrier 2',
                createdTask.Carriers_Requested__c,
                'Carriers requested should match input'
            );
            System.assertNotEquals(null, createdTask.SLA_1__c, 'SLA should be set');
            System.assertEquals(
                createdTask.SLA_1__c.date(),
                createdTask.ActivityDate,
                'Activity date should match SLA date'
            );

            // Verify quote specialist was updated on policy
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Quote_Specialist__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
            ];
            System.assertEquals(
                quoteSpecialist.Id,
                updatedPolicy.Quote_Specialist__c,
                'Quote specialist should be set on policy'
            );
        }
    }

    /**
     * @description Test Quote Assist for Written policy with Written superseding (should show warning)
     */
    @isTest
    static void testProcessQuoteAssistWrittenPolicyWithWrittenSuperseding() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            // Create a Written policy
            VRNA__Policy__c writtenPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
            writtenPolicy.VRNA__Status__c = 'Active';
            insert writtenPolicy;

            // Create a Written superseding policy
            VRNA__Policy__c supersedingPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
            supersedingPolicy.VRNA__Status__c = 'Active';
            insert supersedingPolicy;

            // Link them
            writtenPolicy.VRNA__Superseded_By__c = supersedingPolicy.Id;
            update writtenPolicy;

            Test.startTest();
            RI_QuoteAssistController.QuoteAssistResponse response = RI_QuoteAssistController.processQuoteAssist(
                writtenPolicy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Test info'
            );
            Test.stopTest();

            // Verify response
            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertEquals(null, response.taskId, 'No task should be created');
            System.assertEquals(
                supersedingPolicy.Id,
                response.redirectRecordId,
                'Should redirect to superseding policy'
            );
            System.assertEquals('warning', response.redirectType, 'Redirect type should be warning');
            System.assertNotEquals(null, response.warningMessage, 'Warning message should be present');
            System.assertEquals(true, response.shouldRedirect, 'Should redirect flag should be true');
            System.assert(
                response.warningMessage.contains('superseded by a Written policy'),
                'Warning message should mention Written policy'
            );

            // Verify no task was created
            List<Task> tasks = [
                SELECT Id
                FROM Task
                WHERE WhatId = :writtenPolicy.Id OR WhatId = :supersedingPolicy.Id
            ];
            System.assertEquals(0, tasks.size(), 'No tasks should be created');
        }
    }

    /**
     * @description Test Quote Assist for Written policy with Non-Written superseding
     */
    @isTest
    static void testProcessQuoteAssistWrittenPolicyWithNonWrittenSuperseding() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            // Create a Written policy
            VRNA__Policy__c writtenPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
            writtenPolicy.VRNA__Status__c = 'Active';
            insert writtenPolicy;

            // Create a Non-Written superseding policy (Prospective)
            VRNA__Policy__c supersedingPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            insert supersedingPolicy;

            // Link them
            writtenPolicy.VRNA__Superseded_By__c = supersedingPolicy.Id;
            update writtenPolicy;

            Test.startTest();
            RI_QuoteAssistController.QuoteAssistResponse response = RI_QuoteAssistController.processQuoteAssist(
                writtenPolicy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Test info'
            );
            Test.stopTest();

            // Verify response
            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertNotEquals(null, response.taskId, 'Task ID should not be null');
            System.assertEquals(
                supersedingPolicy.Id,
                response.redirectRecordId,
                'Should redirect to superseding policy'
            );
            System.assertEquals('superseding', response.redirectType, 'Redirect type should be superseding');
            System.assertEquals(null, response.warningMessage, 'No warning message should be present');
            System.assertEquals(true, response.shouldRedirect, 'Should redirect flag should be true');

            // Verify task was created on superseding policy
            Task createdTask = [SELECT Id, WhatId FROM Task WHERE Id = :response.taskId];
            System.assertEquals(
                supersedingPolicy.Id,
                createdTask.WhatId,
                'Task should be linked to superseding policy'
            );

            // Verify quote specialist was updated on superseding policy
            VRNA__Policy__c updatedSupersedingPolicy = [
                SELECT Id, Quote_Specialist__c
                FROM VRNA__Policy__c
                WHERE Id = :supersedingPolicy.Id
            ];
            System.assertEquals(
                quoteSpecialist.Id,
                updatedSupersedingPolicy.Quote_Specialist__c,
                'Quote specialist should be set on superseding policy'
            );
        }
    }

    /**
     * @description Test Quote Assist for Written policy with no superseding (should create shell)
     */
    @isTest
    static void testProcessQuoteAssistWrittenPolicyNoSuperseding() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            // Create a Written policy
            VRNA__Policy__c writtenPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
            writtenPolicy.VRNA__Status__c = 'Active';
            insert writtenPolicy;

            Test.startTest();
            RI_QuoteAssistController.QuoteAssistResponse response = RI_QuoteAssistController.processQuoteAssist(
                writtenPolicy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Test info'
            );
            Test.stopTest();

            // Verify response
            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertNotEquals(null, response.taskId, 'Task ID should not be null');
            System.assertNotEquals(null, response.redirectRecordId, 'Should have redirect record ID');
            System.assertEquals('shell', response.redirectType, 'Redirect type should be shell');
            System.assertEquals(null, response.warningMessage, 'No warning message should be present');
            System.assertEquals(true, response.shouldRedirect, 'Should redirect flag should be true');

            // Verify task was created on remarket shell
            Task createdTask = [SELECT Id, WhatId FROM Task WHERE Id = :response.taskId];
            System.assertNotEquals(
                writtenPolicy.Id,
                createdTask.WhatId,
                'Task should not be linked to original policy'
            );

            // Verify remarket shell was created
            VRNA__Policy__c remarketShell = [
                SELECT Id, RecordType.DeveloperName, VRNA__Prior_Expired_Policy__c, Quote_Specialist__c
                FROM VRNA__Policy__c
                WHERE Id = :createdTask.WhatId
            ];

            System.assert(
                remarketShell.RecordType.DeveloperName.startsWith('Remarket'),
                'Should be a remarket record type'
            );
            System.assertEquals(
                writtenPolicy.Id,
                remarketShell.VRNA__Prior_Expired_Policy__c,
                'Should reference original policy'
            );
            System.assertEquals(
                quoteSpecialist.Id,
                remarketShell.Quote_Specialist__c,
                'Quote specialist should be set on shell'
            );
        }
    }

    /**
     * @description Test that existing Quote Assist tasks are completed when creating new ones
     */
    @isTest
    static void testExistingTasksCompleted() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            // Create existing Quote Assist task
            Id quoteAssistTaskRecordTypeId = UTILS_RecordTypeCache.getRecordTypeId('Task', 'Quote_Assist_Task');
            Task existingTask = new Task(
                RecordTypeId = quoteAssistTaskRecordTypeId,
                WhatId = policy.Id,
                Subject = 'Quote Assist Request - ' + policy.Name,
                Status = 'Not Started',
                Type = 'Quote Assist Request',
                OwnerId = quoteSpecialist.Id
            );
            insert existingTask;

            Test.startTest();
            RI_QuoteAssistController.QuoteAssistResponse response = RI_QuoteAssistController.processQuoteAssist(
                policy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Test info'
            );
            Test.stopTest();

            // Verify existing task was completed
            Task completedTask = [SELECT Id, Status FROM Task WHERE Id = :existingTask.Id];
            System.assertEquals('Completed - Back to Agent', completedTask.Status, 'Existing task should be completed');

            // Verify new task was created
            System.assertNotEquals(null, response.taskId, 'New task ID should not be null');
            System.assertNotEquals(existingTask.Id, response.taskId, 'New task should be different from existing task');
        }
    }

    /**
     * @description Test error handling for invalid policy ID
     */
    @isTest
    static void testProcessQuoteAssistInvalidPolicy() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            Id fakePolicyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

            Test.startTest();
            try {
                RI_QuoteAssistController.processQuoteAssist(
                    fakePolicyId,
                    quoteSpecialist.Id,
                    'Quote Only',
                    'Test Carrier',
                    'Test info'
                );
                System.assert(false, 'Should have thrown an exception');
            } catch (AuraHandledException e) {
                Boolean hasPolicyNotFound = e.getMessage() != null && e.getMessage().contains('Policy not found');
                Boolean hasWrappedError =
                    e.getMessage() != null && e.getMessage().contains('Error creating Quote Assist task');
                System.assert(hasPolicyNotFound || hasWrappedError, 'Error message should indicate policy not found');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test error handling for invalid quote specialist ID
     */
    @isTest
    static void testProcessQuoteAssistInvalidSpecialist() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Id fakeUserId = RI_TestUtility.getFakeId(User.SObjectType);

            Test.startTest();
            try {
                RI_QuoteAssistController.processQuoteAssist(
                    policy.Id,
                    fakeUserId,
                    'Quote Only',
                    'Test Carrier',
                    'Test info'
                );
                System.assert(false, 'Should have thrown an exception');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Error creating Quote Assist task'),
                    'Error message should indicate task creation error'
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test determineTargetRecord fallback when record type does not match Prospective/Remarket/Written
     */
    @isTest
    static void testProcessQuoteAssistUnknownRecordTypeFallback() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            // Find a policy record type that doesn't start with Prospective_/Remarket/Written_
            Map<String, Schema.RecordTypeInfo> rtMap = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName();
            Id otherRtId = null;
            for (String devName : rtMap.keySet()) {
                if (
                    !devName.startsWith('Prospective_') &&
                    !devName.startsWith('Remarket') &&
                    !devName.startsWith('Written_') &&
                    rtMap.get(devName).isActive()
                ) {
                    otherRtId = rtMap.get(devName).getRecordTypeId();
                    break;
                }
            }

            // If no such record type exists in the org, skip this test gracefully
            if (otherRtId == null) {
                return;
            }

            VRNA__Policy__c otherPolicy = RI_TestUtility.createPolicyWithRecordType(
                testAccount.Id,
                otherRtId,
                System.today(),
                System.today().addMonths(12)
            );
            // Avoid restricted picklist issues on unknown record types
            otherPolicy.VRNA__Policy_Type__c = null;
            try {
                insert otherPolicy;
            } catch (DmlException ex) {
                // Skip if org configuration rejects this RT with our minimal fields
                return;
            }

            Test.startTest();
            RI_QuoteAssistController.QuoteAssistResponse response = RI_QuoteAssistController.processQuoteAssist(
                otherPolicy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Info'
            );
            Test.stopTest();

            // Verify response
            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertNotEquals(null, response.taskId, 'Task ID should not be null');
            System.assertEquals(otherPolicy.Id, response.redirectRecordId, 'Should redirect to same policy');
            System.assertEquals('same', response.redirectType, 'Redirect type should be same');

            Task createdTask = [SELECT Id, WhatId FROM Task WHERE Id = :response.taskId];
            System.assertEquals(otherPolicy.Id, createdTask.WhatId, 'Fallback should link task to same policy');
        }
    }

    /**
     * @description Test Quote Assist task creation for Remarket policy
     */
    @isTest
    static void testProcessQuoteAssistRemarketPolicy() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            // Create a Remarket policy
            VRNA__Policy__c remarketPolicy = new VRNA__Policy__c();
            remarketPolicy.VRNA__Account__c = testAccount.Id;
            remarketPolicy.RecordTypeId = RI_TestUtility.POLICY_REMARKET;
            remarketPolicy.VRNA__Status__c = 'Pre-Qualification';
            remarketPolicy.VRNA__Effective_Date__c = System.today();
            remarketPolicy.VRNA__Expiration_Date__c = System.today();
            remarketPolicy.VRNA__Target_Premium__c = 1200;
            remarketPolicy.VRNA__Annualized_Premium__c = 1200;
            remarketPolicy.VRNA__Initial_Premium_Amount__c = 1200;
            remarketPolicy.VRNA__Policy_Type__c = 'Homeowners';
            insert remarketPolicy;

            Test.startTest();
            RI_QuoteAssistController.QuoteAssistResponse response = RI_QuoteAssistController.processQuoteAssist(
                remarketPolicy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Test info'
            );
            Test.stopTest();

            // Verify response
            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertNotEquals(null, response.taskId, 'Task ID should not be null');
            System.assertEquals(remarketPolicy.Id, response.redirectRecordId, 'Should redirect to same policy');
            System.assertEquals('same', response.redirectType, 'Redirect type should be same');

            // Verify task is linked to the same policy
            Task createdTask = [SELECT Id, WhatId FROM Task WHERE Id = :response.taskId];
            System.assertEquals(remarketPolicy.Id, createdTask.WhatId, 'Task should be linked to the same policy');

            // Verify quote specialist was updated on policy
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Quote_Specialist__c
                FROM VRNA__Policy__c
                WHERE Id = :remarketPolicy.Id
            ];

            System.assertEquals(
                quoteSpecialist.Id,
                updatedPolicy.Quote_Specialist__c,
                'Quote specialist should be set on policy'
            );
        }
    }

    /**
     * @description Test Quote Assist for Written policy with Remarket superseding
     */
    @isTest
    static void testProcessQuoteAssistWrittenPolicyWithRemarketSuperseding() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            // Create a Written policy
            VRNA__Policy__c writtenPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
            writtenPolicy.VRNA__Status__c = 'Active';
            insert writtenPolicy;

            // Create a Remarket superseding policy
            VRNA__Policy__c supersedingPolicy = new VRNA__Policy__c();
            supersedingPolicy.VRNA__Account__c = testAccount.Id;
            supersedingPolicy.RecordTypeId = RI_TestUtility.POLICY_REMARKET;
            supersedingPolicy.VRNA__Status__c = 'Pre-Qualification';
            supersedingPolicy.VRNA__Effective_Date__c = System.today();
            supersedingPolicy.VRNA__Expiration_Date__c = System.today();
            supersedingPolicy.VRNA__Target_Premium__c = 1200;
            supersedingPolicy.VRNA__Annualized_Premium__c = 1200;
            supersedingPolicy.VRNA__Initial_Premium_Amount__c = 1200;
            supersedingPolicy.VRNA__Policy_Type__c = 'Homeowners';
            insert supersedingPolicy;

            // Link them
            writtenPolicy.VRNA__Superseded_By__c = supersedingPolicy.Id;
            update writtenPolicy;

            Test.startTest();
            RI_QuoteAssistController.QuoteAssistResponse response = RI_QuoteAssistController.processQuoteAssist(
                writtenPolicy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Test info'
            );
            Test.stopTest();

            // Verify response
            System.assertNotEquals(null, response, 'Response should not be null');
            System.assertNotEquals(null, response.taskId, 'Task ID should not be null');
            System.assertEquals(
                supersedingPolicy.Id,
                response.redirectRecordId,
                'Should redirect to superseding policy'
            );
            System.assertEquals('superseding', response.redirectType, 'Redirect type should be superseding');
            System.assertEquals(null, response.warningMessage, 'No warning message should be present');

            // Verify task was created on superseding policy
            Task createdTask = [SELECT Id, WhatId FROM Task WHERE Id = :response.taskId];
            System.assertEquals(
                supersedingPolicy.Id,
                createdTask.WhatId,
                'Task should be linked to superseding policy'
            );

            // Verify quote specialist was updated on superseding policy
            VRNA__Policy__c updatedSupersedingPolicy = [
                SELECT Id, Quote_Specialist__c
                FROM VRNA__Policy__c
                WHERE Id = :supersedingPolicy.Id
            ];
            System.assertEquals(
                quoteSpecialist.Id,
                updatedSupersedingPolicy.Quote_Specialist__c,
                'Quote specialist should be set on superseding policy'
            );
        }
    }
}
