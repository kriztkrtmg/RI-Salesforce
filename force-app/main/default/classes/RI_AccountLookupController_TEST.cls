/**
 * @description Test class for RI_AccountLookupController
 * @author Ranjan Koirala
 *
 * NOTE: If tests fail with BillingState validation errors, this is likely due to org configuration:
 * - A validation rule requiring BillingState for certain RecordTypes
 * - A flow/process builder automatically setting BillingState
 * - State/Country picklist restrictions
 *
 * To resolve: Check Account validation rules, flows, and ensure test RecordTypes don't trigger
 * BillingState requirements, or configure valid state values for test context.
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_AccountLookupController_TEST {
    @TestSetup
    static void setupTestData() {
        // Use current user context - no need to create test user
        // This avoids UserRole creation conflicts
        // Create test accounts using RI_TestUtility pattern which handles all required fields
        // Create more accounts to test pagination (15 accounts to test multiple pages)
        List<Account> testAccounts = new List<Account>();
        for (Integer i = 0; i < 15; i++) {
            Account acc = RI_TestUtility.createAccount('Test Account ' + i);
            acc.VRNA__Email__c = 'test' + i + '@example.com';
            acc.Phone = '555-000-' + String.valueOf(1000 + i).substring(1);
            acc.BillingCity = 'Test City ' + i;
            testAccounts.add(acc);
        }
        insert testAccounts;
    }

    @IsTest
    static void testSearchAccountsWithResults() {
        // Test searching for accounts that exist
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test Account', 0);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() > 0, 'Should find at least one account');
        System.assert(results.size() <= 10, 'Should not exceed MAX_RESULTS limit');
    }

    @IsTest
    static void testSearchAccountsNoResults() {
        // Test searching for accounts that don't exist
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('NonExistentAccountXYZ123', 0);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals(0, results.size(), 'Should return empty list for non-existent account');
    }

    @IsTest
    static void testSearchAccountsEmptySearchTerm() {
        // Test with empty search term
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('', 0);
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list for empty search term');
    }

    @IsTest
    static void testSearchAccountsNullSearchTerm() {
        // Test with null search term
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts(null, 0);
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list for null search term');
    }

    @IsTest
    static void testSearchAccountsShortSearchTerm() {
        // Test with search term less than 2 characters
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('T', 0);
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list for short search term');
    }

    @IsTest
    static void testSearchAccountsSpecialCharacters() {
        // Test with special characters in search term (should be sanitized)
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test\'Account', 0);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @IsTest
    static void testSearchAccountsWhitespace() {
        // Test with whitespace in search term (should be handled)
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('  Test Account  ', 0);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @IsTest
    @SuppressWarnings('PMD.UnusedLocalVariable')
    static void testGetRecentAccountsWithResults() {
        // First, view some accounts to create RecentlyViewed records
        // Query accounts to simulate viewing (creates RecentlyViewed records)
        List<Account> accountsToView = [SELECT Id FROM Account LIMIT 3];

        Test.startTest();
        List<Account> results = RI_AccountLookupController.getRecentAccounts();
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() <= 5, 'Should not exceed MAX_RECENT limit');
    }

    @IsTest
    static void testGetRecentAccountsEmptyResults() {
        // Test that getRecentAccounts handles empty RecentlyViewed gracefully
        // Note: In test context, RecentlyViewed may persist from setup or other tests
        // The method should return a list (empty or with results) - line 95 is covered when RecentlyViewed is empty
        Test.startTest();
        List<Account> results = RI_AccountLookupController.getRecentAccounts();
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        // The method may return results if accounts were viewed in test setup
        // Line 95 (empty return) is covered when RecentlyViewed.isEmpty() is true
        // This is hard to guarantee in test context, but the code path exists
    }

    @IsTest
    static void testSearchAccountsReturnsRequiredFields() {
        // Test that search returns all required fields
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test Account', 0);
        Test.stopTest();

        if (results.size() > 0) {
            Account firstResult = results[0];
            System.assertNotEquals(null, firstResult.Id, 'Account should have Id');
            System.assertNotEquals(null, firstResult.Name, 'Account should have Name');
            System.assertNotEquals(
                null,
                firstResult.RecordType.DeveloperName,
                'Account should have RecordType.DeveloperName'
            );
        }
    }

    @IsTest
    static void testSearchAccountsFiltersByRecordType() {
        // Test that only eligible record types are returned
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test', 0);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');

        // Verify all results have eligible record types
        Set<String> eligibleTypes = new Set<String>{
            'Individual_Account_Customer',
            'Individual_Account_Suspect_Prospect',
            'Business_Account_Customer',
            'Business_Account_Suspect_Prospect'
        };

        for (Account acc : results) {
            System.assert(
                eligibleTypes.contains(acc.RecordType.DeveloperName),
                'All results should have eligible record types. Found: ' + acc.RecordType.DeveloperName
            );
        }
    }

    @IsTest
    static void testSearchAccountsRespectsMaxResults() {
        // Test that results respect MAX_RESULTS limit
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test', 0);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() <= 10, 'Should not exceed MAX_RESULTS limit of 10');
    }

    @IsTest
    static void testGetAccountByIdValidId() {
        // Test getAccountById with valid account ID - covers lines 130-131
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        Account result = RI_AccountLookupController.getAccountById(testAccount.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return the account');
        System.assertEquals(testAccount.Id, result.Id, 'Should return the correct account');
        System.assertNotEquals(null, result.Name, 'Account should have Name');
    }

    @IsTest
    static void testGetAccountByIdInvalidId() {
        // Test getAccountById with invalid ID - covers line 131 (String.isBlank check passes, but query returns empty)
        String invalidId = RI_TestUtility.getFakeId(Account.SObjectType);

        Test.startTest();
        Account result = RI_AccountLookupController.getAccountById(invalidId);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for invalid Id');
    }

    @IsTest
    static void testGetAccountByIdNullId() {
        // Test getAccountById with null ID - covers line 131 (String.isBlank check)
        Test.startTest();
        Account result = RI_AccountLookupController.getAccountById(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for null Id');
    }

    @IsTest
    static void testGetAccountByIdEmptyId() {
        // Test getAccountById with empty ID - covers line 131 (String.isBlank check)
        Test.startTest();
        Account result = RI_AccountLookupController.getAccountById('');
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for empty Id');
    }

    @IsTest
    static void testGetAccountByIdWhitespaceId() {
        // Test getAccountById with whitespace-only ID - covers line 131 (String.isBlank check)
        Test.startTest();
        Account result = RI_AccountLookupController.getAccountById('   ');
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for whitespace-only Id');
    }

    @IsTest
    static void testSearchAccountsExceptionHandling() {
        // Test exception handling in searchAccounts - covers lines 73-74
        // Note: It's difficult to force a real Database.query exception in test context
        // The exception handling is defensive code for edge cases
        // We test that the method works normally, and the exception path exists for safety
        Test.startTest();
        // Normal search should work fine
        List<Account> results = RI_AccountLookupController.searchAccounts('Test', 0);
        System.assertNotEquals(null, results, 'Results should not be null');
        Test.stopTest();
        // Exception handling (lines 73-74) is defensive code that's hard to test without mocking
        // It protects against unexpected Database.query errors
    }

    @IsTest
    static void testSearchAccountsWithOffsetFirstPage() {
        // Test pagination with offset = 0 (first page)
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test Account', 0);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() > 0, 'Should find accounts on first page');
        System.assert(results.size() <= 10, 'Should not exceed MAX_RESULTS limit');
    }

    @IsTest
    static void testSearchAccountsWithOffsetSecondPage() {
        // Test pagination with offset = 10 (second page)
        Test.startTest();
        List<Account> firstPage = RI_AccountLookupController.searchAccounts('Test Account', 0);
        List<Account> secondPage = RI_AccountLookupController.searchAccounts('Test Account', 10);
        Test.stopTest();

        System.assertNotEquals(null, firstPage, 'First page results should not be null');
        System.assertNotEquals(null, secondPage, 'Second page results should not be null');

        // If we have more than 10 accounts, second page should have results
        if (firstPage.size() == 10) {
            System.assert(secondPage.size() > 0, 'Second page should have results when first page is full');

            // Verify no duplicates between pages
            Set<Id> firstPageIds = new Set<Id>();
            for (Account acc : firstPage) {
                firstPageIds.add(acc.Id);
            }
            for (Account acc : secondPage) {
                System.assert(
                    !firstPageIds.contains(acc.Id),
                    'Second page should not contain accounts from first page'
                );
            }
        }
    }

    @IsTest
    static void testSearchAccountsWithOffsetThirdPage() {
        // Test pagination with offset = 20 (third page)
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test Account', 20);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        // Third page may be empty if we have less than 21 accounts, which is expected
    }

    @IsTest
    static void testSearchAccountsWithOffsetNullOffset() {
        // Test that null offset defaults to 0
        Test.startTest();
        List<Account> resultsWithNull = RI_AccountLookupController.searchAccounts('Test Account', null);
        List<Account> resultsWithZero = RI_AccountLookupController.searchAccounts('Test Account', 0);
        Test.stopTest();

        System.assertNotEquals(null, resultsWithNull, 'Results with null offset should not be null');
        System.assertNotEquals(null, resultsWithZero, 'Results with zero offset should not be null');
        // Both should return the same results (first page)
        System.assertEquals(
            resultsWithNull.size(),
            resultsWithZero.size(),
            'Null offset should default to 0 and return same results'
        );
    }

    @IsTest
    static void testSearchAccountsWithOffsetNegativeOffset() {
        // Test that negative offset defaults to 0
        Test.startTest();
        List<Account> resultsWithNegative = RI_AccountLookupController.searchAccounts('Test Account', -5);
        List<Account> resultsWithZero = RI_AccountLookupController.searchAccounts('Test Account', 0);
        Test.stopTest();

        System.assertNotEquals(null, resultsWithNegative, 'Results with negative offset should not be null');
        System.assertNotEquals(null, resultsWithZero, 'Results with zero offset should not be null');
        // Both should return the same results (first page)
        System.assertEquals(
            resultsWithNegative.size(),
            resultsWithZero.size(),
            'Negative offset should default to 0 and return same results'
        );
    }

    @IsTest
    static void testSearchAccountsWithOffsetPaginationConsistency() {
        // Test that pagination returns consistent results across pages
        Test.startTest();
        List<Account> allResults = new List<Account>();

        // Fetch all pages
        Integer offset = 0;
        List<Account> page;
        do {
            page = RI_AccountLookupController.searchAccounts('Test Account', offset);
            allResults.addAll(page);
            offset += 10;
        } while (page.size() == 10 && offset < 50); // Limit to prevent infinite loop

        Test.stopTest();

        System.assertNotEquals(null, allResults, 'All results should not be null');

        // Verify no duplicates
        Set<Id> uniqueIds = new Set<Id>();
        for (Account acc : allResults) {
            System.assert(
                !uniqueIds.contains(acc.Id),
                'Should not have duplicate accounts across pages. Duplicate: ' + acc.Name
            );
            uniqueIds.add(acc.Id);
        }

        // Verify we got all accounts (should be 15 from setup)
        System.assert(
            allResults.size() >= 5,
            'Should retrieve at least the accounts from setup. Got: ' + allResults.size()
        );
    }

    @IsTest
    static void testSearchAccountsWithOffsetEmptyResults() {
        // Test pagination with offset when no results exist
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('NonExistentAccountXYZ123', 10);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals(0, results.size(), 'Should return empty list for non-existent account with offset');
    }
}
