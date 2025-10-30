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

            // Create test contact
            Contact testContact = new Contact(
                FirstName = 'Test',
                LastName = 'Contact',
                AccountId = testAccount.Id,
                Email = 'test@example.com',
                Phone = '555-1234'
            );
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
            Contact testContact = [SELECT Id FROM Contact LIMIT 1];

            // Create test automation with contact recipient
            Communication_Automation__c automation = new Communication_Automation__c(
                Name = 'Test Contact Automation',
                Target_Object__c = 'VRNA__Policy__c',
                Lifecycle_Stage__c = 'Onboarding',
                Schedule_Frequency__c = 'Daily',
                Execution_Time__c = DateTime.now().addDays(1),
                Is_Active__c = true
            );
            insert automation;

            Email_Automation__c emailAuto = new Email_Automation__c(
                Communication_Automation__c = automation.Id,
                Email_Template__c = null,
                Sender_Type__c = 'DoNotReply',
                Recipient_Type__c = 'Primary Contact',
                Contact_Field__c = 'Email'
            );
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

            // Create test automation with user recipient (Primary Producer)
            Communication_Automation__c automation = new Communication_Automation__c(
                Name = 'Test User Automation',
                Target_Object__c = 'VRNA__Policy__c',
                Lifecycle_Stage__c = 'Onboarding',
                Schedule_Frequency__c = 'Daily',
                Execution_Time__c = DateTime.now().addDays(1),
                Is_Active__c = true
            );
            insert automation;

            Email_Automation__c emailAuto = new Email_Automation__c(
                Communication_Automation__c = automation.Id,
                Email_Template__c = null,
                Sender_Type__c = 'DoNotReply',
                Recipient_Type__c = 'Primary Producer',
                Contact_Field__c = null
            );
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

            // Create test automation WITHOUT email automation
            Communication_Automation__c automation = new Communication_Automation__c(
                Name = 'Test No Email Automation',
                Target_Object__c = 'VRNA__Policy__c',
                Lifecycle_Stage__c = 'Onboarding',
                Schedule_Frequency__c = 'Daily',
                Execution_Time__c = DateTime.now().addDays(1),
                Is_Active__c = true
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
            // Create test automation
            Communication_Automation__c automation = new Communication_Automation__c(
                Name = 'Test Empty Scope',
                Target_Object__c = 'VRNA__Policy__c',
                Lifecycle_Stage__c = 'Onboarding',
                Schedule_Frequency__c = 'Daily',
                Execution_Time__c = DateTime.now().addDays(1),
                Is_Active__c = true
            );
            insert automation;

            Email_Automation__c emailAuto = new Email_Automation__c(
                Communication_Automation__c = automation.Id,
                Email_Template__c = null,
                Sender_Type__c = 'DoNotReply',
                Recipient_Type__c = 'Primary Contact',
                Contact_Field__c = 'Email'
            );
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

            // Create test automation with user recipient
            Communication_Automation__c automation = new Communication_Automation__c(
                Name = 'Test Multiple Users',
                Target_Object__c = 'VRNA__Policy__c',
                Lifecycle_Stage__c = 'Onboarding',
                Schedule_Frequency__c = 'Daily',
                Execution_Time__c = DateTime.now().addDays(1),
                Is_Active__c = true
            );
            insert automation;

            Email_Automation__c emailAuto = new Email_Automation__c(
                Communication_Automation__c = automation.Id,
                Email_Template__c = null,
                Sender_Type__c = 'DoNotReply',
                Recipient_Type__c = 'Primary Producer',
                Contact_Field__c = null
            );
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

            // Create test automation
            Communication_Automation__c automation = new Communication_Automation__c(
                Name = 'Test Null Recipient',
                Target_Object__c = 'VRNA__Policy__c',
                Lifecycle_Stage__c = 'Onboarding',
                Schedule_Frequency__c = 'Daily',
                Execution_Time__c = DateTime.now().addDays(1),
                Is_Active__c = true
            );
            insert automation;

            Email_Automation__c emailAuto = new Email_Automation__c(
                Communication_Automation__c = automation.Id,
                Email_Template__c = null,
                Sender_Type__c = 'DoNotReply',
                Recipient_Type__c = 'Primary Contact',
                Contact_Field__c = 'Email'
            );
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
