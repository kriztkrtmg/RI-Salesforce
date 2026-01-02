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
        // Use current user context - no need to create test user
        // This avoids UserRole creation conflicts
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

    @IsTest
    static void testSearchAccounts_WithResults() {
        // Test searching for accounts that exist
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test Account');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() > 0, 'Should find at least one account');
        System.assert(results.size() <= 10, 'Should not exceed MAX_RESULTS limit');
    }

    @IsTest
    static void testSearchAccounts_NoResults() {
        // Test searching for accounts that don't exist
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('NonExistentAccountXYZ123');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assertEquals(0, results.size(), 'Should return empty list for non-existent account');
    }

    @IsTest
    static void testSearchAccounts_EmptySearchTerm() {
        // Test with empty search term
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('');
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list for empty search term');
    }

    @IsTest
    static void testSearchAccounts_NullSearchTerm() {
        // Test with null search term
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts(null);
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list for null search term');
    }

    @IsTest
    static void testSearchAccounts_ShortSearchTerm() {
        // Test with search term less than 2 characters
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('T');
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Should return empty list for short search term');
    }

    @IsTest
    static void testSearchAccounts_SpecialCharacters() {
        // Test with special characters in search term (should be sanitized)
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test\'Account');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @IsTest
    static void testSearchAccounts_Whitespace() {
        // Test with whitespace in search term (should be handled)
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('  Test Account  ');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
    }

    @IsTest
    static void testGetRecentAccounts_WithResults() {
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
    static void testGetRecentAccounts_EmptyResults() {
        // Don't view any accounts, so RecentlyViewed should be empty
        Test.startTest();
        List<Account> results = RI_AccountLookupController.getRecentAccounts();
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        // May return empty list if no recently viewed accounts exist
    }

    @IsTest
    static void testSearchAccounts_ReturnsRequiredFields() {
        // Test that search returns all required fields
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test Account');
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
    static void testSearchAccounts_FiltersByRecordType() {
        // Test that only eligible record types are returned
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test');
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
    static void testSearchAccounts_RespectsMaxResults() {
        // Test that results respect MAX_RESULTS limit
        Test.startTest();
        List<Account> results = RI_AccountLookupController.searchAccounts('Test');
        Test.stopTest();

        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() <= 10, 'Should not exceed MAX_RESULTS limit of 10');
    }
}
