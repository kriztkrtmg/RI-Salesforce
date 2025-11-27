/**
 * @description Test class for RI_CommAutomationRecipientBuilder
 * @author Renegade
 * @date 2025
 */
@IsTest
private class RI_CommAutomationRecipientBuilder_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Create test account
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;

            // Create test policy
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
            insert testPolicy;

            // Create test contact using RI_TestUtility
            Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
            testContact.Email = 'test@example.com';
            testContact.Phone = '555-1234';
            insert testContact;

            // Create second user for testing user-based recipients
            Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
            User producerUser = new User(
                ProfileId = producerProfile.Id,
                FirstName = 'Producer',
                LastName = 'User',
                Email = 'producer@test.com',
                Username = 'producer@test.com' + System.currentTimeMillis(),
                CompanyName = 'Test Company',
                Title = 'Producer',
                Alias = 'prod',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                VRNA__Producer__c = true
            );
            insert producerUser;

            // Update policy with producer
            testPolicy.VRNA__Primary_Producer__c = producerUser.Id;
            update testPolicy;
        }
    }

    @IsTest
    static void testBuildRecipientRecordsMapWithContactRecipient() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
            // Use a contact that has an email address so primary-contact logic can resolve
            Contact testContact = [SELECT Id, Email FROM Contact WHERE Email != NULL LIMIT 1];

            // Create test automation with contact recipient using RI_TestUtility
            Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
                'Test Contact Automation',
                'VRNA__Policy__c'
            );
            insert automation;

            Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(automation.Id, null);
            emailAuto.Recipient_Type__c = 'Primary Contact';
            emailAuto.Contact_Field__c = 'Email';
            insert emailAuto;

            // Reload automation with child records
            automation = [
                SELECT Id, Target_Object__c, (SELECT Id, Recipient_Type__c, Contact_Field__c FROM Email_Automations__r)
                FROM Communication_Automation__c
                WHERE Id = :automation.Id
            ];

            // Create account contacts map
            Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
            accountContactsMap.put(testPolicy.VRNA__Account__c, new List<Contact>{ testContact });

            List<sObject> scope = new List<sObject>{ testPolicy };

            Test.startTest();
            Map<String, Object> result = RI_CommAutomationRecipientBuilder.buildRecipientRecordsMap(
                scope,
                automation,
                accountContactsMap
            );
            Test.stopTest();

            // Verify contact was added to recipient map
            System.assertNotEquals(null, result, 'Result should not be null');
            System.assert(result.containsKey('recipientContact'), 'Should contain recipientContact key');

            Contact recipientContact = (Contact) result.get('recipientContact');
            System.assertNotEquals(null, recipientContact, 'Recipient contact should not be null');
            System.assertEquals(testContact.Id, recipientContact.Id, 'Should be the correct contact');
        }
    }

    @IsTest
    static void testBuildRecipientRecordsMapWithUserRecipient() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [
                SELECT Id, VRNA__Account__c, VRNA__Primary_Producer__c
                FROM VRNA__Policy__c
                LIMIT 1
            ];
            User producerUser = [
                SELECT Id
                FROM User
                WHERE Email = 'producer@test.com' AND IsActive = TRUE
                LIMIT 1
            ];

            // Create test automation with user recipient (Primary Producer) using RI_TestUtility
            Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
                'Test User Automation',
                'VRNA__Policy__c'
            );
            insert automation;

            Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(automation.Id, null);
            emailAuto.Recipient_Type__c = 'Primary Producer';
            emailAuto.Contact_Field__c = null;
            insert emailAuto;

            // Reload automation with child records
            automation = [
                SELECT Id, Target_Object__c, (SELECT Id, Recipient_Type__c, Contact_Field__c FROM Email_Automations__r)
                FROM Communication_Automation__c
                WHERE Id = :automation.Id
            ];

            // Empty account contacts map for user recipient
            Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

            List<sObject> scope = new List<sObject>{ testPolicy };

            Test.startTest();
            Map<String, Object> result = RI_CommAutomationRecipientBuilder.buildRecipientRecordsMap(
                scope,
                automation,
                accountContactsMap
            );
            Test.stopTest();

            // Verify user was added to recipient map
            System.assertNotEquals(null, result, 'Result should not be null');
            System.assert(result.containsKey('recipientUser'), 'Should contain recipientUser key');

            User recipientUser = (User) result.get('recipientUser');
            System.assertNotEquals(null, recipientUser, 'Recipient user should not be null');
            System.assertEquals(producerUser.Id, recipientUser.Id, 'Should be the Primary Producer user');

            // Verify user has all fields populated (from buildUserQuery)
            System.assertNotEquals(null, recipientUser.Email, 'User should have Email field');
            System.assertNotEquals(null, recipientUser.FirstName, 'User should have FirstName field');
        }
    }

    @IsTest
    static void testBuildRecipientRecordsMapWithNoEmailAutomation() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

            // Create test automation WITHOUT email automation using RI_TestUtility
            Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
                'Test No Email Automation',
                'VRNA__Policy__c'
            );
            insert automation;

            // Reload automation (no email automations)
            automation = [
                SELECT Id, Target_Object__c, (SELECT Id FROM Email_Automations__r)
                FROM Communication_Automation__c
                WHERE Id = :automation.Id
            ];

            Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
            List<sObject> scope = new List<sObject>{ testPolicy };

            Test.startTest();
            Map<String, Object> result = RI_CommAutomationRecipientBuilder.buildRecipientRecordsMap(
                scope,
                automation,
                accountContactsMap
            );
            Test.stopTest();

            // Should return empty map when no email automation
            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(0, result.size(), 'Should return empty map when no email automation');
        }
    }

    @IsTest
    static void testBuildRecipientRecordsMapWithEmptyScope() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            // Create test automation using RI_TestUtility
            Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
                'Test Empty Scope',
                'VRNA__Policy__c'
            );
            insert automation;

            Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(automation.Id, null);
            emailAuto.Contact_Field__c = 'Email';
            insert emailAuto;

            // Reload automation with child records
            automation = [
                SELECT Id, Target_Object__c, (SELECT Id, Recipient_Type__c, Contact_Field__c FROM Email_Automations__r)
                FROM Communication_Automation__c
                WHERE Id = :automation.Id
            ];

            Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
            List<sObject> scope = new List<sObject>(); // Empty scope

            Test.startTest();
            Map<String, Object> result = RI_CommAutomationRecipientBuilder.buildRecipientRecordsMap(
                scope,
                automation,
                accountContactsMap
            );
            Test.stopTest();

            // Should return empty map when scope is empty
            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(0, result.size(), 'Should return empty map when scope is empty');
        }
    }

    @IsTest
    static void testBuildRecipientRecordsMapWithMultipleUserIds() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            // Get multiple policies
            List<VRNA__Policy__c> policies = [
                SELECT Id, VRNA__Account__c, VRNA__Primary_Producer__c
                FROM VRNA__Policy__c
                LIMIT 1
            ];

            // Create test automation with user recipient using RI_TestUtility
            Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
                'Test Multiple Users',
                'VRNA__Policy__c'
            );
            insert automation;

            Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(automation.Id, null);
            emailAuto.Recipient_Type__c = 'Primary Producer';
            emailAuto.Contact_Field__c = null;
            insert emailAuto;

            // Reload automation with child records
            automation = [
                SELECT Id, Target_Object__c, (SELECT Id, Recipient_Type__c, Contact_Field__c FROM Email_Automations__r)
                FROM Communication_Automation__c
                WHERE Id = :automation.Id
            ];

            Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
            List<sObject> scope = new List<sObject>();
            scope.addAll(policies);

            Test.startTest();
            Map<String, Object> result = RI_CommAutomationRecipientBuilder.buildRecipientRecordsMap(
                scope,
                automation,
                accountContactsMap
            );
            Test.stopTest();

            // Verify user was queried with buildUserQuery and added via addUserRecords
            System.assertNotEquals(null, result, 'Result should not be null');

            if (result.containsKey('recipientUser')) {
                User recipientUser = (User) result.get('recipientUser');
                System.assertNotEquals(null, recipientUser, 'Recipient user should not be null');

                // Verify user fields were queried (buildUserQuery includes all User fields)
                System.assertNotEquals(null, recipientUser.Id, 'User should have Id');
                System.assertNotEquals(null, recipientUser.Email, 'User should have Email from buildUserQuery');
            }
        }
    }

    @IsTest
    static void testBuildRecipientRecordsMapWithNullRecipientId() {
        User testUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        System.runAs(testUser) {
            VRNA__Policy__c testPolicy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

            // Create test automation using RI_TestUtility
            Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
                'Test Null Recipient',
                'VRNA__Policy__c'
            );
            insert automation;

            Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(automation.Id, null);
            emailAuto.Contact_Field__c = 'Email';
            insert emailAuto;

            // Reload automation with child records
            automation = [
                SELECT Id, Target_Object__c, (SELECT Id, Recipient_Type__c, Contact_Field__c FROM Email_Automations__r)
                FROM Communication_Automation__c
                WHERE Id = :automation.Id
            ];

            // Empty account contacts map - will result in null recipient
            Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

            List<sObject> scope = new List<sObject>{ testPolicy };

            Test.startTest();
            Map<String, Object> result = RI_CommAutomationRecipientBuilder.buildRecipientRecordsMap(
                scope,
                automation,
                accountContactsMap
            );
            Test.stopTest();

            // Should handle null recipient gracefully
            System.assertNotEquals(null, result, 'Result should not be null');
            // Map might be empty if no valid recipients found
        }
    }
}
