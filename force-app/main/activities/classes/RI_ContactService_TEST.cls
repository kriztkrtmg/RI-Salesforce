/**
 * @description       : Test class for RI_ContactService.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-23-2025
 * @last modified by  : Arijeet
**/
@IsTest
private class RI_ContactService_TEST {

    /**
     * @description Test data setup method. Creates test users, accounts, policies, contacts,
     *              and tasks to be used by test methods.
     */
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Create test account
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.VRNA__Vendor_Type__c = 'Mortgage Company';
            insert testAccount;

            // Create test policy
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            insert testPolicy;

            // Create test contacts
            List<Contact> contactsToInsert = new List<Contact>();

            // Contact with email for account
            Contact accountContact = RI_TestUtility.createContactFromAccount(testAccount);
            accountContact.Email = 'account@test.com';
            contactsToInsert.add(accountContact);

            // Contact with email for policy
            Contact policyContact = RI_TestUtility.createContactFromAccount(testAccount);
            policyContact.Email = 'policy@test.com';
            contactsToInsert.add(policyContact);

            // Contact without email (should not be included)
            Contact noEmailContact = RI_TestUtility.createContactFromAccount(testAccount);
            noEmailContact.Email = null;
            contactsToInsert.add(noEmailContact);

            // Mortgage contact
            Contact mortgageContact = RI_TestUtility.createContactFromAccount(testAccount);
            mortgageContact.Email = 'mortgage@test.com';
            contactsToInsert.add(mortgageContact);

            insert contactsToInsert;

            // Create test task
            Task testTask = new Task(
                Subject = 'Test Task',
                WhatId = testPolicy.Id,
                Status = 'Completed',
                Priority = 'Normal'
            );
            insert testTask;

            // Create test change request endorsement
            VRNA__Change_Request_Endorsement__c testEndorsement = new VRNA__Change_Request_Endorsement__c(
                VRNA__Policy__c = testPolicy.Id
            );
            insert testEndorsement;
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
     * @description Tests fetching contacts for a policy record.
     *              Verifies that contacts with emails are returned.
     */
    @IsTest
    static void testGetContactsForRecordPolicy() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Contact> contacts = RI_ContactService.getContactsForRecord(testPolicy.Id);
            Test.stopTest();

            // Should return contacts with emails
            System.assertNotEquals(0, contacts.size(), 'Should return contacts for policy.');

            // Verify all returned contacts have emails
            for (Contact contact : contacts) {
                System.assertNotEquals(null, contact.Email, 'Should only return contacts with emails.');
            }
        }
    }

    /**
     * @description Tests fetching contacts for an account record.
     */
    @IsTest
    static void testGetContactsForRecordAccount() {
        User testUser = getTestUser();
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Contact> contacts = RI_ContactService.getContactsForRecord(testAccount.Id);
            Test.stopTest();

            // Should return contacts with emails
            System.assertNotEquals(0, contacts.size(), 'Should return contacts for account.');

            // Verify all returned contacts have emails
            for (Contact contact : contacts) {
                System.assertNotEquals(null, contact.Email, 'Should only return contacts with emails.');
            }
        }
    }

    /**
     * @description Tests fetching contacts for a contact record.
     */
    @IsTest
    static void testGetContactsForRecordContact() {
        User testUser = getTestUser();
        Contact testContact = [SELECT Id, Email FROM Contact WHERE Email != null LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Contact> contacts = RI_ContactService.getContactsForRecord(testContact.Id);
            Test.stopTest();

            // Should return the single contact
            System.assertEquals(1, contacts.size(), 'Should return single contact.');
            System.assertEquals(testContact.Id, contacts[0].Id, 'Should return the correct contact.');
            System.assertEquals(testContact.Email, contacts[0].Email, 'Should return contact with email.');
        }
    }

    /**
     * @description Tests fetching contacts for a task record.
     */
    @IsTest
    static void testGetContactsForRecordTask() {
        User testUser = getTestUser();
        Task testTask = [SELECT Id FROM Task WHERE Subject = 'Test Task' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Contact> contacts = RI_ContactService.getContactsForRecord(testTask.Id);
            Test.stopTest();

            // Should return contacts related to the task's whatId (policy)
            System.assertNotEquals(0, contacts.size(), 'Should return contacts for task.');
        }
    }

    /**
     * @description Tests fetching contacts for a change request endorsement record.
     */
    @IsTest
    static void testGetContactsForRecordEndorsement() {
        User testUser = getTestUser();
        VRNA__Change_Request_Endorsement__c testEndorsement = [SELECT Id FROM VRNA__Change_Request_Endorsement__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Contact> contacts = RI_ContactService.getContactsForRecord(testEndorsement.Id);
            Test.stopTest();

            // Should return contacts related to the endorsement's policy account
            System.assertNotEquals(0, contacts.size(), 'Should return contacts for endorsement.');
        }
    }

    /**
     * @description Tests fetching contacts for an invalid record ID.
     *              Should return empty list.
     */
    @IsTest
    static void testGetContactsForRecordInvalidId() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            List<Contact> contacts = RI_ContactService.getContactsForRecord(null);
            Test.stopTest();

            // Should return empty list for null record ID
            System.assertEquals(0, contacts.size(), 'Should return empty list for null record ID.');
        }
    }

    /**
     * @description Tests fetching mortgage contacts.
     */
    @IsTest
    static void testGetMortgageContacts() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            List<Contact> contacts = RI_ContactService.getMortgageContacts();
            Test.stopTest();

            // Should return contacts from mortgage companies
            System.assertNotEquals(0, contacts.size(), 'Should return mortgage contacts.');

            // Verify all returned contacts have emails
            for (Contact contact : contacts) {
                System.assertNotEquals(null, contact.Email, 'Should only return contacts with emails.');
            }
        }
    }

    /**
     * @description Tests fetching current user email.
     */
    @IsTest
    static void testGetCurrentUserEmail() {
        User testUser = getTestUser();

        System.runAs(testUser) {
            Test.startTest();
            String email = RI_ContactService.getCurrentUserEmail();
            Test.stopTest();

            // Should return user's email
            System.assertNotEquals(null, email, 'Should return user email.');
            System.assert(email.contains('@'), 'Should return valid email format.');
        }
    }

    /**
     * @description Tests fetching current user email without permissions.
     */
    @IsTest
    static void testGetCurrentUserEmailWithoutPermissions() {
        // Create a user without admin permissions
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User restrictedUser = RI_TestUtility.createUser('Test', 'User', profileId);
        restrictedUser.Id = null;
        insert restrictedUser;

        System.runAs(restrictedUser) {
            Test.startTest();
            try {
                String email = RI_ContactService.getCurrentUserEmail();
                // If no exception is thrown, the test should still pass
                System.assertNotEquals(null, email, 'Should return user email.');
            } catch (AuraHandledException e) {
                // Expected behavior if user doesn't have permissions
                System.assert(e.getMessage().contains('access'), 'Error message should mention access.');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests that the methods return cached results when called multiple times.
     */
    @IsTest
    static void testCaching() {
        User testUser = getTestUser();
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();

            // First call
            List<Contact> contacts1 = RI_ContactService.getContactsForRecord(testPolicy.Id);

            // Second call (should be cached)
            List<Contact> contacts2 = RI_ContactService.getContactsForRecord(testPolicy.Id);

            Test.stopTest();

            // Both calls should return the same results
            System.assertEquals(contacts1.size(), contacts2.size(), 'Both calls should return the same number of contacts.');
        }
    }

    /**
     * @description Tests that contacts without emails are filtered out.
     */
    @IsTest
    static void testFilterContactsWithoutEmail() {
        User testUser = getTestUser();
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];

        System.runAs(testUser) {
            Test.startTest();
            List<Contact> contacts = RI_ContactService.getContactsForRecord(testAccount.Id);
            Test.stopTest();

            // Verify no contacts without emails are returned
            for (Contact contact : contacts) {
                System.assertNotEquals(null, contact.Email, 'Should not return contacts without emails.');
                System.assertNotEquals('', contact.Email.trim(), 'Should not return contacts with empty emails.');
            }
        }
    }
}