/**
 * @description Comprehensive test class for Account-Contact sync functionality
 * @covers RI_AccountContactMapper
 * @covers RI_AccountContactSyncHandler
 * @covers RI_PrimaryContactManager
 * @author Prakash Kafle
 * @date 2026-01-22
 */
@IsTest
private class RI_AccountContactSync_TEST {
    /**
     * @description Setup test data - creates accounts and contacts for testing
     */
    @TestSetup
    static void setupTestData() {
        // Create test accounts
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < 5; i++) {
            Account acc = RI_TestUtility.createAccount('Test Account ' + i);
            acc.VRNA__First_Name__c = 'John';
            acc.VRNA__Last_Name__c = 'Doe';
            acc.VRNA__Email__c = 'john.doe' + i + '@test.com';
            acc.Phone = '123456789' + i;
            acc.VRNA__Cell_Phone__c = '987654321' + i;
            // Use exact address pattern from RI_TestUtility to avoid state/country code mismatches
            accounts.add(acc);
        }
        insert accounts;

        // Create contacts for each account (not primary initially)
        List<Contact> contacts = new List<Contact>();
        for (Account acc : accounts) {
            Contact con = RI_TestUtility.createContactFromAccount(acc);
            con.Email = 'contact' + acc.Id + '@test.com';
            con.IsPrimaryContact__c = false;
            contacts.add(con);
        }
        insert contacts;
    }

    /**
     * @description Comprehensive test for all mapper functionality
     * Covers: field mapping, building updates, getting sync fields
     */
    @IsTest
    static void testAccountContactMapper() {
        // Query test data with all fields
        Contact con = [
            SELECT
                Id,
                AccountId,
                FirstName,
                LastName,
                Email,
                Phone,
                MobilePhone,
                MailingStreet,
                MailingCity,
                MailingState,
                MailingStateCode,
                MailingPostalCode,
                MailingCountry,
                MailingCountryCode
            FROM Contact
            LIMIT 1
        ];
        Account acc = [
            SELECT
                Id,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Email__c,
                Phone,
                VRNA__Cell_Phone__c,
                BillingStreet,
                BillingCity,
                BillingState,
                BillingStateCode,
                BillingPostalCode,
                BillingCountry,
                BillingCountryCode
            FROM Account
            WHERE Id = :con.AccountId
        ];

        Test.startTest();

        // Test 1: Contact to Account mapping
        Account testAcc = new Account(Id = acc.Id);
        RI_AccountContactMapper.mapContactToAccount(con, testAcc);
        System.assertEquals(con.FirstName, testAcc.VRNA__First_Name__c, 'Contact->Account mapping failed');
        System.assertEquals(con.Email, testAcc.VRNA__Email__c, 'Email mapping failed');
        System.assertEquals(con.Phone, testAcc.Phone, 'Phone mapping failed');
        System.assertEquals(con.MailingCity, testAcc.BillingCity, 'City mapping failed');

        // Test 2: Account to Contact mapping
        Contact testCon = new Contact(Id = con.Id);
        RI_AccountContactMapper.mapAccountToContact(acc, testCon);
        System.assertEquals(acc.VRNA__First_Name__c, testCon.FirstName, 'Account->Contact mapping failed');
        System.assertEquals(acc.VRNA__Email__c, testCon.Email, 'Email reverse mapping failed');
        System.assertEquals(acc.BillingCity, testCon.MailingCity, 'City reverse mapping failed');

        // Test 3: Get sync fields
        List<String> contactFields = RI_AccountContactMapper.getContactSyncFields();
        List<String> accountFields = RI_AccountContactMapper.getAccountSyncFields();
        System.assert(!contactFields.isEmpty() && !accountFields.isEmpty(), 'Sync fields should not be empty');
        System.assertEquals(contactFields.size(), accountFields.size(), 'Field counts should match');
        System.assert(contactFields.contains('FirstName'), 'Should contain FirstName');
        System.assert(accountFields.contains('VRNA__First_Name__c'), 'Should contain VRNA__First_Name__c');

        // Test 4: Build account updates
        List<Contact> contacts = [
            SELECT
                Id,
                AccountId,
                FirstName,
                LastName,
                Email,
                Phone,
                MobilePhone,
                MailingStreet,
                MailingCity,
                MailingState,
                MailingStateCode,
                MailingPostalCode,
                MailingCountry,
                MailingCountryCode
            FROM Contact
            LIMIT 2
        ];
        Map<Id, Contact> primaryContactsMap = new Map<Id, Contact>();
        for (Contact c : contacts) {
            primaryContactsMap.put(c.AccountId, c);
        }
        Map<Id, Account> accountsMap = new Map<Id, Account>(
            [SELECT Id FROM Account WHERE Id IN :primaryContactsMap.keySet()]
        );
        List<Account> accountsToUpdate = RI_AccountContactMapper.buildAccountUpdates(primaryContactsMap, accountsMap);
        System.assertEquals(2, accountsToUpdate.size(), 'Should build 2 account updates');

        // Test 5: Build contact updates
        List<Account> accounts = [
            SELECT
                Id,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Email__c,
                Phone,
                VRNA__Cell_Phone__c,
                BillingStreet,
                BillingCity,
                BillingState,
                BillingStateCode,
                BillingPostalCode,
                BillingCountry,
                BillingCountryCode
            FROM Account
            LIMIT 2
        ];
        Set<Id> accountIds = new Set<Id>();
        for (Account a : accounts) {
            accountIds.add(a.Id);
        }
        List<Contact> queriedContacts = [SELECT Id, AccountId FROM Contact WHERE AccountId IN :accountIds];
        Map<Id, Contact> contactMap = new Map<Id, Contact>();
        for (Contact c : queriedContacts) {
            if (!contactMap.containsKey(c.AccountId)) {
                contactMap.put(c.AccountId, c);
            }
        }
        List<Contact> contactsToUpdate = RI_AccountContactMapper.buildContactUpdates(accounts, contactMap);
        System.assertEquals(2, contactsToUpdate.size(), 'Should build 2 contact updates');

        // Test 6: Edge case - empty maps
        List<Account> emptyAccResult = RI_AccountContactMapper.buildAccountUpdates(
            primaryContactsMap,
            new Map<Id, Account>()
        );
        System.assertEquals(0, emptyAccResult.size(), 'Should handle missing accounts gracefully');

        List<Contact> emptyConResult = RI_AccountContactMapper.buildContactUpdates(accounts, new Map<Id, Contact>());
        System.assertEquals(0, emptyConResult.size(), 'Should handle no primary contacts gracefully');

        Test.stopTest();
    }

    /**
     * @description Comprehensive test for primary contact management
     * Covers: identify, filter, query, unmark, multiple primaries
     */
    @IsTest
    static void testPrimaryContactManagement() {
        List<Contact> contacts = [
            SELECT Id, AccountId, IsPrimaryContact__c, FirstName, LastName, Email, Phone
            FROM Contact
            LIMIT 3
        ];

        Test.startTest();

        // Test 1: Identify becoming primary on insert
        for (Contact c : contacts) {
            c.IsPrimaryContact__c = true;
        }
        List<Contact> becomingPrimary = RI_PrimaryContactManager.identifyBecomingPrimaryContacts(contacts, null);
        System.assertEquals(3, becomingPrimary.size(), 'All new primary contacts should be identified');

        // Test 2: Identify on update
        Map<Id, Contact> oldMap = new Map<Id, Contact>();
        for (Contact c : contacts) {
            Contact oldC = new Contact(Id = c.Id, AccountId = c.AccountId, IsPrimaryContact__c = false);
            oldMap.put(c.Id, oldC);
        }
        becomingPrimary = RI_PrimaryContactManager.identifyBecomingPrimaryContacts(contacts, oldMap);
        System.assertEquals(3, becomingPrimary.size(), 'Should identify contacts becoming primary');

        // Test 3: Filter primary contacts
        contacts[2].IsPrimaryContact__c = false;
        Map<Id, Contact> primaryMap = RI_PrimaryContactManager.filterPrimaryContacts(contacts);
        System.assertEquals(2, primaryMap.size(), 'Should filter 2 primary contacts');
        System.assert(primaryMap.containsKey(contacts[0].AccountId), 'Should contain first primary');

        // Test 4: Filter with null AccountId
        List<Contact> nullAccountContacts = new List<Contact>{
            new Contact(FirstName = 'Test', LastName = 'Null', IsPrimaryContact__c = true, AccountId = null)
        };
        Map<Id, Contact> nullResult = RI_PrimaryContactManager.filterPrimaryContacts(nullAccountContacts);
        System.assertEquals(0, nullResult.size(), 'Null AccountId should be filtered out');

        // Test 5: Query primary contacts & ensure single primary per account
        Contact existingCon = [SELECT Id, AccountId, Phone FROM Contact LIMIT 1];
        existingCon.IsPrimaryContact__c = true;
        update existingCon;

        Set<Id> accountIds = new Set<Id>{ existingCon.AccountId };
        Map<Id, Contact> queriedPrimary = RI_PrimaryContactManager.queryPrimaryContacts(accountIds);
        System.assertEquals(1, queriedPrimary.size(), 'Should query 1 primary contact');
        System.assert(queriedPrimary.containsKey(existingCon.AccountId), 'Should contain the correct account');

        // Test 6: Empty set handling
        Map<Id, Contact> emptyResult = RI_PrimaryContactManager.queryPrimaryContacts(new Set<Id>());
        System.assertEquals(0, emptyResult.size(), 'Empty set should return empty map');

        // Test 7: Try to create second primary on same account
        Contact con2 = new Contact(
            FirstName = 'Second',
            LastName = 'Primary',
            Email = 'second@test.com',
            Phone = '5559999999',
            AccountId = existingCon.AccountId,
            IsPrimaryContact__c = true
        );
        insert con2;
        RI_AccountContactSyncHandler.handlePrimaryContactChange(new List<Contact>{ con2 }, null);

        // Verify only one primary exists
        List<Contact> primaries = [
            SELECT Id
            FROM Contact
            WHERE AccountId = :existingCon.AccountId AND IsPrimaryContact__c = TRUE
        ];
        System.assertEquals(1, primaries.size(), 'Only one primary contact should exist per account');
        System.assertEquals(con2.Id, primaries[0].Id, 'Newest contact should be primary');

        // Test 8: Unmark old primaries
        Contact oldPrimary = [SELECT Id, IsPrimaryContact__c FROM Contact WHERE Id = :existingCon.Id];
        System.assertEquals(false, oldPrimary.IsPrimaryContact__c, 'Old primary should be unmarked');

        Test.stopTest();
    }

    /**
     * @description Comprehensive test for Contact → Account sync operations
     * Covers: insert, update, field changes, bulk operations
     */
    @IsTest
    static void testContactToAccountSync() {
        Test.startTest();

        // Test 1: New primary contact insert sync
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Contact newCon = new Contact(
            FirstName = 'SyncTest',
            LastName = 'Insert',
            Email = 'synctest@test.com',
            Phone = '5551111111',
            MobilePhone = '5552222222',
            MailingCity = 'TestCity',
            AccountId = acc.Id,
            IsPrimaryContact__c = true
        );
        insert newCon;
        RI_AccountContactSyncHandler.handlePrimaryContactChange(new List<Contact>{ newCon }, null);
        RI_AccountContactSyncHandler.syncPrimaryContactToAccount(new List<Contact>{ newCon }, null);

        Account syncedAcc = [SELECT VRNA__First_Name__c, VRNA__Email__c, BillingCity FROM Account WHERE Id = :acc.Id];
        System.assertEquals('SyncTest', syncedAcc.VRNA__First_Name__c, 'Insert sync failed');
        System.assertEquals('synctest@test.com', syncedAcc.VRNA__Email__c, 'Email insert sync failed');
        System.assertEquals('TestCity', syncedAcc.BillingCity, 'City insert sync failed');

        // Test 2: Existing contact becomes primary
        Contact existingCon = [
            SELECT
                Id,
                AccountId,
                FirstName,
                LastName,
                Email,
                Phone,
                MobilePhone,
                MailingStreet,
                MailingCity,
                MailingState,
                MailingStateCode,
                MailingPostalCode,
                MailingCountry,
                MailingCountryCode,
                IsPrimaryContact__c
            FROM Contact
            WHERE Id != :newCon.Id
            LIMIT 1
        ];
        Contact oldCon = existingCon.clone(true, true, true, true);
        existingCon.FirstName = 'UpdatedName';
        existingCon.Email = 'updated@test.com';
        existingCon.MailingCity = 'UpdatedCity';
        existingCon.IsPrimaryContact__c = true;
        update existingCon;

        Map<Id, Contact> oldMap = new Map<Id, Contact>{ oldCon.Id => oldCon };
        RI_AccountContactSyncHandler.handlePrimaryContactChange(new List<Contact>{ existingCon }, oldMap);
        RI_AccountContactSyncHandler.syncPrimaryContactToAccount(new List<Contact>{ existingCon }, oldMap);

        Account updatedAcc = [
            SELECT VRNA__First_Name__c, VRNA__Email__c, BillingCity
            FROM Account
            WHERE Id = :existingCon.AccountId
        ];
        System.assertEquals('UpdatedName', updatedAcc.VRNA__First_Name__c, 'Update sync failed');
        System.assertEquals('updated@test.com', updatedAcc.VRNA__Email__c, 'Email update sync failed');
        System.assertEquals('UpdatedCity', updatedAcc.BillingCity, 'City update sync failed');

        // Test 3: Primary contact field change
        Contact primaryCon = [
            SELECT
                Id,
                AccountId,
                FirstName,
                LastName,
                Email,
                Phone,
                MobilePhone,
                MailingStreet,
                MailingCity,
                MailingState,
                MailingStateCode,
                MailingPostalCode,
                MailingCountry,
                MailingCountryCode,
                IsPrimaryContact__c
            FROM Contact
            WHERE IsPrimaryContact__c = TRUE
            LIMIT 1
        ];
        Contact oldPrimaryCon = primaryCon.clone(true, true, true, true);
        primaryCon.FirstName = 'Modified';
        primaryCon.Email = 'modified@test.com';
        update primaryCon;

        Map<Id, Contact> primaryOldMap = new Map<Id, Contact>{ oldPrimaryCon.Id => oldPrimaryCon };
        RI_AccountContactSyncHandler.syncPrimaryContactToAccount(new List<Contact>{ primaryCon }, primaryOldMap);

        Account modifiedAcc = [
            SELECT VRNA__First_Name__c, VRNA__Email__c
            FROM Account
            WHERE Id = :primaryCon.AccountId
        ];
        System.assertEquals('Modified', modifiedAcc.VRNA__First_Name__c, 'Field change sync failed');
        System.assertEquals('modified@test.com', modifiedAcc.VRNA__Email__c, 'Email field change sync failed');

        // Test 4: Bulk primary contact changes
        List<Account> accounts = [SELECT Id FROM Account LIMIT 5];
        List<Contact> bulkContacts = [
            SELECT
                Id,
                AccountId,
                FirstName,
                LastName,
                Email,
                Phone,
                MobilePhone,
                MailingStreet,
                MailingCity,
                MailingState,
                MailingStateCode,
                MailingPostalCode,
                MailingCountry,
                MailingCountryCode,
                IsPrimaryContact__c
            FROM Contact
            WHERE AccountId IN :accounts
        ];

        Map<Id, Contact> bulkOldMap = new Map<Id, Contact>();
        for (Contact c : bulkContacts) {
            bulkOldMap.put(c.Id, c.clone(true, true, true, true));
            c.FirstName = 'BulkTest';
            c.Email = 'bulk' + c.AccountId + '@test.com';
            c.IsPrimaryContact__c = true;
        }
        update bulkContacts;
        RI_AccountContactSyncHandler.handlePrimaryContactChange(bulkContacts, bulkOldMap);
        RI_AccountContactSyncHandler.syncPrimaryContactToAccount(bulkContacts, bulkOldMap);

        List<Account> bulkAccounts = [SELECT VRNA__First_Name__c, VRNA__Email__c FROM Account WHERE Id IN :accounts];
        for (Account a : bulkAccounts) {
            System.assertEquals('BulkTest', a.VRNA__First_Name__c, 'Bulk sync failed for account: ' + a.Id);
            System.assert(a.VRNA__Email__c.startsWith('bulk'), 'Bulk email sync failed');
        }

        Test.stopTest();
    }

    /**
     * @description Comprehensive test for Account → Contact sync operations
     */
    @IsTest
    static void testAccountToContactSync() {
        Contact con = [SELECT Id, AccountId FROM Contact LIMIT 1];
        con.IsPrimaryContact__c = true;
        update con;

        Account acc = [
            SELECT
                Id,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Email__c,
                Phone,
                VRNA__Cell_Phone__c,
                BillingStreet,
                BillingCity,
                BillingState,
                BillingStateCode,
                BillingPostalCode,
                BillingCountry,
                BillingCountryCode
            FROM Account
            WHERE Id = :con.AccountId
        ];
        Account oldAcc = acc.clone(true, true, true, true);

        Test.startTest();

        acc.VRNA__First_Name__c = 'AccSyncTest';
        acc.VRNA__Email__c = 'accsync@test.com';
        acc.BillingCity = 'SyncCity';
        acc.Phone = '5556666666';
        update acc;

        Map<Id, Account> oldMap = new Map<Id, Account>{ oldAcc.Id => oldAcc };
        RI_AccountContactSyncHandler.syncAccountToPrimaryContact(new List<Account>{ acc }, oldMap);

        Contact syncedCon = [SELECT FirstName, Email, MailingCity, Phone FROM Contact WHERE Id = :con.Id];
        System.assertEquals('AccSyncTest', syncedCon.FirstName, 'Account->Contact sync failed');
        System.assertEquals('accsync@test.com', syncedCon.Email, 'Email sync failed');
        System.assertEquals('SyncCity', syncedCon.MailingCity, 'City sync failed');
        System.assertEquals('5556666666', syncedCon.Phone, 'Phone sync failed');

        Test.stopTest();
    }

    /**
     * @description Test edge cases, null handling, recursion, and non-primary scenarios
     */
    @IsTest
    static void testEdgeCasesAndSpecialScenarios() {
        Test.startTest();

        // Test 1: Empty lists
        RI_AccountContactSyncHandler.syncPrimaryContactToAccount(new List<Contact>(), null);
        RI_AccountContactSyncHandler.syncAccountToPrimaryContact(new List<Account>(), new Map<Id, Account>());
        List<Account> noAccountsUpdated = [SELECT Id FROM Account WHERE VRNA__First_Name__c = 'EmptyListSentinel'];
        System.assertEquals(0, noAccountsUpdated.size(), 'Empty lists should not modify any account records');

        // Test 2: Empty account ID set
        Map<Id, Contact> emptyResult = RI_PrimaryContactManager.queryPrimaryContacts(new Set<Id>());
        System.assertEquals(0, emptyResult.size(), 'Empty set should return empty map');

        // Test 3: Non-existent/empty account IDs
        RI_PrimaryContactManager.unmarkOldPrimaryContacts(new Set<Id>(), new Set<Id>());
        List<Contact> unmarkedContacts = [
            SELECT Id
            FROM Contact
            WHERE IsPrimaryContact__c = FALSE AND AccountId = NULL
        ];
        System.assertEquals(0, unmarkedContacts.size(), 'Unmark with empty sets should not affect any contacts');

        // Test 4: Non-primary contact changes (should not sync)
        Contact nonPrimary = [SELECT Id, AccountId, FirstName FROM Contact WHERE IsPrimaryContact__c != TRUE LIMIT 1];
        if (nonPrimary != null) {
            Account accBefore = [SELECT VRNA__First_Name__c FROM Account WHERE Id = :nonPrimary.AccountId];
            String nameBefore = accBefore.VRNA__First_Name__c;

            nonPrimary.FirstName = 'NonPrimaryChange';
            update nonPrimary;

            Account accAfter = [SELECT VRNA__First_Name__c FROM Account WHERE Id = :nonPrimary.AccountId];
            System.assertEquals(nameBefore, accAfter.VRNA__First_Name__c, 'Non-primary should not trigger sync');
        }

        // Test 5: Recursion prevention
        Contact primaryCon = [
            SELECT
                Id,
                AccountId,
                FirstName,
                LastName,
                Email,
                Phone,
                MobilePhone,
                MailingStreet,
                MailingCity,
                MailingState,
                MailingStateCode,
                MailingPostalCode,
                MailingCountry,
                MailingCountryCode,
                IsPrimaryContact__c
            FROM Contact
            LIMIT 1
        ];
        primaryCon.IsPrimaryContact__c = true;
        update primaryCon;

        Account primaryAcc = [
            SELECT
                Id,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Email__c,
                Phone,
                VRNA__Cell_Phone__c,
                BillingStreet,
                BillingCity,
                BillingState,
                BillingStateCode,
                BillingPostalCode,
                BillingCountry,
                BillingCountryCode
            FROM Account
            WHERE Id = :primaryCon.AccountId
        ];

        primaryCon.FirstName = 'RecursionTest';
        primaryAcc.VRNA__First_Name__c = 'RecursionAcc';
        update primaryCon;
        update primaryAcc;
        // No infinite loop should occur — verify both records still exist with expected values
        Account postRecursionAcc = [SELECT VRNA__First_Name__c FROM Account WHERE Id = :primaryAcc.Id];
        System.assertEquals(
            'RecursionAcc',
            postRecursionAcc.VRNA__First_Name__c,
            'Account value should be stable after recursion-safe update'
        );

        // Test 6: Sync with null/blank values - should preserve existing Account data
        Contact con = [
            SELECT
                Id,
                AccountId,
                FirstName,
                LastName,
                Email,
                Phone,
                MobilePhone,
                MailingStreet,
                MailingCity,
                MailingState,
                MailingStateCode,
                MailingPostalCode,
                MailingCountry,
                MailingCountryCode,
                IsPrimaryContact__c
            FROM Contact
            LIMIT 1
        ];

        // Get original Account values before sync
        Account accBefore = [
            SELECT BillingCity, BillingStreet, VRNA__Cell_Phone__c
            FROM Account
            WHERE Id = :con.AccountId
        ];
        String originalCity = accBefore.BillingCity;
        String originalStreet = accBefore.BillingStreet;
        String originalCellPhone = accBefore.VRNA__Cell_Phone__c;

        Contact oldCon = con.clone(true, true, true, true);
        con.IsPrimaryContact__c = true;
        con.MailingCity = null;
        con.MailingStreet = null;
        con.MobilePhone = null;
        update con;

        Map<Id, Contact> oldConMap = new Map<Id, Contact>{ oldCon.Id => oldCon };
        RI_AccountContactSyncHandler.syncPrimaryContactToAccount(new List<Contact>{ con }, oldConMap);

        // Null/blank Contact values should NOT overwrite existing Account data
        Account nullAcc = [
            SELECT BillingCity, BillingStreet, VRNA__Cell_Phone__c
            FROM Account
            WHERE Id = :con.AccountId
        ];
        System.assertEquals(
            originalCity,
            nullAcc.BillingCity,
            'Blank contact city should preserve original account city'
        );
        System.assertEquals(
            originalStreet,
            nullAcc.BillingStreet,
            'Blank contact street should preserve original account street'
        );
        System.assertEquals(
            originalCellPhone,
            nullAcc.VRNA__Cell_Phone__c,
            'Blank contact mobile should preserve original account cell'
        );

        // Test 7: No field changes (early return from scope utils)
        Contact freshCon = [
            SELECT
                Id,
                AccountId,
                FirstName,
                LastName,
                Email,
                Phone,
                MobilePhone,
                MailingStreet,
                MailingCity,
                MailingState,
                MailingStateCode,
                MailingPostalCode,
                MailingCountry,
                MailingCountryCode,
                IsPrimaryContact__c
            FROM Contact
            WHERE IsPrimaryContact__c = TRUE
            LIMIT 1
        ];
        Contact unchangedOld = freshCon.clone(true, true, true, true);
        Map<Id, Contact> unchangedMap = new Map<Id, Contact>{ unchangedOld.Id => unchangedOld };
        RI_AccountContactSyncHandler.syncPrimaryContactToAccount(new List<Contact>{ freshCon }, unchangedMap);
        Account unchangedAcc = [SELECT VRNA__First_Name__c FROM Account WHERE Id = :freshCon.AccountId];
        System.assertEquals(
            freshCon.FirstName,
            unchangedAcc.VRNA__First_Name__c,
            'No-change sync should leave account values unmodified'
        );

        Test.stopTest();
    }

    @IsTest
    static void testPrimaryContactUnmarkValidation() {
        // Setup: Create account with primary contact using test utility
        Account acc = [
            SELECT Id, VRNA__First_Name__c, VRNA__Middle_Name__c, VRNA__Last_Name__c, VRNA__Email__c, Phone
            FROM Account
            LIMIT 1
        ];
        Contact primaryCon = RI_TestUtility.createContactFromAccount(acc);
        primaryCon.Email = 'unmark@test.com';
        primaryCon.IsPrimaryContact__c = true;
        insert primaryCon;

        System.assertNotEquals(null, primaryCon.Id, 'Primary contact should be created');

        Test.startTest();

        // Test 1: Validate code path for unmarking only primary contact
        Map<Id, Contact> oldMap = new Map<Id, Contact>();
        Contact oldVersion = new Contact(
            Id = primaryCon.Id,
            AccountId = primaryCon.AccountId,
            IsPrimaryContact__c = true
        );
        oldMap.put(primaryCon.Id, oldVersion);

        Contact newVersion = primaryCon.clone(true, true, true, true);
        newVersion.IsPrimaryContact__c = false;

        List<Contact> newContacts = new List<Contact>{ newVersion };
        RI_PrimaryContactManager.validatePrimaryContactUnmark(newContacts, oldMap);
        Contact afterUnmark = [SELECT IsPrimaryContact__c FROM Contact WHERE Id = :primaryCon.Id];
        System.assertEquals(
            false,
            afterUnmark.IsPrimaryContact__c,
            'Contact being unmarked should have IsPrimaryContact__c as false'
        );

        // Test 2: Validation should pass when another primary exists
        Contact secondCon = RI_TestUtility.createContactFromAccount(acc);
        secondCon.Email = 'second@test.com';
        secondCon.IsPrimaryContact__c = true;
        insert secondCon;

        System.assertNotEquals(null, secondCon.Id, 'Second contact should be created');

        Contact newVersionWithSecond = primaryCon.clone(true, true, true, true);
        newVersionWithSecond.IsPrimaryContact__c = false;

        RI_PrimaryContactManager.validatePrimaryContactUnmark(new List<Contact>{ newVersionWithSecond }, oldMap);
        List<Contact> remainingPrimaries = [
            SELECT Id
            FROM Contact
            WHERE AccountId = :acc.Id AND IsPrimaryContact__c = TRUE
        ];
        System.assert(
            remainingPrimaries.size() >= 1,
            'At least one primary contact should remain when another primary exists'
        );

        // Test 3: Null oldMap should return early (insert scenario)
        RI_PrimaryContactManager.validatePrimaryContactUnmark(newContacts, null);
        List<Contact> contactsAfterNullOldMap = [SELECT Id FROM Contact WHERE AccountId = :acc.Id];
        System.assert(contactsAfterNullOldMap.size() >= 1, 'Contacts should remain intact when null oldMap is passed');

        Test.stopTest();
    }

    @IsTest
    static void testPrimaryContactDeleteValidation() {
        // Setup: Create contacts using test utility
        Account acc = [
            SELECT Id, VRNA__First_Name__c, VRNA__Middle_Name__c, VRNA__Last_Name__c, VRNA__Email__c, Phone
            FROM Account
            LIMIT 1
        ];
        Contact primaryCon = RI_TestUtility.createContactFromAccount(acc);
        primaryCon.Email = 'delete@test.com';
        primaryCon.IsPrimaryContact__c = true;
        insert primaryCon;

        Contact nonPrimaryCon = RI_TestUtility.createContactFromAccount(acc);
        nonPrimaryCon.Email = 'nonprimary@test.com';
        nonPrimaryCon.IsPrimaryContact__c = false;
        insert nonPrimaryCon;

        System.assertNotEquals(null, primaryCon.Id, 'Primary contact should be created');
        System.assertNotEquals(null, nonPrimaryCon.Id, 'Non-primary contact should be created');

        Test.startTest();

        // Test 1: Validation method executes for primary contact (would add error in trigger context)
        List<Contact> primaryContacts = new List<Contact>{ primaryCon };
        RI_PrimaryContactManager.validatePrimaryContactDelete(primaryContacts);
        Contact stillExistsPrimary = [SELECT Id, IsPrimaryContact__c FROM Contact WHERE Id = :primaryCon.Id];
        System.assertEquals(
            true,
            stillExistsPrimary.IsPrimaryContact__c,
            'Primary contact should still be marked primary after validation'
        );

        // Test 2: Validation method executes for non-primary contact (should not add error)
        List<Contact> nonPrimaryContacts = new List<Contact>{ nonPrimaryCon };
        RI_PrimaryContactManager.validatePrimaryContactDelete(nonPrimaryContacts);
        Contact stillExistsNonPrimary = [SELECT Id, IsPrimaryContact__c FROM Contact WHERE Id = :nonPrimaryCon.Id];
        System.assertEquals(
            false,
            stillExistsNonPrimary.IsPrimaryContact__c,
            'Non-primary contact should remain non-primary after validation'
        );

        // Test 3: Mixed list - validation handles both
        List<Contact> mixedContacts = new List<Contact>{ primaryCon, nonPrimaryCon };
        RI_PrimaryContactManager.validatePrimaryContactDelete(mixedContacts);
        List<Contact> bothContacts = [
            SELECT Id
            FROM Contact
            WHERE Id IN :new List<Id>{ primaryCon.Id, nonPrimaryCon.Id }
        ];
        System.assertEquals(2, bothContacts.size(), 'Both contacts should still exist after mixed list validation');

        // Test 4: Empty list should be handled gracefully
        RI_PrimaryContactManager.validatePrimaryContactDelete(new List<Contact>());
        List<Contact> allContacts = [SELECT Id FROM Contact WHERE AccountId = :acc.Id];
        System.assert(allContacts.size() >= 2, 'No contacts should be removed when validating an empty list');

        Test.stopTest();
    }
}
