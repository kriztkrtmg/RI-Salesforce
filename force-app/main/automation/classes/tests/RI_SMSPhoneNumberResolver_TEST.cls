/**
 * @description Test class for RI_SMSPhoneNumberResolver
 * @author Binod Mishra
 * @date 2025
 */
@isTest
private class RI_SMSPhoneNumberResolver_TEST {
    /**
     * @description Tests getting phone number from Contact Phone recipient type
     */
    @isTest
    static void testGetPhoneNumberForRecordContactPhone() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
        testContact.FirstName = 'Test';
        testContact.LastName = 'Contact';
        testContact.Phone = '1234567890';
        testContact.MobilePhone = '0987654321';
        insert testContact;

        // Prepare bulk data
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(testAccount.Id, new List<Contact>{ testContact });

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('accountContactsMap', accountContactsMap);

        // Test Contact Phone - should return Phone first
        Test.startTest();
        String phoneNumber = RI_SMSPhoneNumberResolver.getPhoneNumberForRecord(testAccount, 'Contact Phone', bulkData);
        Test.stopTest();

        // Verify results
        Assert.areEqual('1234567890', phoneNumber, 'Should return Contact Phone');
    }

    /**
     * @description Tests getting phone number from Contact Mobile recipient type
     */
    @isTest
    static void testGetPhoneNumberForRecordContactMobile() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
        testContact.FirstName = 'Test';
        testContact.LastName = 'Contact';
        testContact.Phone = '1234567890';
        testContact.MobilePhone = '0987654321';
        insert testContact;

        // Prepare bulk data
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(testAccount.Id, new List<Contact>{ testContact });

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('accountContactsMap', accountContactsMap);

        // Test Contact Mobile - should return MobilePhone first
        Test.startTest();
        String phoneNumber = RI_SMSPhoneNumberResolver.getPhoneNumberForRecord(testAccount, 'Contact Mobile', bulkData);
        Test.stopTest();

        // Verify results
        Assert.areEqual('0987654321', phoneNumber, 'Should return Contact MobilePhone');
    }

    /**
     * @description Tests fallback when primary phone is blank
     */
    @isTest
    static void testGetPhoneNumberForRecordFallback() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
        testContact.FirstName = 'Test';
        testContact.LastName = 'Contact';
        testContact.MobilePhone = '0987654321';
        // Phone is blank
        insert testContact;

        // Prepare bulk data
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(testAccount.Id, new List<Contact>{ testContact });

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('accountContactsMap', accountContactsMap);

        // Test Contact Phone - should fall back to MobilePhone
        Test.startTest();
        String phoneNumber = RI_SMSPhoneNumberResolver.getPhoneNumberForRecord(testAccount, 'Contact Phone', bulkData);
        Test.stopTest();

        // Verify results
        Assert.areEqual('1999999999', phoneNumber, 'Should fall back to MobilePhone');
    }

    /**
     * @description Tests when no contacts are available
     */
    @isTest
    static void testGetPhoneNumberForRecordNoContacts() {
        // Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Prepare bulk data with no contacts
        Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();
        accountContactsMap.put(testAccount.Id, new List<Contact>());

        Map<String, Object> bulkData = new Map<String, Object>();
        bulkData.put('accountContactsMap', accountContactsMap);

        // Test with no contacts
        Test.startTest();
        String phoneNumber = RI_SMSPhoneNumberResolver.getPhoneNumberForRecord(testAccount, 'Contact Phone', bulkData);
        Test.stopTest();

        // Verify results
        Assert.isNull(phoneNumber, 'Should return null when no contacts');
    }
}
