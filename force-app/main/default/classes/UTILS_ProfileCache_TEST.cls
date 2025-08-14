/**
 * @description       : Test class for UTILS_ProfileCache
 * @author            : Ranjan Koirala
 * @group             : Test Classes
 * @last modified on  : 08-06-2025
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
private class UTILS_ProfileCache_TEST {
    private static User adminUser = RI_TestUtility.createAdminUser();

    @IsTest
    static void testGetProfilesById() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();

            // When
            Map<Id, String> profilesById = UTILS_ProfileCache.getProfilesById();

            // Then
            System.assertNotEquals(null, profilesById, 'Profiles by ID map should not be null');
            System.assert(!profilesById.isEmpty(), 'Profiles by ID map should not be empty');

            // Verify we can get a profile name by ID
            Id firstProfileId = new List<Id>(profilesById.keySet())[0];
            String profileName = profilesById.get(firstProfileId);
            System.assertNotEquals(null, profileName, 'Profile name should not be null');
        }
    }

    @IsTest
    static void testGetProfilesByName() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();

            // When
            Map<String, Id> profilesByName = UTILS_ProfileCache.getProfilesByName();

            // Then
            System.assertNotEquals(null, profilesByName, 'Profiles by name map should not be null');
            System.assert(!profilesByName.isEmpty(), 'Profiles by name map should not be empty');

            // Verify we can get a profile ID by name
            String firstProfileName = new List<String>(profilesByName.keySet())[0];
            Id profileId = profilesByName.get(firstProfileName);
            System.assertNotEquals(null, profileId, 'Profile ID should not be null');
        }
    }

    @IsTest
    static void testGetProfileNameById() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();
            Map<String, Id> profilesByName = UTILS_ProfileCache.getProfilesByName();
            String testProfileName = new List<String>(profilesByName.keySet())[0];
            Id testProfileId = profilesByName.get(testProfileName);

            // When
            String result = UTILS_ProfileCache.getProfileNameById(testProfileId);

            // Then
            System.assertEquals(testProfileName, result, 'Profile name should match expected value');

            // Test with invalid ID
            Id invalidId = RI_TestUtility.getFakeId(Account.SObjectType);
            String invalidResult = UTILS_ProfileCache.getProfileNameById(invalidId);
            System.assertEquals(null, invalidResult, 'Invalid profile ID should return null');
        }
    }

    @IsTest
    static void testGetProfileIdByName() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();
            Map<String, Id> profilesByName = UTILS_ProfileCache.getProfilesByName();
            String testProfileName = new List<String>(profilesByName.keySet())[0];
            Id expectedProfileId = profilesByName.get(testProfileName);

            // When
            Id result = UTILS_ProfileCache.getProfileIdByName(testProfileName);

            // Then
            System.assertEquals(expectedProfileId, result, 'Profile ID should match expected value');

            // Test with invalid name
            String invalidName = 'InvalidProfileName';
            Id invalidResult = UTILS_ProfileCache.getProfileIdByName(invalidName);
            System.assertEquals(null, invalidResult, 'Invalid profile name should return null');
        }
    }

    @IsTest
    static void testGetCurrentUserProfileName() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();
            Id currentUserProfileId = UserInfo.getProfileId();

            // When
            String result = UTILS_ProfileCache.getCurrentUserProfileName();

            // Then
            System.assertNotEquals(null, result, 'Current user profile name should not be null');
            System.assert(result.length() > 0, 'Current user profile name should not be empty');

            // Verify it matches the profile ID
            Id resultProfileId = UTILS_ProfileCache.getProfileIdByName(result);
            System.assertEquals(currentUserProfileId, resultProfileId, 'Profile ID should match current user profile');
        }
    }

    @IsTest
    static void testGetCurrentUserProfileId() {
        System.runAs(adminUser) {
            // When
            Id result = UTILS_ProfileCache.getCurrentUserProfileId();

            // Then
            System.assertEquals(UserInfo.getProfileId(), result, 'Should return current user profile ID');
        }
    }

    @IsTest
    static void testClearCache() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.getProfilesById(); // Load cache
            System.assert(!UTILS_ProfileCache.getProfilesById().isEmpty(), 'Cache should be loaded');

            // When
            UTILS_ProfileCache.clearCache();

            // Then
            // The cache should be cleared, but getProfilesById() will reload it
            // So we can't directly test the internal state, but we can verify the method works
            System.assertNotEquals(null, UTILS_ProfileCache.getProfilesById(), 'Cache should reload after clearing');
        }
    }

    @IsTest
    static void testSetPlatformCacheEnabled() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();

            // When
            UTILS_ProfileCache.setPlatformCacheEnabled(false);

            // Then
            // The method should execute without error
            // We can't directly test the internal flag, but we can verify the method works
            System.assertNotEquals(
                null,
                UTILS_ProfileCache.getProfilesById(),
                'Should still work with platform cache disabled'
            );

            // Re-enable for other tests
            UTILS_ProfileCache.setPlatformCacheEnabled(true);
        }
    }

    @IsTest
    static void testCacheConsistency() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();

            // When
            Map<Id, String> profilesById = UTILS_ProfileCache.getProfilesById();
            Map<String, Id> profilesByName = UTILS_ProfileCache.getProfilesByName();

            // Then
            System.assertEquals(profilesById.size(), profilesByName.size(), 'Both maps should have the same size');

            // Verify consistency between the two maps
            for (Id profileId : profilesById.keySet()) {
                String profileName = profilesById.get(profileId);
                Id retrievedProfileId = profilesByName.get(profileName);
                System.assertEquals(profileId, retrievedProfileId, 'Profile ID should be consistent between maps');
            }
        }
    }

    @IsTest
    static void testMultipleCalls() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();

            // When - Call multiple times
            Map<Id, String> firstCall = UTILS_ProfileCache.getProfilesById();
            Map<Id, String> secondCall = UTILS_ProfileCache.getProfilesById();
            Map<String, Id> thirdCall = UTILS_ProfileCache.getProfilesByName();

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
            UTILS_ProfileCache.clearCache();

            // When & Then
            String nullResult = UTILS_ProfileCache.getProfileNameById(null);
            System.assertEquals(null, nullResult, 'Null profile ID should return null');

            Id nullResultId = UTILS_ProfileCache.getProfileIdByName(null);
            System.assertEquals(null, nullResultId, 'Null profile name should return null');

            Id emptyResultId = UTILS_ProfileCache.getProfileIdByName('');
            System.assertEquals(null, emptyResultId, 'Empty profile name should return null');
        }
    }

    @IsTest
    static void testProfileDataIntegrity() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();

            // When
            Map<Id, String> profilesById = UTILS_ProfileCache.getProfilesById();
            Map<String, Id> profilesByName = UTILS_ProfileCache.getProfilesByName();

            // Then
            // Verify no null or empty values in the maps
            for (Id profileId : profilesById.keySet()) {
                System.assertNotEquals(null, profileId, 'Profile ID should not be null');
                String profileName = profilesById.get(profileId);
                System.assertNotEquals(null, profileName, 'Profile name should not be null');
                System.assert(profileName.length() > 0, 'Profile name should not be empty');
            }

            for (String profileName : profilesByName.keySet()) {
                System.assertNotEquals(null, profileName, 'Profile name should not be null');
                System.assert(profileName.length() > 0, 'Profile name should not be empty');
                Id profileId = profilesByName.get(profileName);
                System.assertNotEquals(null, profileId, 'Profile ID should not be null');
            }
        }
    }

    @IsTest
    static void testConcurrentAccess() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();

            // When - Simulate concurrent access
            List<Map<Id, String>> results = new List<Map<Id, String>>();

            for (Integer i = 0; i < 5; i++) {
                results.add(UTILS_ProfileCache.getProfilesById());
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
            UTILS_ProfileCache.clearCache();

            // Test platform cache enabled scenario
            UTILS_ProfileCache.setPlatformCacheEnabled(true);
            Map<Id, String> profilesWithCacheEnabled = UTILS_ProfileCache.getProfilesById();

            // Test platform cache disabled scenario
            UTILS_ProfileCache.setPlatformCacheEnabled(false);
            Map<Id, String> profilesWithCacheDisabled = UTILS_ProfileCache.getProfilesById();

            // Test exception handling (platform cache may fail)
            UTILS_ProfileCache.setPlatformCacheEnabled(true);
            Map<Id, String> profilesWithExceptionHandling = UTILS_ProfileCache.getProfilesById();

            // Then - All scenarios should work
            System.assertNotEquals(null, profilesWithCacheEnabled, 'Should work with platform cache enabled');
            System.assertNotEquals(null, profilesWithCacheDisabled, 'Should work with platform cache disabled');
            System.assertNotEquals(null, profilesWithExceptionHandling, 'Should handle platform cache exceptions');

            // Re-enable for other tests
            UTILS_ProfileCache.setPlatformCacheEnabled(true);
        }
    }

    @IsTest
    static void testCacheStateTransitions() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();

            // When - Test various cache state transitions
            // 1. First call - loads from database
            Map<Id, String> firstCall = UTILS_ProfileCache.getProfilesById();

            // 2. Second call - uses static cache
            Map<Id, String> secondCall = UTILS_ProfileCache.getProfilesById();

            // 3. Clear cache and reload
            UTILS_ProfileCache.clearCache();
            Map<Id, String> thirdCall = UTILS_ProfileCache.getProfilesById();

            // Then - All calls should return consistent data
            System.assertEquals(firstCall.size(), secondCall.size(), 'Static cache should work');
            System.assertEquals(firstCall.size(), thirdCall.size(), 'Cache reload should work');
        }
    }

    @IsTest
    static void testDatabaseAccessControl() {
        // Test with a user that might have limited access
        // This tests the Schema.sObjectType.Profile.isAccessible() check
        User limitedUser = createLimitedUser();

        System.runAs(limitedUser) {
            // Given
            UTILS_ProfileCache.clearCache();

            // When
            Map<Id, String> profiles = UTILS_ProfileCache.getProfilesById();

            // Then - Should handle gracefully even with limited access
            // The result depends on the user's actual permissions
            System.assertNotEquals(null, profiles, 'Should handle limited access gracefully');
        }
    }

    @IsTest
    static void testNegativeScenarios() {
        System.runAs(adminUser) {
            // Given
            UTILS_ProfileCache.clearCache();
            Map<String, Id> profilesByName = UTILS_ProfileCache.getProfilesByName();
            String testProfileName = new List<String>(profilesByName.keySet())[0];

            // Test case sensitivity
            String upperCaseName = testProfileName.toUpperCase();
            String lowerCaseName = testProfileName.toLowerCase();

            Id resultUpperCase = UTILS_ProfileCache.getProfileIdByName(upperCaseName);
            Id resultLowerCase = UTILS_ProfileCache.getProfileIdByName(lowerCaseName);

            // Test invalid inputs
            String nullResult = UTILS_ProfileCache.getProfileNameById(null);
            Id nullResultId = UTILS_ProfileCache.getProfileIdByName(null);
            Id emptyResultId = UTILS_ProfileCache.getProfileIdByName('');

            // Then - All negative scenarios should return null
            System.assertEquals(null, resultUpperCase, 'Case-sensitive lookup should return null for uppercase');
            System.assertEquals(null, resultLowerCase, 'Case-sensitive lookup should return null for lowercase');
            System.assertEquals(null, nullResult, 'Null profile ID should return null');
            System.assertEquals(null, nullResultId, 'Null profile name should return null');
            System.assertEquals(null, emptyResultId, 'Empty profile name should return null');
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
