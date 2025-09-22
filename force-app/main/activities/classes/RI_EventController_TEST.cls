/**
 * @description Test class for RI_EventController
 * @author      Sankalpa KC
 * @date        2025-09-16
 * @group       Events
 */
@isTest
public class RI_EventController_TEST {
    /**
     * @description Test data setup
     */
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account for Events');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy for Events',
            VRNA__Account__c = testAccount.Id
        );
        insert testPolicy;

        // Create test events for account
        List<Event> accountEvents = new List<Event>();
        for (Integer i = 0; i < 3; i++) {
            accountEvents.add(
                new Event(
                    Subject = 'Test Event ' + i + ' for Account',
                    WhatId = testAccount.Id,
                    StartDateTime = DateTime.now().addDays(-i),
                    EndDateTime = DateTime.now().addDays(-i).addHours(1),
                    Type = 'Meeting',
                    Location = 'Test Location ' + i
                )
            );
        }
        insert accountEvents;

        // Create test event for policy
        Event policyEvent = new Event(
            Subject = 'Test Event for Policy',
            WhatId = testPolicy.Id,
            StartDateTime = DateTime.now().addDays(-1),
            EndDateTime = DateTime.now().addDays(-1).addHours(2),
            Type = 'Call',
            Location = 'Policy Location'
        );
        insert policyEvent;
    }

    /**
     * @description Get admin user for testing
     * @return User - System Administrator user
     */
    private static User getAdminUser() {
        return [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' LIMIT 1];
    }

    /**
     * @description Test getRecentEvents for Account
     */
    @isTest
    static void testGetRecentEventsForAccount() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account for Events' LIMIT 1];
            Test.startTest();
            List<Event> events = RI_EventController.getRecentEvents(acc.Id);
            Test.stopTest();
            System.assertEquals(3, events.size(), 'Should return 3 most recent events for the account');
            for (Event e : events) {
                System.assertEquals(acc.Id, e.WhatId, 'Event should be related to the account');
            }
        }
    }

    /**
     * @description Test getRecentEvents for Policy
     */
    @isTest
    static void testGetRecentEventsForPolicy() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Test.startTest();
            List<Event> events = RI_EventController.getRecentEvents(policy.Id);
            Test.stopTest();
            System.assertEquals(1, events.size(), 'Should return 1 most recent event for the policy');
            System.assertEquals(policy.Id, events[0].WhatId, 'Should return the event for the policy');
        }
    }

    /**
     * @description Test getRecentEvents returns empty for invalid Id
     */
    @isTest
    static void testGetRecentEventsInvalidId() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Id fakeId = RI_TestUtility.getFakeId(Schema.Account.SObjectType);
            Test.startTest();
            List<Event> events = RI_EventController.getRecentEvents(fakeId);
            Test.stopTest();
            System.assertEquals(0, events.size(), 'Should return empty list for invalid Id');
        }
    }

    /**
     * @description Test that only recent 5 events are returned
     */
    @isTest
    static void testRecentEventsLimit() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account for Events' LIMIT 1];
            // Create 10 events
            List<Event> events = new List<Event>();
            for (Integer i = 0; i < 10; i++) {
                events.add(
                    new Event(
                        Subject = 'Test Event ' + i,
                        WhatId = acc.Id,
                        StartDateTime = DateTime.now().addDays(-i),
                        EndDateTime = DateTime.now().addDays(-i).addHours(1),
                        Type = 'Meeting'
                    )
                );
            }
            insert events;

            Test.startTest();
            List<Event> recentEvents = RI_EventController.getRecentEvents(acc.Id);
            Test.stopTest();
            System.assertEquals(5, recentEvents.size(), 'Should return 5 most recent events for the account');
        }
    }
}
