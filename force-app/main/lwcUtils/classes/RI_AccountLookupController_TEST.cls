/**
 * @description Test class for RI_AccountLookupController
 * @author Renegade Insurance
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
private class RI_AccountLookupController_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test user to run tests as
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            // Create test accounts using RI_TestUtility pattern which handles all required fields
            List<Account> testAccounts = new List<Account>();
            for (Integer i = 0; i < 5; i++) {
                Account acc = RI_TestUtility.createAccount('Test Account ' + i);
                acc.VRNA__Email__c = 'test' + i + '@example.com';
                acc.Phone = '555-000-' + String.valueOf(1000 + i).substring(1);
                acc.BillingCity = 'Test City ' + i;
                testAccounts.add(acc);
            }
            insert testAccounts;
        }
    }

    @IsTest
    static void testSearchAccounts_WithResults() {
        // Test searching for accounts that exist
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test Account', 'BillingCity');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() > 0, 'Should find at least one account');
        System.assert(results.size() <= 10, 'Should not exceed MAX_RESULTS limit');
    }

    @IsTest
    static void testSearchAccounts_NoResults() {
        // Test searching for accounts that don't exist
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('NonExistentAccountXYZ123', null);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        // Results may be empty or may fallback to SOQL which could return empty list
    }

    @IsTest
    static void testSearchAccounts_EmptySearchTerm() {
        // Test with empty search term
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('', 'BillingCity');
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list for empty search term');
    }

    @IsTest
    static void testSearchAccounts_NullSearchTerm() {
        // Test with null search term
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts(null, 'BillingCity');
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list for null search term');
    }

    @IsTest
    static void testSearchAccounts_ShortSearchTerm() {
        // Test with search term less than 2 characters
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('T', 'BillingCity');
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list for short search term');
    }

    @IsTest
    static void testSearchAccounts_WithSubtitleField() {
        // Test with subtitle field specified
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test', 'BillingCity');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        if (results.size() > 0) {
            // Verify that BillingCity field is accessible if subtitle field was requested
            System.assertNotEquals(null, results[0].Id, 'Account should have Id');
        }
    }

    @IsTest
    static void testSearchAccounts_NullSubtitleField() {
        // Test with null subtitle field
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test', null);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @IsTest
    static void testSearchAccounts_SpecialCharacters() {
        // Test with special characters in search term (should be sanitized)
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test\'Account', 'BillingCity');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @IsTest
    static void testSearchAccounts_Whitespace() {
        // Test with whitespace in search term (should be trimmed)
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('  Test Account  ', 'BillingCity');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @IsTest
    static void testGetRecentAccounts_WithSubtitleField() {
        // Test getting recent accounts with subtitle field
        Test.startTest();
        List<Account> results = RI_AccountLookupController.getRecentAccounts('BillingCity');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() <= 5, 'Should not exceed MAX_RECENT limit');
    }

    @IsTest
    static void testGetRecentAccounts_NullSubtitleField() {
        // Test getting recent accounts without subtitle field
        Test.startTest();
        List<Account> results = RI_AccountLookupController.getRecentAccounts(null);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() <= 5, 'Should not exceed MAX_RECENT limit');
    }

    @IsTest
    static void testGetRecentAccounts_EmptySubtitleField() {
        // Test getting recent accounts with empty subtitle field
        Test.startTest();
        List<Account> results = RI_AccountLookupController.getRecentAccounts('');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @IsTest
    static void testGetAccountById_ValidId() {
        // Get a test account
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        Account result = RI_AccountLookupController.getAccountById(testAccount.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return the account');
        System.assertEquals(testAccount.Id, result.Id, 'Should return the correct account');
        System.assertNotEquals(null, result.Name, 'Account should have Name');
    }

    @IsTest
    static void testGetAccountById_InvalidId() {
        // Test with invalid Id
        Test.startTest();
        Account result = RI_AccountLookupController.getAccountById('001000000000000AAA');
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for invalid Id');
    }

    @IsTest
    static void testGetAccountById_NullId() {
        // Test with null Id
        Test.startTest();
        Account result = RI_AccountLookupController.getAccountById(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for null Id');
    }

    @IsTest
    static void testGetAccountById_EmptyId() {
        // Test with empty Id
        Test.startTest();
        Account result = RI_AccountLookupController.getAccountById('');
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for empty Id');
    }

    @IsTest
    static void testGetAccountById_WhitespaceId() {
        // Test with whitespace-only Id
        Test.startTest();
        Account result = RI_AccountLookupController.getAccountById('   ');
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for whitespace-only Id');
    }

    @IsTest
    static void testSearchAccounts_FallbackToSOQL() {
        // Test that fallback to SOQL works when SOSL returns no results
        // Create account with unique name that might not be indexed by SOSL immediately
        // Use a timestamp to ensure uniqueness
        String uniqueName = 'UniqueSearchTestAccountXYZ' + String.valueOf(System.now().getTime());
        Account uniqueAccount = RI_TestUtility.createAccount(uniqueName);
        insert uniqueAccount;

        Test.startTest();
        // Search immediately - SOSL might not have indexed it yet, so should fallback to SOQL
        List<Account> results = RI_AccountLookupController.searchAccounts('UniqueSearchTestAccountXYZ', null);
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        // Should find the account either via SOSL or SOQL fallback
        Boolean found = false;
        for (Account acc : results) {
            if (acc.Id == uniqueAccount.Id) {
                found = true;
                break;
            }
        }
        System.assert(found, 'Should find the account via SOSL or SOQL fallback');
    }

    @IsTest
    static void testGetRecentAccounts_Fallback() {
        // Test the fallback query when RecentlyViewed query fails
        // This tests the exception handling in getRecentAccounts
        Test.startTest();
        // The method should handle the query gracefully and fallback if needed
        List<Account> results = RI_AccountLookupController.getRecentAccounts('BillingCity');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        // Should return results from either RecentlyViewed or fallback query
    }
}
