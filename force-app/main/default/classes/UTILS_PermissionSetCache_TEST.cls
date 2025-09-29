/**
 * @description       : Test class for UTILS_PermissionSetCache
 * @author            : Ranjan Koirala
 * @group             : Test Classes
 * @last modified on  : 08-06-2025
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
private class UTILS_PermissionSetCache_TEST {
    private static User adminUser = RI_TestUtility.createAdminUser();

    @IsTest
    static void testGetPermissionSetsById() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();

            // When
            Map<Id, String> permissionSetsById = UTILS_PermissionSetCache.getPermissionSetsById();

            // Then
            System.assertNotEquals(null, permissionSetsById, 'Permission sets by ID map should not be null');
            System.assert(!permissionSetsById.isEmpty(), 'Permission sets by ID map should not be empty');

            // Verify we can get a permission set name by ID
            Id firstPermissionSetId = new List<Id>(permissionSetsById.keySet())[0];
            String permissionSetName = permissionSetsById.get(firstPermissionSetId);
            System.assertNotEquals(null, permissionSetName, 'Permission set name should not be null');
        }
    }

    @IsTest
    static void testGetPermissionSetIdsByName() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();

            // When
            Map<String, Id> permissionSetsByName = UTILS_PermissionSetCache.getPermissionSetIdsByName();

            // Then
            System.assertNotEquals(null, permissionSetsByName, 'Permission sets by name map should not be null');
            System.assert(!permissionSetsByName.isEmpty(), 'Permission sets by name map should not be empty');

            // Verify we can get a permission set ID by name
            String firstPermissionSetName = new List<String>(permissionSetsByName.keySet())[0];
            Id permissionSetId = permissionSetsByName.get(firstPermissionSetName);
            System.assertNotEquals(null, permissionSetId, 'Permission set ID should not be null');
        }
    }

    @IsTest
    static void testGetPermissionSetId() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();
            Map<String, Id> permissionSetsByName = UTILS_PermissionSetCache.getPermissionSetIdsByName();
            String testPermissionSetName = new List<String>(permissionSetsByName.keySet())[0];
            Id expectedPermissionSetId = permissionSetsByName.get(testPermissionSetName);

            // When
            Id result = UTILS_PermissionSetCache.getPermissionSetId(testPermissionSetName);

            // Then
            System.assertEquals(expectedPermissionSetId, result, 'Permission set ID should match expected value');

            // Test with invalid name
            String invalidName = 'InvalidPermissionSetName';
            Id invalidResult = UTILS_PermissionSetCache.getPermissionSetId(invalidName);
            System.assertEquals(null, invalidResult, 'Invalid permission set name should return null');
        }
    }

    @IsTest
    static void testGetPermissionSetById() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();
            Map<String, Id> permissionSetsByName = UTILS_PermissionSetCache.getPermissionSetIdsByName();
            String testPermissionSetName = new List<String>(permissionSetsByName.keySet())[0];
            Id testPermissionSetId = permissionSetsByName.get(testPermissionSetName);

            // When
            String result = UTILS_PermissionSetCache.getPermissionSetById(testPermissionSetId);

            // Then
            System.assertEquals(testPermissionSetName, result, 'Permission set name should match expected value');

            // Test with invalid ID
            Id invalidId = RI_TestUtility.getFakeId(Account.SObjectType);
            String invalidResult = UTILS_PermissionSetCache.getPermissionSetById(invalidId);
            System.assertEquals(null, invalidResult, 'Invalid permission set ID should return null');
        }
    }

    @IsTest
    static void testGetPermissionSetByName() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();
            Map<String, Id> permissionSetsByName = UTILS_PermissionSetCache.getPermissionSetIdsByName();
            String testPermissionSetName = new List<String>(permissionSetsByName.keySet())[0];

            // When
            String result = UTILS_PermissionSetCache.getPermissionSetByName(testPermissionSetName);

            // Then
            System.assertEquals(testPermissionSetName, result, 'Permission set name should match expected value');

            // Test with invalid name
            String invalidName = 'InvalidPermissionSetName';
            String invalidResult = UTILS_PermissionSetCache.getPermissionSetByName(invalidName);
            System.assertEquals(null, invalidResult, 'Invalid permission set name should return null');
        }
    }

    @IsTest
    static void testClearCache() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.getPermissionSetsById(); // Load cache
            System.assert(!UTILS_PermissionSetCache.getPermissionSetsById().isEmpty(), 'Cache should be loaded');

            // When
            UTILS_PermissionSetCache.clearCache();

            // Then
            // The cache should be cleared, but getPermissionSetsById() will reload it
            // So we can't directly test the internal state, but we can verify the method works
            System.assertNotEquals(
                null,
                UTILS_PermissionSetCache.getPermissionSetsById(),
                'Cache should reload after clearing'
            );
        }
    }

    @IsTest
    static void testSetPlatformCacheEnabled() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();

            // When
            UTILS_PermissionSetCache.setPlatformCacheEnabled(false);

            // Then
            // The method should execute without error
            // We can't directly test the internal flag, but we can verify the method works
            System.assertNotEquals(
                null,
                UTILS_PermissionSetCache.getPermissionSetsById(),
                'Should still work with platform cache disabled'
            );

            // Re-enable for other tests
            UTILS_PermissionSetCache.setPlatformCacheEnabled(true);
        }
    }

    @IsTest
    static void testCacheConsistency() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();

            // When
            Map<Id, String> permissionSetsById = UTILS_PermissionSetCache.getPermissionSetsById();
            Map<String, Id> permissionSetsByName = UTILS_PermissionSetCache.getPermissionSetIdsByName();

            // Then
            System.assertEquals(
                permissionSetsById.size(),
                permissionSetsByName.size(),
                'Both maps should have the same size'
            );

            // Verify consistency between the two maps
            for (Id permissionSetId : permissionSetsById.keySet()) {
                String permissionSetName = permissionSetsById.get(permissionSetId);
                Id retrievedPermissionSetId = permissionSetsByName.get(permissionSetName);
                System.assertEquals(
                    permissionSetId,
                    retrievedPermissionSetId,
                    'Permission set ID should be consistent between maps'
                );
            }
        }
    }

    @IsTest
    static void testMultipleCalls() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();

            // When - Call multiple times
            Map<Id, String> firstCall = UTILS_PermissionSetCache.getPermissionSetsById();
            Map<Id, String> secondCall = UTILS_PermissionSetCache.getPermissionSetsById();
            Map<String, Id> thirdCall = UTILS_PermissionSetCache.getPermissionSetIdsByName();

            // Then
            System.assertEquals(firstCall.size(), secondCall.size(), 'Multiple calls should return same data');
            System.assertEquals(
                firstCall.size(),
                thirdCall.size(),
                'Different method calls should return consistent data'
            );
        }
    }

    @IsTest
    static void testNullAndEmptyInputs() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();

            // When & Then
            String nullResult = UTILS_PermissionSetCache.getPermissionSetById(null);
            System.assertEquals(null, nullResult, 'Null permission set ID should return null');

            Id nullResultId = UTILS_PermissionSetCache.getPermissionSetId(null);
            System.assertEquals(null, nullResultId, 'Null permission set name should return null');

            Id emptyResultId = UTILS_PermissionSetCache.getPermissionSetId('');
            System.assertEquals(null, emptyResultId, 'Empty permission set name should return null');

            String emptyResult = UTILS_PermissionSetCache.getPermissionSetByName('');
            System.assertEquals(null, emptyResult, 'Empty permission set name should return null');
        }
    }

    @IsTest
    static void testPermissionSetDataIntegrity() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();

            // When
            Map<Id, String> permissionSetsById = UTILS_PermissionSetCache.getPermissionSetsById();
            Map<String, Id> permissionSetsByName = UTILS_PermissionSetCache.getPermissionSetIdsByName();

            // Then
            // Verify no null or empty values in the maps
            for (Id permissionSetId : permissionSetsById.keySet()) {
                System.assertNotEquals(null, permissionSetId, 'Permission set ID should not be null');
                String permissionSetName = permissionSetsById.get(permissionSetId);
                System.assertNotEquals(null, permissionSetName, 'Permission set name should not be null');
                System.assert(permissionSetName.length() > 0, 'Permission set name should not be empty');
            }

            for (String permissionSetName : permissionSetsByName.keySet()) {
                System.assertNotEquals(null, permissionSetName, 'Permission set name should not be null');
                System.assert(permissionSetName.length() > 0, 'Permission set name should not be empty');
                Id permissionSetId = permissionSetsByName.get(permissionSetName);
                System.assertNotEquals(null, permissionSetId, 'Permission set ID should not be null');
            }
        }
    }

    @IsTest
    static void testConcurrentAccess() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();

            // When - Simulate concurrent access
            List<Map<Id, String>> results = new List<Map<Id, String>>();

            for (Integer i = 0; i < 5; i++) {
                results.add(UTILS_PermissionSetCache.getPermissionSetsById());
            }

            // Then
            // All calls should return the same data
            Map<Id, String> firstResult = results[0];
            for (Integer i = 1; i < results.size(); i++) {
                System.assertEquals(
                    firstResult.size(),
                    results[i].size(),
                    'Concurrent calls should return consistent data'
                );
            }
        }
    }

    @IsTest
    static void testPlatformCacheScenarios() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();

            // Test platform cache enabled scenario
            UTILS_PermissionSetCache.setPlatformCacheEnabled(true);
            Map<Id, String> permissionSetsWithCacheEnabled = UTILS_PermissionSetCache.getPermissionSetsById();

            // Test platform cache disabled scenario
            UTILS_PermissionSetCache.setPlatformCacheEnabled(false);
            Map<Id, String> permissionSetsWithCacheDisabled = UTILS_PermissionSetCache.getPermissionSetsById();

            // Test exception handling (platform cache may fail)
            UTILS_PermissionSetCache.setPlatformCacheEnabled(true);
            Map<Id, String> permissionSetsWithExceptionHandling = UTILS_PermissionSetCache.getPermissionSetsById();

            // Then - All scenarios should work
            System.assertNotEquals(null, permissionSetsWithCacheEnabled, 'Should work with platform cache enabled');
            System.assertNotEquals(null, permissionSetsWithCacheDisabled, 'Should work with platform cache disabled');
            System.assertNotEquals(
                null,
                permissionSetsWithExceptionHandling,
                'Should handle platform cache exceptions'
            );

            // Re-enable for other tests
            UTILS_PermissionSetCache.setPlatformCacheEnabled(true);
        }
    }

    @IsTest
    static void testCacheStateTransitions() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();

            // When - Test various cache state transitions
            // 1. First call - loads from database
            Map<Id, String> firstCall = UTILS_PermissionSetCache.getPermissionSetsById();

            // 2. Second call - uses static cache
            Map<Id, String> secondCall = UTILS_PermissionSetCache.getPermissionSetsById();

            // 3. Clear cache and reload
            UTILS_PermissionSetCache.clearCache();
            Map<Id, String> thirdCall = UTILS_PermissionSetCache.getPermissionSetsById();

            // Then - All calls should return consistent data
            System.assertEquals(firstCall.size(), secondCall.size(), 'Static cache should work');
            System.assertEquals(firstCall.size(), thirdCall.size(), 'Cache reload should work');
        }
    }

    @IsTest
    static void testDatabaseAccessControl() {
        // Test with a user that might have limited access
        // This tests the Schema.sObjectType.PermissionSet.isAccessible() check
        User limitedUser = createLimitedUser();

        System.runAs(limitedUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();

            // When
            Map<Id, String> permissionSets = UTILS_PermissionSetCache.getPermissionSetsById();

            // Then - Should handle gracefully even with limited access
            // The result depends on the user's actual permissions
            System.assertNotEquals(null, permissionSets, 'Should handle limited access gracefully');
        }
    }

    @IsTest
    static void testNegativeScenarios() {
        System.runAs(adminUser) {
            // Given
            UTILS_PermissionSetCache.clearCache();
            Map<String, Id> permissionSetsByName = UTILS_PermissionSetCache.getPermissionSetIdsByName();
            String testPermissionSetName = new List<String>(permissionSetsByName.keySet())[0];

            // Test case sensitivity
            String upperCaseName = testPermissionSetName.toUpperCase();
            String lowerCaseName = testPermissionSetName.toLowerCase();

            Id resultUpperCase = UTILS_PermissionSetCache.getPermissionSetId(upperCaseName);
            Id resultLowerCase = UTILS_PermissionSetCache.getPermissionSetId(lowerCaseName);

            // Test invalid inputs
            String nullResult = UTILS_PermissionSetCache.getPermissionSetById(null);
            Id nullResultId = UTILS_PermissionSetCache.getPermissionSetId(null);
            Id emptyResultId = UTILS_PermissionSetCache.getPermissionSetId('');
            String emptyResult = UTILS_PermissionSetCache.getPermissionSetByName('');

            // Then - All negative scenarios should return null
            System.assertEquals(null, resultUpperCase, 'Case-sensitive lookup should return null for uppercase');
            System.assertEquals(null, resultLowerCase, 'Case-sensitive lookup should return null for lowercase');
            System.assertEquals(null, nullResult, 'Null permission set ID should return null');
            System.assertEquals(null, nullResultId, 'Null permission set name should return null');
            System.assertEquals(null, emptyResultId, 'Empty permission set name should return null');
            System.assertEquals(null, emptyResult, 'Empty permission set name should return null');
        }
    }

    /**
     * @description Helper method to create a user with limited permissions for testing
     * @return User A user with limited access
     */
    private static User createLimitedUser() {
        // Create a user with a non-admin profile for testing access control
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User limitedUser = new User(
            ProfileId = standardProfile.Id,
            LastName = 'TestLimitedUser',
            Email = 'test.limited@example.com',
            Username = 'test.limited@example.com' + System.currentTimeMillis(),
            Alias = 'tlim',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );

        return limitedUser;
    }
}
