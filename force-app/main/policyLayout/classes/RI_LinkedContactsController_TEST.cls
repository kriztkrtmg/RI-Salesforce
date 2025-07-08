/**
 * @description       : Test class for RI_LinkedContactsController
 * @author            : Arijeet
 * @group             : Contact Management
 * @last modified on  : 07-02-2025
 * @last modified by  : Arijeet
 **/
@isTest
private class RI_LinkedContactsController_TEST {
    private static final String TEST_ACCOUNT_NAME = 'Account for Policy Linked Contacts';
    private static final Integer TEST_CONTACT_COUNT = 4;

    @testSetup
    static void setup() {
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;
        User adminUser = RI_TestUtility.createAdminUser();
        User userNoPerms = RI_TestUtility.createUser('PolicyLinkedContactTest', 'User', profileId);
        userNoPerms.Id = null;
        insert userNoPerms;

        System.runAs(adminUser) {
            Account acc = RI_TestUtility.createAccount(TEST_ACCOUNT_NAME);
            acc.Id = null;
            acc.VRNA__First_Name__c = 'Test First Name';
            acc.VRNA__Last_Name__c = 'Test Last Name';
            acc.VRNA__Email__c = 'testForPolicyLinkedContacts@test.com';
            acc.Phone = '1234567890';
            acc.VRNA__Middle_Name__c = 'Test Middle Name';
            insert acc;
        }
    }

    private static Account getTestAccount() {
        return [
            SELECT Id, VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Email__c, Phone, VRNA__Middle_Name__c
            FROM Account
            WHERE Name = :TEST_ACCOUNT_NAME
            LIMIT 1
        ];
    }

    private static User getAdminUser() {
        return [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    private static User getTestUserNoPerms() {
        return [SELECT Id FROM User WHERE FirstName = 'PolicyLinkedContactTest' LIMIT 1];
    }

    @isTest
    static void testGetContactsOnAccountReturnsContacts() {
        Account acc = getTestAccount();
        System.runAs(getAdminUser()) {
            List<Contact> contacts = new List<Contact>();
            for (Integer i = 0; i < TEST_CONTACT_COUNT; i++) {
                Contact c = RI_TestUtility.createContactFromAccount(acc);
                c.Id = null;
                contacts.add(c);
            }
            insert contacts;

            Test.startTest();
            List<Contact> result = RI_LinkedContactsController.getContactsOnAccount(acc.Id);
            Test.stopTest();
            // Adding an extra as account creation creates a contact by default
            System.assertEquals(TEST_CONTACT_COUNT + 1, result.size(), 'Should return all contacts for the account');
            Set<String> names = new Set<String>();
            for (Contact c : result) {
                names.add(c.Name);
                System.assertNotEquals(null, c.Id, 'Contact id should not be null');
                System.assertNotEquals(null, c.Name, 'Contact name should not be null');
                System.assertNotEquals(null, c.Email, 'Contact email should not be null');
            }
        }
    }

    @isTest
    static void testGetContactsOnAccountNullAccountId() {
        System.runAs(getAdminUser()) {
            Test.startTest();
            List<Contact> result = RI_LinkedContactsController.getContactsOnAccount(null);
            Test.stopTest();
            System.assertEquals(0, result.size(), 'Should return empty list for null accountId');
        }
    }

    @isTest
    static void testGetContactsOnNoAccessToAccount() {
        Account acc = getTestAccount();
        System.runAs(getTestUserNoPerms()) {
            Test.startTest();
            List<Contact> result = RI_LinkedContactsController.getContactsOnAccount(acc.Id);
            Test.stopTest();
            System.assertEquals(0, result.size(), 'Should return empty list for user with no access or no data');
        }
    }

    @isTest
    static void testGetContactsOnAccountInvalidAccountIdReturnsEmpty() {
        System.runAs(getAdminUser()) {
            String fakeId = RI_TestUtility.getFakeId(Account.SObjectType);
            Test.startTest();
            List<Contact> result = RI_LinkedContactsController.getContactsOnAccount(fakeId);
            Test.stopTest();
            System.assertEquals(0, result.size(), 'Should return empty list for invalid accountId');
        }
    }
}
