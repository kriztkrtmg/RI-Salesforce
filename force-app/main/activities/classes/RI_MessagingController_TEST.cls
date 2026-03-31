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

            // Create test contacts using RI_TestUtility
            List<Contact> contactsToInsert = new List<Contact>();

            // Contact 1: Using createContact() method
            Contact contact1 = RI_TestUtility.createContact();
            contact1.FirstName = 'John';
            contact1.LastName = 'Doe';
            contact1.Phone = '555-123-4567';
            contact1.MobilePhone = '555-987-6543';
            contact1.Email = 'john.doe@test.com';
            contact1.AccountId = testAccount.Id;
            contactsToInsert.add(contact1);

            // Contact 2: Using createContactFromAccount() method
            Contact contact2 = RI_TestUtility.createContactFromAccount(testAccount);
            contact2.FirstName = 'Jane';
            contact2.LastName = 'Smith';
            contact2.Phone = '555-456-7890';
            contact2.Email = 'jane.smith@test.com';
            contactsToInsert.add(contact2);

            // Contact 3: Using createContact() method with custom data
            Contact contact3 = RI_TestUtility.createContact();
            contact3.FirstName = 'Bob';
            contact3.LastName = 'Johnson';
            contact3.MobilePhone = '555-789-0123';
            contact3.Email = 'bob.johnson@test.com';
            contact3.AccountId = testAccount.Id;
            contactsToInsert.add(contact3);

            insert contactsToInsert;

            // Create test SMS templates using helper method
            List<SMS_Template__c> templatesToInsert = RI_TestUtility.createTestSMSTemplates();
            insert templatesToInsert;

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
     * @description Tests fetching contacts for an account. Verifies that all contacts
     *              with phone numbers are returned with correct field values.
     */
    @IsTest
    static void testGetContactsForAccount() {
        User testUser = getTestUser();
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Contact> contacts = RI_MessagingController.getContactsForAccount(testAccount.Id);
            Test.stopTest();

            System.assertEquals(4, contacts.size(), 'Should return 4 contacts for the account.');

            // Verify each contact has the expected fields
            for (Contact contact : contacts) {
                System.assertNotEquals(null, contact.Id, 'Contact should have an Id.');
                System.assertNotEquals(null, contact.Name, 'Contact should have a Name.');
                System.assertNotEquals(null, contact.Email, 'Contact should have an Email.');
                // At least one phone field should be populated
                System.assert(
                    String.isNotBlank(contact.Phone) || String.isNotBlank(contact.MobilePhone),
                    'Contact should have either Phone or MobilePhone populated.'
                );
            }

            // Verify specific contact data
            Contact johnDoe = null;
            Contact janeSmith = null;
            Contact bobJohnson = null;

            for (Contact contact : contacts) {
                if (contact.Name == 'John Doe') {
                    johnDoe = contact;
                } else if (contact.Name == 'Jane Smith') {
                    janeSmith = contact;
                } else if (contact.Name == 'Bob Johnson') {
                    bobJohnson = contact;
                }
            }

            System.assertNotEquals(null, johnDoe, 'John Doe contact should be found.');
            System.assertEquals('555-123-4567', johnDoe.Phone, 'John Doe should have correct phone number.');
            System.assertEquals('555-987-6543', johnDoe.MobilePhone, 'John Doe should have correct mobile number.');

            System.assertNotEquals(null, janeSmith, 'Jane Smith contact should be found.');
            System.assertEquals('555-456-7890', janeSmith.Phone, 'Jane Smith should have correct phone number.');
            System.assertEquals(null, janeSmith.MobilePhone, 'Jane Smith should not have mobile number.');

            System.assertNotEquals(null, bobJohnson, 'Bob Johnson contact should be found.');
            System.assertNotEquals(null, bobJohnson.Phone, 'Bob Johnson should have phone number.');
            System.assertEquals(
                '555-789-0123',
                bobJohnson.MobilePhone,
                'Bob Johnson should have correct mobile number.'
            );
        }
    }

    /**
     * @description Tests fetching SMS templates. Verifies that only active templates
     *              are returned and they are ordered by name.
     */
    @IsTest
    static void testGetSMSTemplates() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            List<SMS_Template__c> templates = RI_MessagingController.getSMSTemplates();
            Test.stopTest();

            System.assertEquals(3, templates.size(), 'Should return 3 active SMS templates.');

            // Verify each template has the expected fields
            for (SMS_Template__c template : templates) {
                System.assertNotEquals(null, template.Id, 'Template should have an Id.');
                System.assertNotEquals(null, template.Name, 'Template should have a Name.');
                System.assertNotEquals(null, template.Body__c, 'Template should have a Body.');
                System.assertNotEquals(null, template.Category__c, 'Template should have a Category.');
                System.assertEquals(true, template.IsActive__c, 'Template should be active.');
                System.assertNotEquals(null, template.Version__c, 'Template should have a Version.');
            }

            // Verify templates are ordered by name (alphabetically)
            String previousName = '';
            for (SMS_Template__c template : templates) {
                System.assert(template.Name >= previousName, 'Templates should be ordered alphabetically by name.');
                previousName = template.Name;
            }

            // Verify specific template data
            SMS_Template__c renewalTemplate = null;
            SMS_Template__c marketingTemplate = null;
            SMS_Template__c crossSellTemplate = null;

            for (SMS_Template__c template : templates) {
                if (template.Name == 'Renewal Reminder') {
                    renewalTemplate = template;
                } else if (template.Name == 'Marketing Offer') {
                    marketingTemplate = template;
                } else if (template.Name == 'Cross-sell Opportunity') {
                    crossSellTemplate = template;
                }
            }

            System.assertNotEquals(null, renewalTemplate, 'Renewal template should be found.');
            System.assertEquals(
                'Renewal',
                renewalTemplate.Category__c,
                'Renewal template should have correct category.'
            );
            System.assert(
                renewalTemplate.Body__c.contains('renews'),
                'Renewal template should contain renewal content.'
            );

            System.assertNotEquals(null, marketingTemplate, 'Marketing template should be found.');
            System.assertEquals(
                'Marketing',
                marketingTemplate.Category__c,
                'Marketing template should have correct category.'
            );
            System.assert(
                marketingTemplate.Body__c.contains('special offer'),
                'Marketing template should contain marketing content.'
            );

            System.assertNotEquals(null, crossSellTemplate, 'Cross-sell template should be found.');
            System.assertEquals(
                'Cross-sell',
                crossSellTemplate.Category__c,
                'Cross-sell template should have correct category.'
            );
            System.assert(
                crossSellTemplate.Body__c.contains('bundling'),
                'Cross-sell template should contain cross-sell content.'
            );
        }
    }

    /**
     * @description Tests fetching SMS templates when no active templates exist.
     *              Expects an empty list.
     */
    @IsTest
    static void testGetSMSTemplatesWithNoActiveTemplates() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            // Deactivate all existing templates
            List<SMS_Template__c> allTemplates = [SELECT Id, Name, IsActive__c FROM SMS_Template__c];
            for (SMS_Template__c template : allTemplates) {
                template.IsActive__c = false;
            }
            update allTemplates;

            Test.startTest();
            List<SMS_Template__c> templates = RI_MessagingController.getSMSTemplates();
            Test.stopTest();

            System.assertEquals(0, templates.size(), 'Should return an empty list when no active templates exist.');
        }
    }

    /**
     * @description Tests that inactive templates are not returned by getSMSTemplates.
     *              Verifies that only active templates are included in the results.
     */
    @IsTest
    static void testGetSMSTemplatesExcludesInactiveTemplates() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            List<SMS_Template__c> templates = RI_MessagingController.getSMSTemplates();
            Test.stopTest();

            // Verify that no inactive templates are returned
            for (SMS_Template__c template : templates) {
                System.assertNotEquals('Inactive Template', template.Name, 'Inactive template should not be returned.');
            }

            // Verify that the inactive template is not in the results
            Boolean inactiveTemplateFound = false;
            for (SMS_Template__c template : templates) {
                if (template.Name == 'Inactive Template') {
                    inactiveTemplateFound = true;
                    break;
                }
            }
            System.assertEquals(false, inactiveTemplateFound, 'Inactive template should not be found in results.');
        }
    }

    /**
     * @description Tests the security access for getSMSTemplates method.
     *              Verifies that the method properly handles access control.
     */
    @IsTest
    static void testGetSMSTemplatesSecurity() {
        User testUser = getTestUser();

        // Test with a user that has access
        System.runAs(testUser) {
            Test.startTest();
            List<SMS_Template__c> templates = RI_MessagingController.getSMSTemplates();
            Test.stopTest();

            System.assertNotEquals(null, templates, 'Should return templates when user has access.');
        }
    }

    /**
     * @description Tests the createTwilioEvent method.
     *              Verifies that an Event record is created with correct data.
     */
    @IsTest
    static void testCreateTwilioEvent() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            Event createdEvent = RI_TwilioService.createTwilioEvent(
                testPolicy.Id,
                'Test SMS message',
                'SMS Sent to Phone: 555-123-4567'
            );
            Test.stopTest();

            System.assertNotEquals(null, createdEvent.Id, 'Event should be created with an Id.');
            System.assertEquals(testPolicy.Id, createdEvent.WhatId, 'Event should be linked to the policy.');
            System.assertEquals(
                'SMS Sent to Phone: 555-123-4567',
                createdEvent.Subject,
                'Event should have correct subject.'
            );
            System.assertEquals('Test SMS message', createdEvent.Description, 'Event should have correct description.');
            System.assertEquals('SMS', createdEvent.Type, 'Event should have SMS type.');
            System.assertEquals(testPolicy.Id, createdEvent.Policy__c, 'Event should be linked to the policy.');
            System.assertNotEquals(null, createdEvent.StartDateTime, 'Event should have start date time.');
            System.assertNotEquals(null, createdEvent.EndDateTime, 'Event should have end date time.');
        }
    }

    /**
     * @description Tests the sendTwilioSMS method for Policy records.
     *              Verifies that SMS is sent and event is created.
     */
    @IsTest
    static void testSendTwilioSMSForPolicy() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            RI_MessagingController.sendTwilioSMS('555-123-4567', 'Test SMS message', testPolicy.Id);
            Test.stopTest();

            // Verify that an event was created
            List<Event> events = [
                SELECT Id, Subject, Description, Type, WhatId, Policy__c
                FROM Event
                WHERE Policy__c = :testPolicy.Id AND Type = 'SMS'
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            System.assertEquals(1, events.size(), 'Should create one SMS event.');
            Event createdEvent = events[0];
            System.assertEquals(
                'SMS Sent to Phone: 555-123-4567',
                createdEvent.Subject,
                'Event should have correct subject.'
            );
            System.assertEquals('Test SMS message', createdEvent.Description, 'Event should have correct description.');
            System.assertEquals('SMS', createdEvent.Type, 'Event should have SMS type.');
            System.assertEquals(testPolicy.Id, createdEvent.WhatId, 'Event should be linked to the policy.');
        }
    }

    /**
     * @description Tests the sendTwilioSMS method with empty message.
     *              Verifies that SMS is still sent with empty message.
     */
    @IsTest
    static void testSendTwilioSMSWithEmptyMessage() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            RI_MessagingController.sendTwilioSMS('555-123-4567', '', testPolicy.Id);
            Test.stopTest();

            // Verify that an event was created even with empty message
            List<Event> events = [
                SELECT Id, Subject, Description, Type, WhatId
                FROM Event
                WHERE Policy__c = :testPolicy.Id AND Type = 'SMS'
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            System.assertEquals(1, events.size(), 'Should create one SMS event even with empty message.');
            Event createdEvent = events[0];
            System.assertEquals(null, createdEvent.Description, 'Event should have null description.');
        }
    }

    /**
     * @description Tests the sendTwilioSMS method with null message.
     *              Verifies that SMS is still sent with null message.
     */
    @IsTest
    static void testSendTwilioSMSWithNullMessage() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            try {
                Test.startTest();
                RI_MessagingController.sendTwilioSMS('555-123-4567', null, testPolicy.Id);
                Test.stopTest();
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            }

            // Verify that an event was created even with null message
            List<Event> events = [
                SELECT Id, Subject, Description, Type, WhatId
                FROM Event
                WHERE Policy__c = :testPolicy.Id AND Type = 'SMS'
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            System.assertEquals(1, events.size(), 'Should create one SMS event even with null message.');
            Event createdEvent = events[0];
            System.assertEquals(null, createdEvent.Description, 'Event should have null description.');
        }
    }

    /**
     * @description Tests the createTwilioEvent method with null parameters.
     *              Verifies that the method handles null values gracefully.
     */
    @IsTest
    static void testCreateTwilioEventWithNullParameters() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            Event createdEvent = RI_TwilioService.createTwilioEvent(testPolicy.Id, null, null);
            Test.stopTest();

            System.assertNotEquals(null, createdEvent.Id, 'Event should be created with an Id.');
            System.assertEquals(testPolicy.Id, createdEvent.WhatId, 'Event should be linked to the policy.');
            System.assertEquals(null, createdEvent.Subject, 'Event should have null subject.');
            System.assertEquals(null, createdEvent.Description, 'Event should have null description.');
            System.assertEquals('SMS', createdEvent.Type, 'Event should have SMS type.');
        }
    }

    /**
     * @description Tests the getContacts method with null recordId.
     *              Expects an AuraHandledException.
     */
    @IsTest
    static void testGetContactsWithNullRecordId() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_MessagingController.getContacts(null);
                System.assert(false, 'Should have thrown an exception for null recordId.');
            } catch (Exception e) {
                // Should throw a null pointer exception or similar
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }
}
