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
     * @description Test successful Quote Assist task creation
     */
    @isTest
    static void testProcessQuoteAssistSuccess() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            Test.startTest();
            Id taskId = RI_QuoteAssistController.processQuoteAssist(
                policy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier 1\nTest Carrier 2',
                'Additional test information',
                ''
            );
            Test.stopTest();

            // Verify task was created
            System.assertNotEquals(null, taskId, 'Task ID should not be null');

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
                    ActivityDate
                FROM Task
                WHERE Id = :taskId
            ];

            System.assertEquals(
                'Quote Assist Request - ' + policy.Name,
                createdTask.Subject,
                'Task subject should match expected format'
            );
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
        }
    }

    /**
     * @description Test Quote Assist task creation with file attachments
     */
    @isTest
    static void testProcessQuoteAssistWithFiles() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            // Create test ContentVersion (file)
            ContentVersion cv = new ContentVersion();
            cv.Title = 'Test Document';
            cv.PathOnClient = 'test.pdf';
            cv.VersionData = Blob.valueOf('Test file content');
            cv.IsMajorVersion = true;
            insert cv;

            // Re-query to retrieve ContentDocumentId populated by the platform
            ContentVersion reloadedCv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
            Id cdId = reloadedCv.ContentDocumentId;

            Test.startTest();
            Id taskId = RI_QuoteAssistController.processQuoteAssist(
                policy.Id,
                quoteSpecialist.Id,
                'Quote & Bind',
                'Test Carrier',
                'Test additional info',
                JSON.serialize(new List<String>{ String.valueOf(cdId) })
            );
            Test.stopTest();

            System.assertNotEquals(null, taskId, 'Task ID should not be null');

            // Verify ContentDocumentLink was created
            List<ContentDocumentLink> links = [
                SELECT Id, ContentDocumentId, LinkedEntityId
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :taskId
            ];

            System.assertEquals(1, links.size(), 'Should have one file linked to the task');
            System.assertEquals(cdId, links[0].ContentDocumentId, 'File should be linked to the task');
        }
    }

    /**
     * @description Test Quote Assist task creation for Written policy (should create remarket shell)
     */
    @isTest
    static void testProcessQuoteAssistWrittenPolicy() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            // Create a Written policy
            VRNA__Policy__c writtenPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
            writtenPolicy.VRNA__Status__c = 'Active';
            insert writtenPolicy;

            Test.startTest();
            Id taskId = RI_QuoteAssistController.processQuoteAssist(
                writtenPolicy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Test info',
                ''
            );
            Test.stopTest();

            System.assertNotEquals(null, taskId, 'Task ID should not be null');

            Task createdTask = [SELECT Id, WhatId FROM Task WHERE Id = :taskId];

            // Verify task is linked to a remarket shell (different from original policy)
            System.assertNotEquals(
                writtenPolicy.Id,
                createdTask.WhatId,
                'Task should be linked to remarket shell, not original policy'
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
     * @description Test Quote Assist task creation for Written policy with existing superseding policy
     */
    @isTest
    static void testProcessQuoteAssistWrittenPolicyWithSuperseding() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            // Create a Written policy
            VRNA__Policy__c writtenPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
            writtenPolicy.VRNA__Status__c = 'Active';
            insert writtenPolicy;

            // Create a superseding policy
            VRNA__Policy__c supersedingPolicy = RI_TestUtility.createWrittenPolicy(testAccount.Id, false);
            supersedingPolicy.VRNA__Status__c = 'Active';
            insert supersedingPolicy;

            // Link them
            writtenPolicy.VRNA__Superseded_By__c = supersedingPolicy.Id;
            update writtenPolicy;

            Test.startTest();
            Id taskId = RI_QuoteAssistController.processQuoteAssist(
                writtenPolicy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Test info',
                ''
            );
            Test.stopTest();

            System.assertNotEquals(null, taskId, 'Task ID should not be null');

            Task createdTask = [SELECT Id, WhatId FROM Task WHERE Id = :taskId];

            // Verify task is linked to the superseding policy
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
            Id newTaskId = RI_QuoteAssistController.processQuoteAssist(
                policy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Test info',
                ''
            );
            Test.stopTest();

            // Verify existing task was completed
            Task completedTask = [SELECT Id, Status FROM Task WHERE Id = :existingTask.Id];
            System.assertEquals('Completed - Back to Agent', completedTask.Status, 'Existing task should be completed');

            // Verify new task was created
            System.assertNotEquals(null, newTaskId, 'New task ID should not be null');
            System.assertNotEquals(existingTask.Id, newTaskId, 'New task should be different from existing task');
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
                    'Test info',
                    ''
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
                    'Test info',
                    ''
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
     * @description Test Quote Assist task creation for Prospective policy
     */
    @isTest
    static void testProcessQuoteAssistProspectivePolicy() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            // Create a Prospective policy
            VRNA__Policy__c prospectivePolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            insert prospectivePolicy;

            Test.startTest();
            Id taskId = RI_QuoteAssistController.processQuoteAssist(
                prospectivePolicy.Id,
                quoteSpecialist.Id,
                'Quote & Bind',
                'Test Carrier',
                'Test info',
                ''
            );
            Test.stopTest();

            System.assertNotEquals(null, taskId, 'Task ID should not be null');

            Task createdTask = [SELECT Id, WhatId FROM Task WHERE Id = :taskId];

            // Verify task is linked to the same policy
            System.assertEquals(prospectivePolicy.Id, createdTask.WhatId, 'Task should be linked to the same policy');

            // Verify quote specialist was updated on policy
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Quote_Specialist__c
                FROM VRNA__Policy__c
                WHERE Id = :prospectivePolicy.Id
            ];

            System.assertEquals(
                quoteSpecialist.Id,
                updatedPolicy.Quote_Specialist__c,
                'Quote specialist should be set on policy'
            );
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
            Id taskId = RI_QuoteAssistController.processQuoteAssist(
                otherPolicy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Info',
                ''
            );
            Test.stopTest();

            Task createdTask = [SELECT Id, WhatId FROM Task WHERE Id = :taskId];
            System.assertEquals(otherPolicy.Id, createdTask.WhatId, 'Fallback should link task to same policy');
        }
    }

    /**
     * @description Test document service behavior with empty array JSON (no links created)
     */
    @isTest
    static void testProcessQuoteAssistWithEmptyFileArray() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            Test.startTest();
            Id taskId = RI_QuoteAssistController.processQuoteAssist(
                policy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Info',
                '[]'
            );
            Test.stopTest();

            List<ContentDocumentLink> links = [SELECT Id FROM ContentDocumentLink WHERE LinkedEntityId = :taskId];
            System.assertEquals(0, links.size(), 'No files should be linked when empty array provided');
        }
    }

    /**
     * @description Test document service behavior with invalid JSON (parse error -> no links)
     */
    @isTest
    static void testProcessQuoteAssistWithInvalidJson() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            Test.startTest();
            Id taskId = RI_QuoteAssistController.processQuoteAssist(
                policy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Info',
                'not a json'
            );
            Test.stopTest();

            List<ContentDocumentLink> links = [SELECT Id FROM ContentDocumentLink WHERE LinkedEntityId = :taskId];
            System.assertEquals(0, links.size(), 'No files should be linked when invalid JSON provided');
        }
    }

    /**
     * @description Test document service error path when invalid document Id causes link failure
     */
    @isTest
    static void testProcessQuoteAssistWithInvalidDocumentIds() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];
            User quoteSpecialist = [SELECT Id FROM User WHERE Email = 'quotespecialist@test.com' LIMIT 1];

            Id bogusDocId = RI_TestUtility.getFakeId(ContentDocument.SObjectType);

            Test.startTest();
            try {
                RI_QuoteAssistController.processQuoteAssist(
                    policy.Id,
                    quoteSpecialist.Id,
                    'Quote Only',
                    'Test Carrier',
                    'Info',
                    JSON.serialize(new List<String>{ String.valueOf(bogusDocId) })
                );
                System.assert(false, 'Should have thrown an exception due to invalid document id');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Error creating Quote Assist task') ||
                    e.getMessage().contains('Error linking documents'),
                    'Error should be related to document linking'
                );
            }
            Test.stopTest();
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
            Id taskId = RI_QuoteAssistController.processQuoteAssist(
                remarketPolicy.Id,
                quoteSpecialist.Id,
                'Quote Only',
                'Test Carrier',
                'Test info',
                ''
            );
            Test.stopTest();

            System.assertNotEquals(null, taskId, 'Task ID should not be null');

            Task createdTask = [SELECT Id, WhatId FROM Task WHERE Id = :taskId];

            // Verify task is linked to the same policy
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
}
