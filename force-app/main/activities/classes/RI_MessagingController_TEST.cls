/**
 * @description       : Test class for RI_MessagingController.
 * @author            : Arijeet
 * @group             : Messaging
 * @last modified on  : 06-21-2025
 * @last modified by  : Arijeet
 **/
@IsTest
private class RI_MessagingController_TEST {
    /**
     * @description Test data setup method. Creates a test user, account, policy, and
     *              related SMS and non-SMS events to be used by test methods.
     */
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            insert testPolicy;

            List<Event> eventsToInsert = new List<Event>();
            // Create 6 SMS messages to test the limit and ordering
            for (Integer i = 0; i < 3; i++) {
                // SMS related to Account
                Event smsForAccount = new Event(
                    Subject = 'Account SMS ' + i,
                    Type = 'SMS',
                    ActivityDateTime = System.now().addDays(i),
                    DurationInMinutes = 5,
                    WhatId = testAccount.Id
                );
                eventsToInsert.add(smsForAccount);

                // SMS related to Policy
                Event smsForPolicy = new Event(
                    Subject = 'Policy SMS ' + i,
                    Type = 'SMS',
                    ActivityDateTime = System.now().addDays(i),
                    DurationInMinutes = 5,
                    Policy__c = testPolicy.Id,
                    WhatId = testPolicy.Id
                );
                eventsToInsert.add(smsForPolicy);
            }

            // Create a non-SMS event that should not be fetched
            Event emailEvent = RI_TestUtility.createEvent(testAccount.Id);
            emailEvent.Type = 'Email';
            emailEvent.Subject = 'Email Event';
            eventsToInsert.add(emailEvent);

            insert eventsToInsert;
        }
    }

    /**
     * @description Retrieves the test user created during setup.
     * @return User The test user record.
     */
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    /**
     * @description Tests fetching recent messages for an Account. Verifies that both direct
     *              and related policy messages are retrieved, respecting the query limit and ordering.
     */
    @IsTest
    static void testGetMessagesForAccount() {
        User testUser = getTestUser();
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Event> messages = RI_MessagingController.getRecentMessages(testAccount.Id);
            Test.stopTest();

            System.assertEquals(5, messages.size(), 'Should return the 5 most recent SMS messages for the account.');

            DateTime lastDate = System.now().addYears(1); // Initialize with a future date
            for (Event msg : messages) {
                System.assertEquals('SMS', msg.Type, 'Should only return SMS messages.');
                System.assert(msg.CreatedDate <= lastDate, 'Messages should be in descending order of creation date.');
                lastDate = msg.CreatedDate;
            }
        }
    }

    /**
     * @description Tests fetching recent messages for a Policy. Verifies that only messages
     *              directly linked to the policy are returned.
     */
    @IsTest
    static void testGetMessagesForPolicy() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Event> messages = RI_MessagingController.getRecentMessages(testPolicy.Id);
            Test.stopTest();

            System.assertEquals(3, messages.size(), 'Should return 3 SMS messages for the policy.');

            for (Event msg : messages) {
                System.assertEquals('SMS', msg.Type, 'Should only return SMS messages.');
                System.assertEquals(testPolicy.Id, msg.Policy__c, 'Message should be linked to the policy.');
            }
        }
    }

    /**
     * @description Tests the behavior when an invalid record ID is provided.
     *              Expects an empty list of messages.
     */
    @IsTest
    static void testGetMessagesWithInvalidId() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            // Use a user ID, which is a valid Id but won't have related SMS messages in this context
            List<Event> messages = RI_MessagingController.getRecentMessages(testUser.Id);
            Test.stopTest();

            System.assertEquals(0, messages.size(), 'Should return an empty list for an unrelated record Id.');
        }
    }
}
