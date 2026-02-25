/**
 * @description Test class for RI_ActivityTimelineController
 * @author Binod Mishra
 * @group RI_ActivityTimeline
 * @last modified on 06/15/2025
 * @last modified by Binod Mishra
 * Modifications Log
 * Ver   Date         Author       Modification
 * 1.0   06/15/2025   Binod Mishra   Initial Version
 */
@IsTest
private class RI_ActivityTimelineController_TEST {
    /**
     * @description Test data setup method
     */
    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Create test account
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            Contact contact = RI_TestUtility.createContactFromAccount(testAccount);
            insert contact;

            // Create carrier account for Proposed_Carrier__c
            Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');
            insert carrierAccount;

            // Create test policy with extended term for endorsement validation
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy.VRNA__Effective_Date__c = Date.today().addDays(-30);
            testPolicy.VRNA__Expiration_Date__c = Date.today().addDays(335);
            insert testPolicy;

            // Create test tasks
            List<Task> tasks = new List<Task>();
            tasks.add(RI_TestUtility.createTask(testAccount.Id));
            tasks.add(RI_TestUtility.createTask(testPolicy.Id));
            insert tasks;

            // Create test events
            List<Event> events = new List<Event>();
            events.add(RI_TestUtility.createEvent(testAccount.Id));
            events.add(RI_TestUtility.createEvent(testPolicy.Id));
            insert events;

            // Create test email messages
            RI_EmailController.sendEmail(
                'test@example.com',
                'from@example.com',
                'cc@example.com',
                'bcc@example.com',
                'Test Subject',
                'This is a test body',
                new List<String>{},
                null,
                testAccount.Id,
                contact.Id
            );
            RI_EmailController.sendEmail(
                'test@example.com',
                'from@example.com',
                'cc@example.com',
                'bcc@example.com',
                'Test Subject',
                'This is a test body',
                new List<String>{},
                null,
                testPolicy.Id,
                contact.Id
            );

            // Create test notes (RI_Notes__c)
            List<RI_Notes__c> notes = new List<RI_Notes__c>{
                new RI_Notes__c(
                    Name = 'Policy Note',
                    Policy__c = testPolicy.Id,
                    Content__c = 'Test note content',
                    Priority__c = 'Medium'
                )
            };
            insert notes;

            // Create test proposed carriers (Quotes)
            List<Proposed_Carrier__c> proposals = new List<Proposed_Carrier__c>{
                new Proposed_Carrier__c(
                    Carrier_Name__c = carrierAccount.Id,
                    Premium__c = 1500.00,
                    Policy__c = testPolicy.Id,
                    Comments__c = 'Test quote comments',
                    Status__c = 'Received from Carrier'
                )
            };
            insert proposals;

            // Create test endorsements (Policy Changes)
            VRNA__Change_Request_Endorsement__c endorsement = RI_TestUtility.createEndorsement(testPolicy.Id);
            insert endorsement;
        }
    }

    /**
     * @description Test method for getting activities for an account
     */
    @IsTest
    static void testGetActivitiesForAccount() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(testAccount.Id);
            Test.stopTest();

            // Verify results - 1 Task + 1 Event + 1 Email (auto-created email tasks are filtered out)
            // Account-level activities do not include Notes, Quotes, or PolicyChanges (those are policy-linked)
            System.assertEquals(3, activities.size(), 'Should return 3 activities for the account');

            // Verify task
            Boolean foundTask = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Task') {
                    foundTask = true;
                    break;
                }
            }
            System.assert(foundTask, 'Should find the test task');

            // Verify event
            Boolean foundEvent = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Event') {
                    foundEvent = true;
                    break;
                }
            }
            System.assert(foundEvent, 'Should find the test event');

            // Verify email
            Boolean foundEmail = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Email') {
                    foundEmail = true;
                    break;
                }
            }
            System.assert(foundEmail, 'Should find the test email');
        }
    }

    /**
     * @description Test method for getting activities for a policy including Notes, Quotes, and PolicyChanges
     */
    @IsTest
    static void testGetActivitiesForPolicy() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(testPolicy.Id);
            Test.stopTest();

            // Verify results - 1 Task + 1 Event + 1 Email + 1 Note + 1 Quote + 1 PolicyChange = 6
            System.assertEquals(6, activities.size(), 'Should return 6 activities for the policy');

            // Verify task
            Boolean foundTask = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Task') {
                    foundTask = true;
                    break;
                }
            }
            System.assert(foundTask, 'Should find the test task');

            // Verify event
            Boolean foundEvent = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Event') {
                    foundEvent = true;
                    break;
                }
            }
            System.assert(foundEvent, 'Should find the test event');

            // Verify email
            Boolean foundEmail = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Email') {
                    foundEmail = true;
                    break;
                }
            }
            System.assert(foundEmail, 'Should find the test email');

            // Verify note
            Boolean foundNote = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Note') {
                    foundNote = true;
                    System.assertEquals('E&O', activity.type, 'Note type should be E&O');
                    break;
                }
            }
            System.assert(foundNote, 'Should find the test note');

            // Verify quote
            Boolean foundQuote = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Quote') {
                    foundQuote = true;
                    System.assertNotEquals(null, activity.premium, 'Quote should have a premium');
                    System.assertNotEquals(null, activity.carrierName, 'Quote should have a carrier name');
                    System.assert(
                        activity.subject.contains(' - '),
                        'Quote subject should be formatted as Carrier - Premium'
                    );
                    break;
                }
            }
            System.assert(foundQuote, 'Should find the test quote');

            // Verify policy change
            Boolean foundPolicyChange = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'PolicyChange') {
                    foundPolicyChange = true;
                    System.assert(
                        activity.subject.contains('Policy Change'),
                        'PolicyChange subject should contain Policy Change'
                    );
                    System.assertNotEquals(
                        null,
                        activity.endorsementEffectiveDate,
                        'PolicyChange should have endorsement effective date'
                    );
                    System.assertNotEquals(null, activity.status, 'PolicyChange should have a status');
                    break;
                }
            }
            System.assert(foundPolicyChange, 'Should find the test policy change');
        }
    }

    /**
     * @description Test method for getting prior policy activities with all activity types
     */
    @IsTest
    static void testGetPriorPolicyActivities() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            // Get the test policy
            VRNA__Policy__c testPolicy = [
                SELECT Id, VRNA__Account__c, VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                LIMIT 1
            ];

            // Create another policy of the same type with extended term
            VRNA__Policy__c priorPolicy = RI_TestUtility.createPolicy(testPolicy.VRNA__Account__c, null, false);
            priorPolicy.VRNA__Effective_Date__c = Date.today().addDays(-30);
            priorPolicy.VRNA__Expiration_Date__c = Date.today().addDays(335);
            insert priorPolicy;

            // Create carrier account for prior policy quotes
            Account carrierAccount = [SELECT Id FROM Account WHERE Name = 'Test Carrier' LIMIT 1];

            // Create activities for the prior policy
            Task priorTask = RI_TestUtility.createTask(priorPolicy.Id);
            insert priorTask;

            Event priorEvent = RI_TestUtility.createEvent(priorPolicy.Id);
            insert priorEvent;

            RI_EmailController.sendEmail(
                'test@example.com',
                'from@example.com',
                'cc@example.com',
                'bcc@example.com',
                'Test Subject',
                'This is a test body',
                new List<String>{},
                null,
                priorPolicy.Id,
                null
            );

            // Create note for prior policy
            insert new RI_Notes__c(
                Name = 'Prior Policy Note',
                Policy__c = priorPolicy.Id,
                Content__c = 'Prior note content',
                Priority__c = 'High'
            );

            // Create quote for prior policy
            insert new Proposed_Carrier__c(
                Carrier_Name__c = carrierAccount.Id,
                Premium__c = 2500.00,
                Policy__c = priorPolicy.Id,
                Comments__c = 'Prior quote comments',
                Status__c = 'Received from Carrier'
            );

            // Create endorsement for prior policy
            VRNA__Change_Request_Endorsement__c priorEndorsement = RI_TestUtility.createEndorsement(priorPolicy.Id);
            insert priorEndorsement;

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getPriorPolicyActivities(testPolicy.Id);
            Test.stopTest();

            // Verify results - 1 Task + 1 Event + 1 Email + 1 Note + 1 Quote + 1 PolicyChange = 6
            System.assertEquals(6, activities.size(), 'Should return 6 activities for prior policies');

            // Verify all activity types are present
            Set<String> foundTypes = new Set<String>();
            for (RI_ActivityWrapper activity : activities) {
                foundTypes.add(activity.activityType);
            }
            System.assert(foundTypes.contains('Task'), 'Should find prior task');
            System.assert(foundTypes.contains('Event'), 'Should find prior event');
            System.assert(foundTypes.contains('Email'), 'Should find prior email');
            System.assert(foundTypes.contains('Note'), 'Should find prior note');
            System.assert(foundTypes.contains('Quote'), 'Should find prior quote');
            System.assert(foundTypes.contains('PolicyChange'), 'Should find prior policy change');
        }
    }

    /**
     * @description Test Quote wrapper field mappings
     */
    @IsTest
    static void testQuoteWrapperFields() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(testPolicy.Id);
            Test.stopTest();

            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Quote') {
                    System.assertEquals('Quote', activity.type, 'Quote type should be Quote');
                    System.assertEquals(1500.00, activity.premium, 'Premium should match');
                    System.assertNotEquals(null, activity.createdDate, 'CreatedDate should be populated');
                    break;
                }
            }
        }
    }

    /**
     * @description Test PolicyChange wrapper field mappings
     */
    @IsTest
    static void testPolicyChangeWrapperFields() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(testPolicy.Id);
            Test.stopTest();

            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'PolicyChange') {
                    System.assertEquals('PolicyChange', activity.type, 'PolicyChange type should be PolicyChange');
                    System.assert(activity.subject.contains('Cancellation'), 'Subject should contain endorsement type');
                    System.assert(activity.subject.contains('Policy Change'), 'Subject should contain Policy Change');
                    System.assertEquals('Finished', activity.status, 'Status should match');
                    System.assertEquals(
                        Date.today().addDays(1),
                        activity.endorsementEffectiveDate,
                        'Effective date should match'
                    );
                    System.assertNotEquals(null, activity.assignedTo, 'AssignedTo should be populated');
                    System.assertNotEquals(null, activity.assignedToId, 'AssignedToId should be populated');
                    break;
                }
            }
        }
    }

    /**
     * @description Test Note wrapper field mappings
     */
    @IsTest
    static void testNoteWrapperFields() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(testPolicy.Id);
            Test.stopTest();

            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Note') {
                    System.assertEquals('Policy Note', activity.subject, 'Note subject should match Name');
                    System.assertEquals(
                        'Test note content',
                        activity.description,
                        'Note description should match Content__c'
                    );
                    System.assertEquals('Medium', activity.priority, 'Note priority should match');
                    System.assertNotEquals(null, activity.assignedTo, 'Note assignedTo should be populated');
                    break;
                }
            }
        }
    }

    /**
     * @description Test that getActivities includes activities from 2 levels of prior expired policies
     */
    @IsTest
    static void testGetActivitiesWithTwoPriorExpiredPolicies() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

            // Level 2 prior expired policy (oldest)
            VRNA__Policy__c level2Policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            level2Policy.VRNA__Effective_Date__c = Date.today().addDays(-395);
            level2Policy.VRNA__Expiration_Date__c = Date.today().addDays(-30);
            insert level2Policy;

            // Level 1 prior expired policy, linked to level 2
            VRNA__Policy__c level1Policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            level1Policy.VRNA__Effective_Date__c = Date.today().addDays(-30);
            level1Policy.VRNA__Expiration_Date__c = Date.today().addDays(335);
            level1Policy.VRNA__Prior_Expired_Policy__c = level2Policy.Id;
            insert level1Policy;

            // Current policy, linked to level 1
            VRNA__Policy__c currentPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Prior_Expired_Policy__c = NULL AND Id != :level1Policy.Id AND Id != :level2Policy.Id
                LIMIT 1
            ];
            currentPolicy.VRNA__Prior_Expired_Policy__c = level1Policy.Id;
            update currentPolicy;

            // Create one task per prior policy to verify both levels are included
            insert RI_TestUtility.createTask(level1Policy.Id);
            insert RI_TestUtility.createTask(level2Policy.Id);

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(currentPolicy.Id);
            Test.stopTest();

            // Count tasks from prior policies
            Integer priorTaskCount = 0;
            for (RI_ActivityWrapper activity : activities) {
                if (
                    activity.activityType == 'Task' &&
                    (activity.relatedToId == level1Policy.Id ||
                    activity.relatedToId == level2Policy.Id)
                ) {
                    priorTaskCount++;
                }
            }
            System.assertEquals(2, priorTaskCount, 'Should include tasks from both prior expired policies');
        }
    }

    /**
     * @description Test method for handling invalid record ID
     */
    @IsTest
    static void testGetActivitiesWithInvalidId() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(testUser.Id);
            Test.stopTest();

            // Verify results
            System.assertEquals(0, activities.size(), 'Should return empty list for invalid ID');
        }
    }

    /**
     * @description Test method for handling null record ID
     */
    @IsTest
    static void testGetActivitiesWithNullId() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_ActivityTimelineController.getActivities(null);
                System.assert(false, 'Should have thrown an exception');
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Should throw appropriate error message');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test method for handling null policy ID on getPriorPolicyActivities
     */
    @IsTest
    static void testGetPriorPolicyActivitiesWithNullId() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_ActivityTimelineController.getPriorPolicyActivities(null);
                System.assert(false, 'Should have thrown an exception');
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Should throw appropriate error message');
            }
            Test.stopTest();
        }
    }

    static User getTestUser() {
        User testUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        return testUser;
    }

    /**
     * @description Test method for handling user without access
     */
    @IsTest
    static void testGetActivitiesWithoutAccess() {
        // Create a user without access
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User restrictedUser = RI_TestUtility.createUser('Restricted', 'User', p.Id);
        restrictedUser.Id = null;
        insert restrictedUser;

        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        System.runAs(restrictedUser) {
            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(testAccount.Id);
            Test.stopTest();

            // Verify results
            System.assertEquals(0, activities.size(), 'Should return empty list for user without access');
        }
    }

    /**
     * @description Test that prior policy activities returns empty when no prior policies exist
     */
    @IsTest
    static void testGetPriorPolicyActivitiesNoPriors() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            // Create a standalone policy with a different valid type so it has no priors
            Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
            VRNA__Policy__c isolatedPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            isolatedPolicy.VRNA__Policy_Type__c = 'Flood'; // Different type than Homeowners
            isolatedPolicy.VRNA__Effective_Date__c = Date.today().addDays(-30);
            isolatedPolicy.VRNA__Expiration_Date__c = Date.today().addDays(335);
            insert isolatedPolicy;

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getPriorPolicyActivities(
                isolatedPolicy.Id
            );
            Test.stopTest();

            System.assertEquals(0, activities.size(), 'Should return empty list when no prior policies exist');
        }
    }

    /**
     * @description Test bulk scenario - multiple quotes and policy changes for a single policy
     */
    @IsTest
    static void testBulkQuotesAndPolicyChanges() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Account carrierAccount = [SELECT Id FROM Account WHERE Name = 'Test Carrier' LIMIT 1];

            // Insert additional quotes
            List<Proposed_Carrier__c> extraQuotes = new List<Proposed_Carrier__c>();
            for (Integer i = 0; i < 5; i++) {
                extraQuotes.add(
                    new Proposed_Carrier__c(
                        Carrier_Name__c = carrierAccount.Id,
                        Premium__c = 1000.00 + (i * 100),
                        Policy__c = testPolicy.Id,
                        Comments__c = 'Bulk quote ' + i,
                        Status__c = 'Received from Carrier'
                    )
                );
            }
            insert extraQuotes;

            // Insert additional endorsements
            List<VRNA__Change_Request_Endorsement__c> extraEndorsements = new List<VRNA__Change_Request_Endorsement__c>();
            for (Integer i = 0; i < 5; i++) {
                extraEndorsements.add(
                    new VRNA__Change_Request_Endorsement__c(
                        VRNA__Policy__c = testPolicy.Id,
                        VRNA__Status__c = 'Finished',
                        VRNA__Type__c = 'Endorsement',
                        VRNA__Endorsement_Effective_Date__c = Date.today().addDays(i + 1)
                    )
                );
            }
            insert extraEndorsements;

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(testPolicy.Id);
            Test.stopTest();

            // Count quotes and policy changes
            Integer quoteCount = 0;
            Integer policyChangeCount = 0;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Quote') {
                    quoteCount++;
                } else if (activity.activityType == 'PolicyChange') {
                    policyChangeCount++;
                }
            }

            // 1 from setup + 5 extra = 6 quotes
            System.assertEquals(6, quoteCount, 'Should return 6 quotes (1 setup + 5 bulk)');
            // 1 from setup + 5 extra = 6 policy changes
            System.assertEquals(6, policyChangeCount, 'Should return 6 policy changes (1 setup + 5 bulk)');
        }
    }
}
