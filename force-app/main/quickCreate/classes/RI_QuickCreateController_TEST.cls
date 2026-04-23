/**
 * @description Test class for RI_QuickCreateController
 *              Tests account search and retrieval functionality
 * @author Sumee
 * @date 2026-03-31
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
    static void testSearchAccountsNameRelevanceRanking() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account startsWithJohn = RI_TestUtility.createAccount('John Carter');
            startsWithJohn.Phone = '5551110000';
            startsWithJohn.VRNA__Email__c = 'john.carter@test.com';
            insert startsWithJohn;

            Account containsJohn = RI_TestUtility.createAccount('Ana Johnson');
            containsJohn.Phone = '5552220000';
            containsJohn.VRNA__Email__c = 'ana.johnson@test.com';
            insert containsJohn;

            // Include both IDs to simulate broad SOSL match set
            Test.setFixedSearchResults(new List<Id>{ startsWithJohn.Id, containsJohn.Id });

            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts('John', 0);
            Test.stopTest();

            System.assert(results.size() >= 2, 'Expected at least two matching accounts');
            System.assertEquals(
                'John Carter',
                results[0].name,
                'Name starting with the search term should rank above later name contains matches'
            );
        }
    }

    @IsTest
    static void testSearchAccountsNamePrioritySortsAlphabeticallyWithinBucket() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account accountA = RI_TestUtility.createAccount('Test Account');
            insert accountA;
            Account accountB = RI_TestUtility.createAccount('Test Submission Test');
            insert accountB;

            Test.setFixedSearchResults(new List<Id>{ accountB.Id, accountA.Id });

            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.searchAccounts('Test', 0);
            Test.stopTest();

            System.assert(results.size() >= 2, 'Expected at least two matching accounts');
            System.assertEquals(
                'Test Account',
                results[0].name,
                'Within the same name-priority bucket, results should sort alphabetically by account name'
            );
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

    // =========================================================================
    // CREATE PERSONAL ACCOUNT TESTS
    // =========================================================================

    @IsTest
    static void testCreatePersonalAccountSuccess() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            RI_QuickCreatePayload payload = buildPersonalPayload(
                'Test Personal Account',
                'Website',
                'Test',
                'User',
                'test@example.com',
                '5551234567',
                '100 Test St',
                'Test City',
                'CA',
                '90001',
                null
            );

            Test.startTest();
            RI_QuickCreateController.AccountCreationResult result = RI_QuickCreateController.createPersonalAccount(
                payload
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(true, result.isSuccess, 'Should be successful');
            System.assertNotEquals(null, result.accountId, 'Account ID should not be null');
            System.assertNotEquals(null, result.contactId, 'Contact ID should not be null');
            System.assertEquals('Test Personal Account', result.accountName, 'Account name should match');

            // Verify Account was created
            Account createdAccount = [
                SELECT Id, Name, Phone, VRNA__Email__c, RecordType.DeveloperName
                FROM Account
                WHERE Id = :result.accountId
            ];
            System.assertEquals('Test Personal Account', createdAccount.Name, 'Account name should match');
            System.assertEquals(
                'Individual_Account_Suspect_Prospect',
                createdAccount.RecordType.DeveloperName,
                'Record type should be Individual_Account_Suspect_Prospect'
            );

            // Verify Contact was created
            Contact createdContact = [
                SELECT Id, FirstName, LastName, AccountId
                FROM Contact
                WHERE Id = :result.contactId
            ];
            System.assertEquals('Test', createdContact.FirstName, 'First name should match');
            System.assertEquals('User', createdContact.LastName, 'Last name should match');
            System.assertEquals(result.accountId, createdContact.AccountId, 'Contact should be linked to account');
        }
    }

    @IsTest
    static void testCreatePersonalAccountWithReferralCustomer() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account customerAccount = RI_TestUtility.createAccount('Existing Customer Account');
            customerAccount.Type = 'Customer';
            insert customerAccount;

            RI_QuickCreatePayload payload = buildPersonalPayload(
                'Referral Test Account',
                'Customer Referral',
                'Referral',
                'Test',
                'referral@example.com',
                '5559876543',
                '200 Referral St',
                'Referral City',
                'NY',
                '10001',
                null
            );
            payload.accountDetails.selectedCustomerId = customerAccount.Id;

            Test.startTest();
            RI_QuickCreateController.AccountCreationResult result = RI_QuickCreateController.createPersonalAccount(
                payload
            );
            Test.stopTest();

            System.assertEquals(true, result.isSuccess, 'Should be successful');

            // Verify Customer_Name__c was set
            Account createdAccount = [SELECT Id, Customer_Name__c FROM Account WHERE Id = :result.accountId];
            System.assertEquals(
                customerAccount.Id,
                createdAccount.Customer_Name__c,
                'Customer_Name__c should be set to customer account'
            );
        }
    }

    @IsTest
    static void testCreatePersonalAccountWithNewPartner() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            RI_QuickCreatePayload payload = buildPersonalPayload(
                'Partner Referral Account',
                'Referral Partner',
                'Partner',
                'Referral',
                'partner@example.com',
                '5551112222',
                '300 Partner St',
                'Partner City',
                'TX',
                '75001',
                null
            );
            payload.accountDetails.newPartnerName = 'New Test Partner';

            Test.startTest();
            RI_QuickCreateController.AccountCreationResult result = RI_QuickCreateController.createPersonalAccount(
                payload
            );
            Test.stopTest();

            System.assertEquals(true, result.isSuccess, 'Should be successful');

            // Verify new partner record was created
            List<Partner__c> partners = [SELECT Id, Name FROM Partner__c WHERE Name = 'New Test Partner'];
            System.assertEquals(1, partners.size(), 'Partner record should be created');

            // Verify Partner__c was set on the account
            Account createdAccount = [SELECT Id, Partner__c FROM Account WHERE Id = :result.accountId];
            System.assertEquals(partners[0].Id, createdAccount.Partner__c, 'Partner__c should be set to new partner');
        }
    }

    @IsTest
    static void testCreatePersonalAccountNullPayload() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            try {
                RI_QuickCreateController.createPersonalAccount(null);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage().length() > 0, 'Should have error message');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testCreatePersonalAccountWithoutLastName() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            RI_QuickCreatePayload payload = buildPersonalPayload(
                'No LastName Account',
                'Website',
                'OnlyFirst',
                '',
                'nolast@example.com',
                '5553334444',
                '400 Test St',
                'Test City',
                'FL',
                '33101',
                null
            );

            Test.startTest();
            RI_QuickCreateController.AccountCreationResult result = RI_QuickCreateController.createPersonalAccount(
                payload
            );
            Test.stopTest();

            System.assertEquals(true, result.isSuccess, 'Should succeed when last name blank but insured name set');
            Contact createdContact = [
                SELECT LastName
                FROM Contact
                WHERE Id = :result.contactId
            ];
            System.assertEquals(
                'No LastName Account',
                createdContact.LastName,
                'Contact LastName should fall back to insured name per getContactLastName'
            );
        }
    }

    // =========================================================================
    // CREATE COMMERCIAL ACCOUNT TESTS
    // =========================================================================

    @IsTest
    static void testCreateCommercialAccountSuccess() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            RI_QuickCreatePayload payload = buildCommercialPayload(
                'Test Commercial LLC',
                'Website',
                '5559998888',
                'Business',
                'Owner',
                'biz@example.com',
                '5557776666',
                '500 Business Blvd',
                'Commerce City',
                'IL',
                '60601',
                null
            );

            Test.startTest();
            RI_QuickCreateController.AccountCreationResult result = RI_QuickCreateController.createCommercialAccount(
                payload
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(true, result.isSuccess, 'Should be successful');
            System.assertEquals('Test Commercial LLC', result.accountName, 'Account name should match');

            // Verify Account was created with business suspect/prospect record type
            Account createdAccount = [
                SELECT Id, Name, RecordType.DeveloperName
                FROM Account
                WHERE Id = :result.accountId
            ];
            System.assertEquals('Test Commercial LLC', createdAccount.Name, 'Account name should match');
            System.assertEquals(
                'Business_Account_Suspect_Prospect',
                createdAccount.RecordType.DeveloperName,
                'Record type should be Business_Account_Suspect_Prospect'
            );

            Contact createdContact = [
                SELECT Id, Phone, MobilePhone
                FROM Contact
                WHERE Id = :result.contactId
            ];
            System.assertEquals('5559998888', createdContact.Phone, 'Contact Phone should map from business phone');
            System.assertEquals(
                '5557776666',
                createdContact.MobilePhone,
                'Contact MobilePhone should map from contact phone number'
            );
        }
    }

    @IsTest
    static void testCreateCommercialAccountNullPayload() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            try {
                RI_QuickCreateController.createCommercialAccount(null);
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage().length() > 0, 'Should have error message');
            }
            Test.stopTest();
        }
    }

    // =========================================================================
    // CHECK DUPLICATE ACCOUNT TESTS
    // =========================================================================

    @IsTest
    static void testCheckDuplicateAccountNoDuplicates() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            RI_QuickSubmissionService.DuplicateAccountResult result = RI_QuickCreateController.checkDuplicateAccount(
                'Completely',
                'Unique',
                '',
                'unique@neverexists.com',
                '0000000000',
                'Personal'
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
        }
    }

    @IsTest
    static void testCheckDuplicateAccountNullParams() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            RI_QuickSubmissionService.DuplicateAccountResult result = RI_QuickCreateController.checkDuplicateAccount(
                null,
                null,
                null,
                null,
                null,
                'Personal'
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
        }
    }

    @IsTest
    static void testCheckDuplicateAccountWithExistingName() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            RI_QuickSubmissionService.DuplicateAccountResult result = RI_QuickCreateController.checkDuplicateAccount(
                'John',
                'Doe',
                '',
                'john.doe@test.com',
                '5551234567',
                'Personal'
            );
            Test.stopTest();

            // Result depends on org configuration
            System.assertNotEquals(null, result, 'Result should not be null');
        }
    }

    @IsTest
    static void testCheckDuplicateAccountCommercial() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            RI_QuickSubmissionService.DuplicateAccountResult result = RI_QuickCreateController.checkDuplicateAccount(
                '',
                '',
                'Acme Corp Business Test',
                'info@acme.com',
                '5559876543',
                'Commercial'
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
        }
    }

    // =========================================================================
    // CREATE POLICY TESTS
    // =========================================================================

    @IsTest
    static void testCreatePolicyPersonalHappyPath() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            Test.startTest();
            String policyId = RI_QuickCreateController.createPolicy(
                testAccount.Id,
                'Homeowners',
                '2026-06-01',
                '2027-06-01',
                5000,
                adminUser.Id,
                adminUser.Id,
                null,
                false,
                'CA'
            );
            Test.stopTest();

            System.assertNotEquals(null, policyId, 'Should return a policy ID');

            VRNA__Policy__c policy = [
                SELECT
                    VRNA__Account__c,
                    VRNA__Policy_Type__c,
                    VRNA__Department__c,
                    VRNA__Status__c,
                    Creation_Source__c,
                    VRNA__Target_Premium__c,
                    VRNA__Effective_Date__c,
                    VRNA__Expiration_Date__c,
                    VRNA__Primary_Producer__c,
                    VRNA__Account_Manager__c,
                    VRNA__Policy_Issuing_State_picklist__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
            ];
            System.assertEquals(testAccount.Id, policy.VRNA__Account__c, 'Account should match');
            System.assertEquals('Homeowners', policy.VRNA__Policy_Type__c, 'Policy type should match');
            System.assertEquals('Personal', policy.VRNA__Department__c, 'Department should be Personal');
            System.assertEquals('Pre-Qualification', policy.VRNA__Status__c, 'Status should be Pre-Qualification');
            System.assertEquals('QuickCreate', policy.Creation_Source__c, 'Creation source should be QuickCreate');
            System.assertEquals(5000, policy.VRNA__Target_Premium__c, 'Target premium should match');
            System.assertEquals(
                Date.newInstance(2026, 6, 1),
                policy.VRNA__Effective_Date__c,
                'Effective date should match'
            );
            System.assertEquals(
                Date.newInstance(2027, 6, 1),
                policy.VRNA__Expiration_Date__c,
                'Expiration date should match'
            );
            System.assertEquals(adminUser.Id, policy.VRNA__Primary_Producer__c, 'Primary producer should match');
            System.assertEquals(adminUser.Id, policy.VRNA__Account_Manager__c, 'Account manager should match');
            System.assertEquals('CA', policy.VRNA__Policy_Issuing_State_picklist__c, 'Risk state should match');
        }
    }

    @IsTest
    static void testCreatePolicyCommercialHappyPath() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account businessAccount = [SELECT Id FROM Account WHERE Name LIKE '%Acme Corp%' LIMIT 1];

            Test.startTest();
            String policyId = RI_QuickCreateController.createPolicy(
                businessAccount.Id,
                'General Liability',
                '2026-07-01',
                null,
                10000,
                null,
                adminUser.Id,
                null,
                true,
                null
            );
            Test.stopTest();

            System.assertNotEquals(null, policyId, 'Should return a policy ID');

            VRNA__Policy__c policy = [
                SELECT
                    VRNA__Department__c,
                    VRNA__Expiration_Date__c,
                    VRNA__Primary_Producer__c,
                    VRNA__Policy_Issuing_State_picklist__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
            ];
            System.assertEquals('Commercial', policy.VRNA__Department__c, 'Department should be Commercial');
            System.assertEquals(
                null,
                policy.VRNA__Expiration_Date__c,
                'Expiration date should be null when not provided'
            );
            System.assertEquals(null, policy.VRNA__Primary_Producer__c, 'Producer should be null when not provided');
            System.assertEquals(
                null,
                policy.VRNA__Policy_Issuing_State_picklist__c,
                'Risk state should be null when not provided'
            );
        }
    }

    @IsTest
    static void testCreatePolicyMinimalFields() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            Test.startTest();
            String policyId = RI_QuickCreateController.createPolicy(
                testAccount.Id,
                'Personal Auto',
                null,
                null,
                1,
                null,
                null,
                null,
                false,
                null
            );
            Test.stopTest();

            System.assertNotEquals(null, policyId, 'Should return a policy ID');
        }
    }

    @IsTest
    static void testCreatePolicyBlankAccountId() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            try {
                RI_QuickCreateController.createPolicy(
                    '',
                    'Homeowners',
                    null,
                    null,
                    5000,
                    null,
                    null,
                    null,
                    false,
                    null
                );
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage().contains('Account ID is required'), 'Should contain expected message');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testCreatePolicyBlankPolicyType() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            Test.startTest();
            try {
                RI_QuickCreateController.createPolicy(
                    testAccount.Id,
                    '',
                    null,
                    null,
                    5000,
                    null,
                    null,
                    null,
                    false,
                    null
                );
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Policy Coverage Type is required'),
                    'Should contain expected message'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testCreatePolicyNullTargetPremium() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            Test.startTest();
            try {
                RI_QuickCreateController.createPolicy(
                    testAccount.Id,
                    'Homeowners',
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    false,
                    null
                );
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage().contains('Target Premium is required'), 'Should contain expected message');
            }
            Test.stopTest();
        }
    }

    // =========================================================================
    // CREATE WON POLICY TESTS
    // =========================================================================

    @IsTest
    static void testCreateWonPolicyHappyPath() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            Test.startTest();
            String policyId = RI_QuickCreateController.createWonPolicy(
                testAccount.Id,
                'Homeowners',
                '2026-06-01',
                '2027-06-01',
                null,
                8500,
                'POL-123456',
                '2026-05-15',
                adminUser.Id,
                adminUser.Id,
                null,
                false,
                'CA'
            );
            Test.stopTest();

            System.assertNotEquals(null, policyId, 'Should return a policy ID');

            VRNA__Policy__c policy = [
                SELECT
                    VRNA__Account__c,
                    VRNA__Policy_Type__c,
                    VRNA__Department__c,
                    VRNA__Status__c,
                    Creation_Source__c,
                    VRNA__Initial_Premium_Amount__c,
                    VRNA__Policy_Number__c,
                    Date_Bound__c,
                    VRNA__Effective_Date__c,
                    VRNA__Expiration_Date__c,
                    VRNA__Primary_Producer__c,
                    VRNA__Account_Manager__c,
                    VRNA__Policy_Issuing_State_picklist__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
            ];
            System.assertEquals(testAccount.Id, policy.VRNA__Account__c, 'Account should match');
            System.assertEquals('Homeowners', policy.VRNA__Policy_Type__c, 'Policy type should match');
            System.assertEquals('Personal', policy.VRNA__Department__c, 'Department should be Personal');
            System.assertEquals('Proposal', policy.VRNA__Status__c, 'Status should be Proposal');
            System.assertEquals('QuickCreate', policy.Creation_Source__c, 'Creation source should be QuickCreate');
            System.assertEquals(8500, policy.VRNA__Initial_Premium_Amount__c, 'Premium amount should match');
            System.assertEquals('POL-123456', policy.VRNA__Policy_Number__c, 'Policy number should match');
            System.assertEquals(Date.newInstance(2026, 5, 15), policy.Date_Bound__c, 'Bound date should match');
            System.assertEquals(
                Date.newInstance(2026, 6, 1),
                policy.VRNA__Effective_Date__c,
                'Effective date should match'
            );
            System.assertEquals(
                Date.newInstance(2027, 6, 1),
                policy.VRNA__Expiration_Date__c,
                'Expiration date should match'
            );
            System.assertEquals('CA', policy.VRNA__Policy_Issuing_State_picklist__c, 'Risk state should match');
        }
    }

    @IsTest
    static void testCreateWonPolicyCommercialWithMinimalFields() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account businessAccount = [SELECT Id FROM Account WHERE Name LIKE '%Acme Corp%' LIMIT 1];

            Test.startTest();
            String policyId = RI_QuickCreateController.createWonPolicy(
                businessAccount.Id,
                'General Liability',
                null,
                null,
                null,
                null,
                null,
                null,
                null,
                null,
                null,
                true,
                null
            );
            Test.stopTest();

            System.assertNotEquals(null, policyId, 'Should return a policy ID');

            VRNA__Policy__c policy = [
                SELECT
                    VRNA__Department__c,
                    VRNA__Initial_Premium_Amount__c,
                    VRNA__Policy_Number__c,
                    Date_Bound__c,
                    VRNA__Effective_Date__c,
                    VRNA__Expiration_Date__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
            ];
            System.assertEquals('Commercial', policy.VRNA__Department__c, 'Department should be Commercial');
            System.assertEquals(
                null,
                policy.VRNA__Initial_Premium_Amount__c,
                'Premium should be null when not provided'
            );
            System.assertEquals(null, policy.VRNA__Policy_Number__c, 'Policy number should be null when not provided');
            System.assertEquals(null, policy.Date_Bound__c, 'Bound date should be null when not provided');
        }
    }

    @IsTest
    static void testCreateWonPolicyBlankAccountId() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            try {
                RI_QuickCreateController.createWonPolicy(
                    '',
                    'Homeowners',
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    false,
                    null
                );
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage().contains('Account ID is required'), 'Should contain expected message');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testCreateWonPolicyBlankPolicyType() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            Test.startTest();
            try {
                RI_QuickCreateController.createWonPolicy(
                    testAccount.Id,
                    '',
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                    false,
                    null
                );
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Policy Coverage Type is required'),
                    'Should contain expected message'
                );
            }
            Test.stopTest();
        }
    }

    // =========================================================================
    // WRAPPER CLASS TESTS
    // =========================================================================

    @IsTest
    static void testAccountCreationResultWrapper() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];
            Contact testContact = [SELECT Id FROM Contact WHERE FirstName = 'Jane' LIMIT 1];

            RI_QuickCreateController.AccountCreationResult result = new RI_QuickCreateController.AccountCreationResult();
            result.accountId = testAccount.Id;
            result.contactId = testContact.Id;
            result.accountName = 'Test Account';
            result.isSuccess = true;

            System.assertEquals(testAccount.Id, result.accountId, 'Account ID should match');
            System.assertEquals(testContact.Id, result.contactId, 'Contact ID should match');
            System.assertEquals('Test Account', result.accountName, 'Account name should match');
            System.assertEquals(true, result.isSuccess, 'isSuccess should be true');
        }
    }

    // =========================================================================
    // CREATE CHILD POLICIES TESTS
    // =========================================================================

    @IsTest
    static void testCreateChildPoliciesHappyPath() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            VRNA__Policy__c parentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            parentPolicy.VRNA__Policy_Type__c = 'Personal Package';
            parentPolicy.VRNA__Department__c = 'Personal';
            parentPolicy.VRNA__Primary_Producer__c = adminUser.Id;
            parentPolicy.VRNA__Account_Manager__c = adminUser.Id;
            insert parentPolicy;

            String childrenJson =
                '[' +
                '{"policyCoverageType":"Homeowners","targetPremium":5000},' +
                '{"policyCoverageType":"Personal Auto","targetPremium":3000}' +
                ']';

            Test.startTest();
            String result = RI_QuickCreateController.createChildPolicies(parentPolicy.Id, childrenJson);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return child policy IDs');

            List<String> childIds = result.split(',');
            System.assertEquals(2, childIds.size(), 'Should create 2 child policies');

            VRNA__Policy__c updatedParent = [
                SELECT VRNA__Package_Type__c
                FROM VRNA__Policy__c
                WHERE Id = :parentPolicy.Id
            ];
            System.assertEquals(
                'Package Parent',
                updatedParent.VRNA__Package_Type__c,
                'Parent should be marked as Package Parent'
            );

            List<VRNA__Policy__c> children = [
                SELECT
                    VRNA__Policy_Type__c,
                    VRNA__Target_Premium__c,
                    VRNA__Package_Type__c,
                    VRNA__LOBs_Parent_Policy__c,
                    VRNA__Account__c,
                    VRNA__Department__c,
                    VRNA__Status__c,
                    Creation_Source__c
                FROM VRNA__Policy__c
                WHERE VRNA__LOBs_Parent_Policy__c = :parentPolicy.Id
                ORDER BY VRNA__Policy_Type__c
            ];
            System.assertEquals(2, children.size(), 'Should have 2 child records');
            System.assertEquals('Package LOB', children[0].VRNA__Package_Type__c, 'Child should be Package LOB');
            System.assertEquals(
                parentPolicy.Id,
                children[0].VRNA__LOBs_Parent_Policy__c,
                'Child should link to parent'
            );
            System.assertEquals(testAccount.Id, children[0].VRNA__Account__c, 'Child should inherit account');
            System.assertEquals('Personal', children[0].VRNA__Department__c, 'Child should inherit department');
            System.assertEquals('Pre-Qualification', children[0].VRNA__Status__c, 'Child should inherit status');
            System.assertEquals('QuickCreate', children[0].Creation_Source__c, 'Child should have QuickCreate source');
        }
    }

    @IsTest
    static void testCreateChildPoliciesInheritsFieldsFromParent() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            VRNA__Policy__c parentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            parentPolicy.VRNA__Policy_Type__c = 'Personal Package';
            parentPolicy.VRNA__Department__c = 'Personal';
            parentPolicy.VRNA__Effective_Date__c = Date.newInstance(2026, 6, 1);
            parentPolicy.VRNA__Expiration_Date__c = Date.newInstance(2027, 6, 1);
            parentPolicy.VRNA__Primary_Producer__c = adminUser.Id;
            parentPolicy.VRNA__Account_Manager__c = adminUser.Id;
            parentPolicy.VRNA__Policy_Issuing_State_picklist__c = 'CA';
            insert parentPolicy;

            String childrenJson = '[{"policyCoverageType":"Homeowners","targetPremium":8000}]';

            Test.startTest();
            RI_QuickCreateController.createChildPolicies(parentPolicy.Id, childrenJson);
            Test.stopTest();

            VRNA__Policy__c child = [
                SELECT
                    VRNA__Effective_Date__c,
                    VRNA__Expiration_Date__c,
                    VRNA__Primary_Producer__c,
                    VRNA__Account_Manager__c,
                    VRNA__Policy_Issuing_State_picklist__c,
                    VRNA__Target_Premium__c
                FROM VRNA__Policy__c
                WHERE VRNA__LOBs_Parent_Policy__c = :parentPolicy.Id
                LIMIT 1
            ];
            System.assertEquals(
                Date.newInstance(2026, 6, 1),
                child.VRNA__Effective_Date__c,
                'Should inherit effective date'
            );
            System.assertEquals(
                Date.newInstance(2027, 6, 1),
                child.VRNA__Expiration_Date__c,
                'Should inherit expiration date'
            );
            System.assertEquals(adminUser.Id, child.VRNA__Primary_Producer__c, 'Should inherit primary producer');
            System.assertEquals(adminUser.Id, child.VRNA__Account_Manager__c, 'Should inherit account manager');
            System.assertEquals('CA', child.VRNA__Policy_Issuing_State_picklist__c, 'Should inherit risk state');
            System.assertEquals(8000, child.VRNA__Target_Premium__c, 'Should have child-specific target premium');
        }
    }

    @IsTest
    static void testCreateChildPoliciesBlankParentId() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            try {
                RI_QuickCreateController.createChildPolicies('', '[{"policyCoverageType":"Homeowners"}]');
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Parent Policy ID is required'),
                    'Should contain expected message'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testCreateChildPoliciesBlankChildrenJson() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];
            VRNA__Policy__c parentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            insert parentPolicy;

            Test.startTest();
            try {
                RI_QuickCreateController.createChildPolicies(parentPolicy.Id, '');
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('Child opportunities data is required'),
                    'Should contain expected message'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testCreateChildPoliciesEmptyChildrenArray() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];
            VRNA__Policy__c parentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            insert parentPolicy;

            Test.startTest();
            try {
                RI_QuickCreateController.createChildPolicies(parentPolicy.Id, '[]');
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('At least one child opportunity is required'),
                    'Should contain expected message'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testCreateChildPoliciesChildMissingCoverageType() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];
            VRNA__Policy__c parentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            parentPolicy.VRNA__Department__c = 'Personal';
            insert parentPolicy;

            String childrenJson = '[{"policyCoverageType":"","targetPremium":5000}]';

            Test.startTest();
            try {
                RI_QuickCreateController.createChildPolicies(parentPolicy.Id, childrenJson);
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException e) {
                System.assert(
                    e.getMessage().contains('All child opportunities must have a Policy / Coverage Type'),
                    'Should contain expected message'
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testCreateChildPoliciesWonPolicyParent() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            VRNA__Policy__c parentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Proposal', false);
            parentPolicy.VRNA__Policy_Type__c = 'Personal Package';
            parentPolicy.VRNA__Department__c = 'Personal';
            parentPolicy.VRNA__Primary_Producer__c = adminUser.Id;
            parentPolicy.VRNA__Account_Manager__c = adminUser.Id;
            insert parentPolicy;

            String childrenJson = '[{"policyCoverageType":"Personal Auto","targetPremium":2500}]';

            Test.startTest();
            RI_QuickCreateController.createChildPolicies(parentPolicy.Id, childrenJson);
            Test.stopTest();

            VRNA__Policy__c child = [
                SELECT VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE VRNA__LOBs_Parent_Policy__c = :parentPolicy.Id
                LIMIT 1
            ];
            System.assertEquals(
                'Proposal',
                child.VRNA__Status__c,
                'Child should inherit Proposal status from won parent'
            );
        }
    }

    // =========================================================================
    // HELPER METHODS
    // =========================================================================

    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static RI_QuickCreatePayload buildPersonalPayload(
        String insuredName,
        String leadSource,
        String firstName,
        String lastName,
        String email,
        String phone,
        String street,
        String city,
        String state,
        String postalCode,
        String country
    ) {
        RI_QuickCreatePayload payload = new RI_QuickCreatePayload();
        payload.department = 'Personal';

        RI_QuickCreatePayload.AccountDetails details = new RI_QuickCreatePayload.AccountDetails();
        details.insuredName = insuredName;
        details.leadSource = leadSource;
        details.firstName = firstName;
        details.lastName = lastName;
        details.email = email;
        details.phone = phone;

        RI_QuickCreatePayload.AddressDetails address = new RI_QuickCreatePayload.AddressDetails();
        address.street = street;
        address.city = city;
        address.state = state;
        address.postalCode = postalCode;
        address.country = country;
        details.address = address;

        payload.accountDetails = details;
        return payload;
    }

    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static RI_QuickCreatePayload buildCommercialPayload(
        String businessName,
        String leadSource,
        String businessPhone,
        String firstName,
        String lastName,
        String email,
        String phone,
        String street,
        String city,
        String state,
        String postalCode,
        String country
    ) {
        RI_QuickCreatePayload payload = new RI_QuickCreatePayload();
        payload.department = 'Commercial';

        RI_QuickCreatePayload.AccountDetails details = new RI_QuickCreatePayload.AccountDetails();
        details.businessName = businessName;
        details.leadSource = leadSource;
        details.businessPhone = businessPhone;
        details.firstName = firstName;
        details.lastName = lastName;
        details.email = email;
        details.phone = phone;

        RI_QuickCreatePayload.AddressDetails address = new RI_QuickCreatePayload.AddressDetails();
        address.street = street;
        address.city = city;
        address.state = state;
        address.postalCode = postalCode;
        address.country = country;
        details.address = address;

        payload.accountDetails = details;
        return payload;
    }

    // =========================================================================
    // CHECK DUPLICATE POLICY TESTS
    // =========================================================================

    @IsTest
    static void testCheckDuplicatePolicyNoDuplicate() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            Test.startTest();
            RI_QuickCreateController.DuplicatePolicyCheckResult result = RI_QuickCreateController.checkDuplicatePolicy(
                testAccount.Id,
                'Personal Auto'
            );
            Test.stopTest();

            System.assertEquals(false, result.hasDuplicate, 'Should not find duplicate when no policies exist');
        }
    }

    @IsTest
    static void testCheckDuplicatePolicyWithDuplicate() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            policy.VRNA__Policy_Type__c = 'Personal Auto';
            policy.VRNA__Department__c = 'Personal';
            policy.VRNA__Effective_Date__c = Date.newInstance(2026, 6, 1);
            policy.VRNA__Expiration_Date__c = Date.newInstance(2027, 6, 1);
            policy.VRNA__Account_Manager__c = adminUser.Id;
            insert policy;

            Test.startTest();
            RI_QuickCreateController.DuplicatePolicyCheckResult result = RI_QuickCreateController.checkDuplicatePolicy(
                testAccount.Id,
                'Personal Auto'
            );
            Test.stopTest();

            System.assertEquals(true, result.hasDuplicate, 'Should find duplicate policy');
            System.assertEquals(policy.Id, result.policyId, 'Should return matching policy ID');
            System.assertEquals('Personal Auto', result.policyType, 'Should return policy type');
            System.assertEquals('Pre-Qualification', result.stage, 'Should return policy stage');
        }
    }

    @IsTest
    static void testCheckDuplicatePolicyExpiredExcluded() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Expired', false);
            policy.VRNA__Policy_Type__c = 'Personal Auto';
            policy.VRNA__Department__c = 'Personal';
            policy.VRNA__Account_Manager__c = adminUser.Id;
            insert policy;

            Test.startTest();
            RI_QuickCreateController.DuplicatePolicyCheckResult result = RI_QuickCreateController.checkDuplicatePolicy(
                testAccount.Id,
                'Personal Auto'
            );
            Test.stopTest();

            System.assertEquals(false, result.hasDuplicate, 'Should not find expired policy as duplicate');
        }
    }

    @IsTest
    static void testCheckDuplicatePolicyCancelledExcluded() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Cancelled', false);
            policy.VRNA__Policy_Type__c = 'Personal Auto';
            policy.VRNA__Department__c = 'Personal';
            policy.VRNA__Account_Manager__c = adminUser.Id;
            insert policy;

            Test.startTest();
            RI_QuickCreateController.DuplicatePolicyCheckResult result = RI_QuickCreateController.checkDuplicatePolicy(
                testAccount.Id,
                'Personal Auto'
            );
            Test.stopTest();

            System.assertEquals(false, result.hasDuplicate, 'Should not find cancelled policy as duplicate');
        }
    }

    @IsTest
    static void testCheckDuplicatePolicyNullParams() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            RI_QuickCreateController.DuplicatePolicyCheckResult result = RI_QuickCreateController.checkDuplicatePolicy(
                null,
                null
            );
            Test.stopTest();

            System.assertEquals(false, result.hasDuplicate, 'Should return false for null params');
        }
    }

    @IsTest
    static void testCheckDuplicatePolicyBlankParams() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            RI_QuickCreateController.DuplicatePolicyCheckResult result = RI_QuickCreateController.checkDuplicatePolicy(
                '',
                ''
            );
            Test.stopTest();

            System.assertEquals(false, result.hasDuplicate, 'Should return false for blank params');
        }
    }

    // =========================================================================
    // UPDATE EXISTING POLICY TESTS
    // =========================================================================

    @IsTest
    static void testUpdateExistingPolicyHappyPath() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            policy.VRNA__Policy_Type__c = 'Personal Auto';
            policy.VRNA__Department__c = 'Personal';
            policy.VRNA__Account_Manager__c = adminUser.Id;
            insert policy;

            Test.startTest();
            String resultId = RI_QuickCreateController.updateExistingPolicy(
                policy.Id,
                '2026-07-01',
                '2027-07-01',
                5000,
                null,
                null,
                null,
                null,
                null,
                adminUser.Id
            );
            Test.stopTest();

            System.assertEquals(policy.Id, resultId, 'Should return the updated policy ID');

            VRNA__Policy__c updated = [
                SELECT VRNA__Effective_Date__c, VRNA__Expiration_Date__c, VRNA__Target_Premium__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
            ];
            System.assertEquals(
                Date.newInstance(2026, 7, 1),
                updated.VRNA__Effective_Date__c,
                'Effective date should be updated'
            );
            System.assertEquals(
                Date.newInstance(2027, 7, 1),
                updated.VRNA__Expiration_Date__c,
                'Expiration date should be updated'
            );
            System.assertEquals(5000, updated.VRNA__Target_Premium__c, 'Target premium should be updated');
        }
    }

    @IsTest
    static void testUpdateExistingPolicyBlankPolicyId() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            try {
                RI_QuickCreateController.updateExistingPolicy('', null, null, null, null, null, null, null, null, null);
                System.assert(false, 'Should have thrown AuraHandledException');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage().contains('Policy ID is required'), 'Should contain expected message');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testDuplicatePolicyCheckResultWrapper() {
        RI_QuickCreateController.DuplicatePolicyCheckResult result = new RI_QuickCreateController.DuplicatePolicyCheckResult(
            false,
            null
        );
        result.policyId = 'testId';
        result.accountName = 'Test Account';
        result.policyType = 'Personal Auto';
        result.effectiveDate = '2026-06-01';
        result.stage = 'Pre-Qualification';

        System.assertEquals(false, result.hasDuplicate, 'hasDuplicate should be false');
        System.assertEquals('testId', result.policyId, 'policyId should match');
        System.assertEquals('Test Account', result.accountName, 'accountName should match');
        System.assertEquals('Personal Auto', result.policyType, 'policyType should match');
        System.assertEquals('2026-06-01', result.effectiveDate, 'effectiveDate should match');
        System.assertEquals('Pre-Qualification', result.stage, 'stage should match');
    }

    // =========================================================================
    // GET CHILD POLICIES TESTS
    // =========================================================================

    @IsTest
    static void testGetChildPoliciesNoChildren() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            VRNA__Policy__c parentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            parentPolicy.VRNA__Policy_Type__c = 'Personal Package';
            parentPolicy.VRNA__Department__c = 'Personal';
            parentPolicy.VRNA__Account_Manager__c = adminUser.Id;
            insert parentPolicy;

            Test.startTest();
            List<RI_QuickCreateController.ChildPolicyResult> results = RI_QuickCreateController.getChildPolicies(
                parentPolicy.Id
            );
            Test.stopTest();

            System.assertEquals(0, results.size(), 'Should return empty list when no children exist');
        }
    }

    @IsTest
    static void testGetChildPoliciesWithChildren() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            VRNA__Policy__c parentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            parentPolicy.VRNA__Policy_Type__c = 'Personal Package';
            parentPolicy.VRNA__Department__c = 'Personal';
            parentPolicy.VRNA__Account_Manager__c = adminUser.Id;
            insert parentPolicy;

            String childrenJson =
                '[{"policyCoverageType":"Homeowners","targetPremium":5000},' +
                '{"policyCoverageType":"Personal Auto","targetPremium":3000}]';
            RI_QuickCreateController.createChildPolicies(parentPolicy.Id, childrenJson);

            Test.startTest();
            List<RI_QuickCreateController.ChildPolicyResult> results = RI_QuickCreateController.getChildPolicies(
                parentPolicy.Id
            );
            Test.stopTest();

            System.assertEquals(2, results.size(), 'Should return 2 child policies');
            System.assertNotEquals(null, results[0].id, 'Child should have an ID');
            System.assertNotEquals(null, results[0].policyCoverageType, 'Child should have a policy type');
        }
    }

    @IsTest
    static void testGetChildPoliciesBlankId() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            List<RI_QuickCreateController.ChildPolicyResult> results = RI_QuickCreateController.getChildPolicies('');
            Test.stopTest();

            System.assertEquals(0, results.size(), 'Should return empty list for blank ID');
        }
    }

    // =========================================================================
    // UPDATE CHILD POLICY PREMIUMS TESTS
    // =========================================================================

    @IsTest
    static void testUpdateChildPolicyPremiums() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account testAccount = [SELECT Id FROM Account WHERE Name LIKE '%John Doe%' LIMIT 1];

            VRNA__Policy__c parentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            parentPolicy.VRNA__Policy_Type__c = 'Personal Package';
            parentPolicy.VRNA__Department__c = 'Personal';
            parentPolicy.VRNA__Account_Manager__c = adminUser.Id;
            insert parentPolicy;

            String childrenJson = '[{"policyCoverageType":"Homeowners","targetPremium":1000}]';
            String childIds = RI_QuickCreateController.createChildPolicies(parentPolicy.Id, childrenJson);
            String childId = childIds.trim();

            String premiumsJson = '[{"id":"' + childId + '","premiumAmount":7500}]';

            Test.startTest();
            RI_QuickCreateController.updateChildPolicyPremiums(premiumsJson);
            Test.stopTest();

            VRNA__Policy__c updatedChild = [
                SELECT VRNA__Initial_Premium_Amount__c
                FROM VRNA__Policy__c
                WHERE Id = :childId
            ];
            System.assertEquals(
                7500,
                updatedChild.VRNA__Initial_Premium_Amount__c,
                'Premium should be updated to 7500'
            );
        }
    }

    @IsTest
    static void testUpdateChildPolicyPremiumsBlankJson() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            RI_QuickCreateController.updateChildPolicyPremiums('');
            Test.stopTest();
            // No exception means success - blank json is a no-op
        }
    }

    @IsTest
    static void testChildPolicyResultWrapper() {
        VRNA__Policy__c mockPolicy = new VRNA__Policy__c();
        mockPolicy.VRNA__Policy_Type__c = 'Homeowners';
        mockPolicy.VRNA__Initial_Premium_Amount__c = 5000;

        RI_QuickCreateController.ChildPolicyResult result = new RI_QuickCreateController.ChildPolicyResult(mockPolicy);

        System.assertEquals('Homeowners', result.policyCoverageType, 'policyCoverageType should match');
        System.assertEquals(5000, result.premiumAmount, 'premiumAmount should match');
    }

    @IsTest
    static void testChildPremiumUpdateWrapper() {
        RI_QuickCreateController.ChildPremiumUpdate premiumUpdate = new RI_QuickCreateController.ChildPremiumUpdate();
        premiumUpdate.id = 'testId';
        premiumUpdate.premiumAmount = 3000;

        System.assertEquals('testId', premiumUpdate.id, 'id should match');
        System.assertEquals(3000, premiumUpdate.premiumAmount, 'premiumAmount should match');
    }

    @IsTest
    static void testGetRecentAccountsDefaultLimit() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            // Touch accounts so RecentlyViewed has something to return (best-effort;
            // RecentlyViewed is virtual and may not populate in tests — the method
            // must still return a valid empty list).
            List<Account> seeded = [SELECT Id FROM Account];
            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.getRecentAccounts(null);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Null limit should default to 5 and never return null');
            System.assert(results.size() <= 5, 'Default should cap at 5 results');
        }
    }

    @IsTest
    static void testGetRecentAccountsExplicitLimit() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> results = RI_QuickCreateController.getRecentAccounts(3);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should never return null');
            System.assert(results.size() <= 3, 'Explicit limit should be honored');
        }
    }

    @IsTest
    static void testGetRecentAccountsZeroOrNegativeLimit() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Test.startTest();
            List<RI_QuickCreateController.AccountWrapper> zeroResults = RI_QuickCreateController.getRecentAccounts(0);
            List<RI_QuickCreateController.AccountWrapper> negativeResults = RI_QuickCreateController.getRecentAccounts(
                -10
            );
            Test.stopTest();

            System.assert(zeroResults.size() <= 5, 'Zero limit should fall back to default of 5');
            System.assert(negativeResults.size() <= 5, 'Negative limit should fall back to default of 5');
        }
    }
}
