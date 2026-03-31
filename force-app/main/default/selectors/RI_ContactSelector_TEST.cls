/**
 * @description Test class for RI_ContactSelector.
 *              Covers getContactsByAccountIds, getContactsById, getContactWithFields
 *              with positive, negative, and bulk scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_ContactSelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('Contact Selector Account');
        insert account;

        List<Contact> contacts = new List<Contact>();
        for (Integer i = 0; i < 3; i++) {
            Contact c = RI_TestUtility.createContactFromAccount(account);
            c.Email = 'contact' + i + '@test.com';
            c.LastName = 'Last' + i;
            contacts.add(c);
        }
        insert contacts;
    }

    // ── getContactsByAccountIds ───────────────────────────────────────────────

    @isTest
    static void testGetContactsByAccountIdsPositive() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Contact Selector Account' LIMIT 1];

        Test.startTest();
        List<Contact> result = RI_ContactSelector.getContactsByAccountIds(new List<Id>{ account.Id });
        Test.stopTest();

        System.assertEquals(3, result.size(), 'Expected 3 contacts for account');
    }

    @isTest
    static void testGetContactsByAccountIdsNoResults() {
        Account emptyAccount = RI_TestUtility.createAccount('No Contacts Account');
        insert emptyAccount;

        Test.startTest();
        List<Contact> result = RI_ContactSelector.getContactsByAccountIds(new List<Id>{ emptyAccount.Id });
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 contacts for empty account');
    }

    @isTest
    static void testGetContactsByAccountIdsBulk() {
        Account account = RI_TestUtility.createAccount('Bulk Contact Account');
        insert account;

        List<Contact> contacts = new List<Contact>();
        for (Integer i = 0; i < 200; i++) {
            Contact c = new Contact(
                AccountId = account.Id,
                FirstName = 'First' + i,
                LastName = 'Last' + i,
                Email = 'bulk' + i + '@test.com'
            );
            contacts.add(c);
        }
        insert contacts;

        Test.startTest();
        List<Contact> result = RI_ContactSelector.getContactsByAccountIds(new List<Id>{ account.Id });
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 contacts for bulk account');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }

    // ── getContactsById ───────────────────────────────────────────────────────

    @isTest
    static void testGetContactsByIdPositive() {
        Contact contact = [SELECT Id FROM Contact LIMIT 1];

        Test.startTest();
        List<Contact> result = RI_ContactSelector.getContactsById(contact.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 contact by Id');
        System.assertEquals(contact.Id, result[0].Id, 'Contact Id mismatch');
    }

    @isTest
    static void testGetContactsByIdNotFound() {
        RI_ContactSelector.mockedData = new List<Contact>();

        Test.startTest();
        List<Contact> result = RI_ContactSelector.getContactsById(RI_TestUtility.getFakeId(Contact.SObjectType));
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 contacts for fake Id');
    }

    // ── getContactWithFields ──────────────────────────────────────────────────

    @isTest
    static void testGetContactWithFieldsPositive() {
        Contact contact = [SELECT Id FROM Contact LIMIT 1];
        String[] fields = new List<String>{ 'Id', 'FirstName', 'LastName', 'Email' };

        Test.startTest();
        Contact result = RI_ContactSelector.getContactWithFields(fields, contact.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Expected a contact record');
        System.assertEquals(contact.Id, result.Id, 'Contact Id mismatch');
    }

    @isTest
    static void testGetContactWithFieldsWithMockedData() {
        Contact mockContact = new Contact(FirstName = 'Mock', LastName = 'Contact');
        RI_ContactSelector.mockedData = new List<Contact>{ mockContact };

        Test.startTest();
        Contact result = RI_ContactSelector.getContactWithFields(
            new List<String>{ 'Id', 'FirstName' },
            RI_TestUtility.getFakeId(Contact.SObjectType)
        );
        Test.stopTest();

        System.assertEquals('Mock', result.FirstName, 'Mocked contact first name mismatch');
    }
}
