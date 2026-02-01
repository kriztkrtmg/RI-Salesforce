/**
 * @description Test class for RI_QuickCreateController
 *              Tests account search and retrieval functionality
 * @author Sumee
 * @date 2026-02-02
 */
@IsTest
private class RI_QuickCreateController_TEST {
    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Create Individual (Personal) Account using utility
            Account personalAccount = RI_TestUtility.createAccount('John Doe Personal Test');
            personalAccount.Phone = '5551234567';
            personalAccount.VRNA__Email__c = 'john.doe@test.com';
            personalAccount.BillingStreet = '123 Main St';
            personalAccount.BillingCity = 'San Francisco';
            personalAccount.BillingState = 'California';
            personalAccount.BillingStateCode = 'CA';
            personalAccount.BillingPostalCode = '94105';
            insert personalAccount;

            // Create Business (Commercial) Account
            Account businessAccount = RI_TestUtility.createAccount('Acme Corp Business Test');
            businessAccount.RecordTypeId = RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT;
            businessAccount.Phone = '5559876543';
            businessAccount.VRNA__Email__c = 'info@acme.com';
            businessAccount.BillingStreet = '456 Oak Ave';
            businessAccount.BillingCity = 'Los Angeles';
            businessAccount.BillingState = null;
            businessAccount.BillingStateCode = null;
            businessAccount.BillingPostalCode = '90001';
            insert businessAccount;

            // Create Account with no address
            Account noAddressAccount = RI_TestUtility.createAccount('No Address Test Account');
            noAddressAccount.BillingStreet = null;
            noAddressAccount.BillingCity = null;
            noAddressAccount.BillingState = null;
            noAddressAccount.BillingStateCode = null;
            noAddressAccount.BillingPostalCode = null;
            insert noAddressAccount;

            // Create Contacts for the accounts using utility
            Contact personalContact = RI_TestUtility.createContactFromAccount(personalAccount);
            personalContact.FirstName = 'Jane';
            personalContact.LastName = 'Smith';
            personalContact.Email = 'jane.smith@contact.com';
            personalContact.Phone = '4441112222';
            personalContact.MobilePhone = '4443334444';
            insert personalContact;

            Contact businessContact = RI_TestUtility.createContactFromAccount(businessAccount);
            businessContact.FirstName = 'Bob';
            businessContact.LastName = 'Johnson';
            businessContact.Email = 'bob.johnson@acme.com';
            businessContact.Phone = '3332221111';
            insert businessContact;
        }
    }

    private static User getAdminUser() {
        return [
            SELECT Id
            FROM User
            WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE
            LIMIT 1
        ];
    }

    @IsTest
    static void testSearchAccountsNullSearchTerm() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts(null, 0);
            Test.stopTest();

            System.assertEquals(0, results.size(), 'Null search term should return empty list');
        }
    }

    @IsTest
    static void testSearchAccountsBlankSearchTerm() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts('', 0);
            Test.stopTest();

            System.assertEquals(0, results.size(), 'Blank search term should return empty list');
        }
    }

    @IsTest
    static void testSearchAccountsTooShortSearchTerm() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts('Jo', 0);
            Test.stopTest();

            System.assertEquals(0, results.size(), 'Search term less than 3 chars should return empty list');
        }
    }

    @IsTest
    static void testSearchAccountsByAccountName() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Set SOSL results for the test
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];
            Test.setFixedSearchResults(new List<Id>{ testAccount.Id });

            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts('John', 0);
            Test.stopTest();

            System.assert(results.size() > 0, 'Should find account by name');
            System.assertEquals('Personal', results[0].accountType, 'Account type should be Personal');
            System.assertEquals(true, results[0].isPersonal, 'isPersonal should be true');
            System.assertEquals(false, results[0].isCommercial, 'isCommercial should be false');
        }
    }

    @IsTest
    static void testSearchAccountsByBusinessAccountName() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%Acme Corp%' LIMIT 1];
            Test.setFixedSearchResults(new List<Id>{ testAccount.Id });

            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts('Acme', 0);
            Test.stopTest();

            System.assert(results.size() > 0, 'Should find business account by name');
            System.assertEquals('Business', results[0].accountType, 'Account type should be Business');
            System.assertEquals(false, results[0].isPersonal, 'isPersonal should be false');
            System.assertEquals(true, results[0].isCommercial, 'isCommercial should be true');
        }
    }

    @IsTest
    static void testSearchAccountsByContactName() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Contact testContact = [SELECT Id, AccountId FROM Contact WHERE FirstName = 'Jane' LIMIT 1];
            Test.setFixedSearchResults(new List<Id>{ testContact.Id });

            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts('Jane', 0);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null');
        }
    }

    @IsTest
    static void testSearchAccountsByContactEmail() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Contact testContact = [SELECT Id, AccountId FROM Contact WHERE Email = 'jane.smith@contact.com' LIMIT 1];
            Test.setFixedSearchResults(new List<Id>{ testContact.Id });

            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts(
                'jane.smith',
                0
            );
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null');
        }
    }

    @IsTest
    static void testSearchAccountsByPhoneNumberFormatted() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Contact testContact = [SELECT Id, AccountId FROM Contact WHERE Phone = '4441112222' LIMIT 1];
            Test.setFixedSearchResults(new List<Id>{ testContact.Id });

            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts(
                '(444) 111-2222',
                0
            );
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null for formatted phone');
        }
    }

    @IsTest
    static void testSearchAccountsByPhoneNumberUnformatted() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Contact testContact = [SELECT Id, AccountId FROM Contact WHERE Phone = '4441112222' LIMIT 1];
            Test.setFixedSearchResults(new List<Id>{ testContact.Id });

            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts(
                '4441112222',
                0
            );
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null for unformatted phone');
        }
    }

    @IsTest
    static void testSearchAccountsWithOffset() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];
            Test.setFixedSearchResults(new List<Id>{ testAccount.Id });

            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts('John', 10);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null');
        }
    }

    @IsTest
    static void testSearchAccountsWithNullOffset() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];
            Test.setFixedSearchResults(new List<Id>{ testAccount.Id });

            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts(
                'John',
                null
            );
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null with null offset');
        }
    }

    @IsTest
    static void testSearchAccountsNoResults() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.setFixedSearchResults(new List<Id>());

            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts(
                'XYZ123NonExistent',
                0
            );
            Test.stopTest();

            System.assertEquals(0, results.size(), 'Non-existent search should return empty list');
        }
    }

    @IsTest
    static void testGetAccountByIdNullId() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            RI_QuickCreateController.AccountWrapper result = RI_QuickCreateController.getAccountById(null);
            Test.stopTest();

            System.assertEquals(null, result, 'Null ID should return null');
        }
    }

    @IsTest
    static void testGetAccountByIdBlankId() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            RI_QuickCreateController.AccountWrapper result = RI_QuickCreateController.getAccountById('');
            Test.stopTest();

            System.assertEquals(null, result, 'Blank ID should return null');
        }
    }

    @IsTest
    static void testGetAccountByIdValidPersonalAccount() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id, Name FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            Test.startTest();
            RI_QuickCreateController.AccountWrapper result = RI_QuickCreateController.getAccountById(testAccount.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return account wrapper');
            System.assertEquals(testAccount.Id, result.id, 'ID should match');
            System.assertEquals('Personal', result.accountType, 'Account type should be Personal');
            System.assertEquals(true, result.isPersonal, 'isPersonal should be true');
            System.assertEquals('5551234567', result.phone, 'Phone should match');
            System.assertEquals('john.doe@test.com', result.email, 'Email should match');
        }
    }

    @IsTest
    static void testGetAccountByIdValidBusinessAccount() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id, Name FROM Account WHERE Name LIKE '%Acme Corp%' LIMIT 1];

            Test.startTest();
            RI_QuickCreateController.AccountWrapper result = RI_QuickCreateController.getAccountById(testAccount.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return account wrapper');
            System.assertEquals('Business', result.accountType, 'Account type should be Business');
            System.assertEquals(true, result.isCommercial, 'isCommercial should be true');
        }
    }

    @IsTest
    static void testGetAccountByIdAccountWithNoAddress() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%No Address%' LIMIT 1];

            Test.startTest();
            RI_QuickCreateController.AccountWrapper result = RI_QuickCreateController.getAccountById(testAccount.Id);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return account wrapper');
            System.assertEquals('', result.formattedAddress, 'Address should be empty');
        }
    }

    @IsTest
    static void testAddressFormattingFullAddress() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            Test.startTest();
            RI_QuickCreateController.AccountWrapper result = RI_QuickCreateController.getAccountById(testAccount.Id);
            Test.stopTest();

            // Should contain street, city, state, zip
            System.assert(result.formattedAddress.contains('123 Main St'), 'Should contain street');
            System.assert(result.formattedAddress.contains('San Francisco'), 'Should contain city');
            System.assert(result.formattedAddress.contains('94105'), 'Should contain zip');
        }
    }

    @IsTest
    static void testAddressFormattingPartialAddress() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%Acme Corp%' LIMIT 1];

            Test.startTest();
            RI_QuickCreateController.AccountWrapper result = RI_QuickCreateController.getAccountById(testAccount.Id);
            Test.stopTest();

            // Should handle null state gracefully
            System.assert(result.formattedAddress.contains('Los Angeles'), 'Should contain city');
            System.assert(result.formattedAddress.contains('90001'), 'Should contain zip');
        }
    }
}
