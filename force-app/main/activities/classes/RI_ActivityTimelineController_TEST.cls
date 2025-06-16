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

            // Create test policy
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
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
        }
    }

    /**
     * @description Test method for getting activities for an account
     */
    @IsTest
    static void testGetActivitiesForAccount() {
        User testUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(testAccount.Id);
            Test.stopTest();

            // Verify results
            System.assertNotEquals(0, activities.size(), 'Should return activities for the account');

            System.debug('activities: ' + JSON.serialize(activities));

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
     * @description Test method for getting activities for a policy
     */
    @IsTest
    static void testGetActivitiesForPolicy() {
        User testUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(testPolicy.Id);
            Test.stopTest();

            // Verify results
            System.assertNotEquals(0, activities.size(), 'Should return activities for the policy');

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
     * @description Test method for getting prior policy activities
     */
    @IsTest
    static void testGetPriorPolicyActivities() {
        User testUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            // Get the test policy
            VRNA__Policy__c testPolicy = [
                SELECT Id, VRNA__Account__c, VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                LIMIT 1
            ];

            // Create another policy of the same type
            VRNA__Policy__c priorPolicy = RI_TestUtility.createPolicy(testPolicy.VRNA__Account__c, null, false);
            insert priorPolicy;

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

            Test.startTest();
            List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getPriorPolicyActivities(testPolicy.Id);
            Test.stopTest();

            // Verify results
            System.assertNotEquals(0, activities.size(), 'Should return activities for prior policies');

            // Verify task
            Boolean foundTask = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Task') {
                    foundTask = true;
                    break;
                }
            }
            System.assert(foundTask, 'Should find the prior task');

            // Verify event
            Boolean foundEvent = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Event') {
                    foundEvent = true;
                    break;
                }
            }
            System.assert(foundEvent, 'Should find the prior event');

            // Verify email
            Boolean foundEmail = false;
            for (RI_ActivityWrapper activity : activities) {
                if (activity.activityType == 'Email') {
                    foundEmail = true;
                    break;
                }
            }
            System.assert(foundEmail, 'Should find the prior email');
        }
    }

    /**
     * @description Test method for handling invalid record ID
     */
    @IsTest
    static void testGetActivitiesWithInvalidId() {
        User testUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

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
        User testUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            try {
                List<RI_ActivityWrapper> activities = RI_ActivityTimelineController.getActivities(null);
                System.assert(false, 'Should have thrown an exception');
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Should throw appropriate error message');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test method for handling user without access
     */
    @IsTest
    static void testGetActivitiesWithoutAccess() {
        // Create a user without access
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User restrictedUser = new User(
            Username = 'restricted@renegadeinsurance.com',
            Email = 'restricted@renegadeinsurance.com',
            LastName = 'Restricted',
            Alias = 'rest',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id
        );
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
}
