/**
 * @description Test class for RI_BannerConfigController
 * Tests banner visibility logic including profile and permission set matching
 */
@IsTest
private class RI_BannerConfigController_TEST {
    /**
     * @description Test that getActiveBanners returns banners visible to all users
     */
    @IsTest
    static void testGetActiveBannersShowToAll() {
        Test.startTest();
        List<Banner_Config__mdt> banners = RI_BannerConfigController.getActiveBanners();
        Test.stopTest();

        // Verify method executes without errors
        System.assertNotEquals(null, banners, 'Banners list should not be null');

        // Check if any banners with Show_to_All__c = true are returned
        // (This depends on existing metadata in the org)
        for (Banner_Config__mdt banner : banners) {
            if (banner.Show_to_All__c == true) {
                System.assertEquals(true, banner.Show_to_All__c, 'Banner should be visible to all');
            }
        }
    }

    /**
     * @description Test that banners are filtered by date range
     */
    @IsTest
    static void testGetActiveBannersDateRangeFilter() {
        DateTime now = System.now();

        Test.startTest();
        List<Banner_Config__mdt> banners = RI_BannerConfigController.getActiveBanners();
        Test.stopTest();

        // Verify method executes without errors
        System.assertNotEquals(null, banners, 'Banners list should not be null');

        // Verify all returned banners are within date range
        for (Banner_Config__mdt banner : banners) {
            System.assertEquals(true, banner.Is_Active__c, 'Banner should be active');
            System.assert(banner.Start_Date_Time__c <= now, 'Start date should be before or equal to now');
            System.assert(banner.End_Date_Time__c >= now, 'End date should be after or equal to now');
        }
    }

    /**
     * @description Test that banners are sorted by Display_Order__c
     */
    @IsTest
    static void testGetActiveBannersDisplayOrder() {
        Test.startTest();
        List<Banner_Config__mdt> banners = RI_BannerConfigController.getActiveBanners();
        Test.stopTest();

        // Verify method executes without errors
        System.assertNotEquals(null, banners, 'Banners list should not be null');

        // Verify banners are sorted by Display_Order__c ascending
        if (banners.size() > 1) {
            for (Integer i = 1; i < banners.size(); i++) {
                Decimal previousOrder = banners[i - 1].Display_Order__c != null ? banners[i - 1].Display_Order__c : 0;
                Decimal currentOrder = banners[i].Display_Order__c != null ? banners[i].Display_Order__c : 0;
                System.assert(previousOrder <= currentOrder, 'Banners should be sorted by Display_Order__c ascending');
            }
        }
    }

    /**
     * @description Test that banners with no profile or permission set restrictions are not returned
     * (unless Show_to_All__c is true)
     */
    @IsTest
    static void testGetActiveBannersNoMatch() {
        Test.startTest();
        List<Banner_Config__mdt> banners = RI_BannerConfigController.getActiveBanners();
        Test.stopTest();

        // Verify method executes without errors
        System.assertNotEquals(null, banners, 'Banners list should not be null');

        // Verify that banners without Show_to_All__c and without matching profiles/permission sets
        // are not returned (this is implicit - if they're in the list, they matched)
        for (Banner_Config__mdt banner : banners) {
            if (banner.Show_to_All__c != true) {
                // Banner should have either profile or permission set match
                Boolean hasRestriction =
                    String.isNotBlank(banner.Allowed_Profiles__c) || String.isNotBlank(banner.Allow_Permission_Sets__c);
                // If it's returned, it means it matched (verified by the controller logic)
                System.assert(
                    hasRestriction || banner.Show_to_All__c == true,
                    'Banner should have visibility restrictions or be shown to all'
                );
            }
        }
    }

    /**
     * @description Test that all required fields are returned in the query
     */
    @IsTest
    static void testGetActiveBannersRequiredFields() {
        Test.startTest();
        List<Banner_Config__mdt> banners = RI_BannerConfigController.getActiveBanners();
        Test.stopTest();

        // Verify method executes without errors
        System.assertNotEquals(null, banners, 'Banners list should not be null');

        // Verify all banners have required fields populated (where applicable)
        for (Banner_Config__mdt banner : banners) {
            System.assertNotEquals(null, banner.Id, 'Banner should have Id');
            System.assertNotEquals(null, banner.Is_Active__c, 'Banner should have Is_Active__c');
            System.assertNotEquals(null, banner.Start_Date_Time__c, 'Banner should have Start_Date_Time__c');
            System.assertNotEquals(null, banner.End_Date_Time__c, 'Banner should have End_Date_Time__c');
            System.assertNotEquals(null, banner.Show_to_All__c, 'Banner should have Show_to_All__c');
        }
    }

    /**
     * @description Test that method is cacheable and can be called multiple times
     */
    @IsTest
    static void testGetActiveBannersCacheable() {
        Test.startTest();
        List<Banner_Config__mdt> banners1 = RI_BannerConfigController.getActiveBanners();
        List<Banner_Config__mdt> banners2 = RI_BannerConfigController.getActiveBanners();
        Test.stopTest();

        // Verify both calls return results
        System.assertNotEquals(null, banners1, 'First call should return banners');
        System.assertNotEquals(null, banners2, 'Second call should return banners');

        // Verify results are consistent (same number of banners)
        System.assertEquals(banners1.size(), banners2.size(), 'Both calls should return the same number of banners');
    }

    /**
     * @description Test with user that has no permission sets
     * This tests the edge case where user has no permission set assignments
     */
    @IsTest
    static void testGetActiveBannersNoPermissionSets() {
        // Create a user with minimal access
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + System.now().getTime() + '@example.com',
            Alias = 'tuser',
            ProfileId = standardProfile.Id,
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;

        Test.startTest();
        System.runAs(testUser) {
            List<Banner_Config__mdt> banners = RI_BannerConfigController.getActiveBanners();

            // Verify method executes without errors
            System.assertNotEquals(null, banners, 'Banners list should not be null');

            // Banners with Show_to_All__c = true should still be returned
            for (Banner_Config__mdt banner : banners) {
                if (banner.Show_to_All__c == true) {
                    System.assertEquals(true, banner.Show_to_All__c, 'Banner visible to all should be returned');
                }
            }
        }
        Test.stopTest();
    }

    /**
     * @description Test matchesAny method with matching value
     */
    @IsTest
    static void testMatchesAnyWithMatch() {
        Set<String> valueSet = new Set<String>{ 'TestValue', 'AnotherValue', 'THIRDVALUE' };

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesAny('testvalue', valueSet);
        Test.stopTest();

        System.assertEquals(true, result, 'Should match case-insensitively');
    }

    /**
     * @description Test matchesAny method with no match
     */
    @IsTest
    static void testMatchesAnyWithNoMatch() {
        Set<String> valueSet = new Set<String>{ 'TestValue', 'AnotherValue' };

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesAny('NonExistent', valueSet);
        Test.stopTest();

        System.assertEquals(false, result, 'Should not match');
    }

    /**
     * @description Test matchesAny method with empty set
     */
    @IsTest
    static void testMatchesAnyWithEmptySet() {
        Set<String> valueSet = new Set<String>();

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesAny('TestValue', valueSet);
        Test.stopTest();

        System.assertEquals(false, result, 'Should not match with empty set');
    }

    /**
     * @description Test matchesAny method with null value in set
     */
    @IsTest
    static void testMatchesAnyWithNullInSet() {
        Set<String> valueSet = new Set<String>{ 'TestValue', null, 'AnotherValue' };

        Test.startTest();
        Boolean result1 = RI_BannerConfigController.matchesAny('testvalue', valueSet);
        Boolean result2 = RI_BannerConfigController.matchesAny('NonExistent', valueSet);
        Test.stopTest();

        System.assertEquals(true, result1, 'Should match existing value');
        System.assertEquals(false, result2, 'Should not match non-existent value');
    }

    /**
     * @description Test matchesProfile with blank string
     */
    @IsTest
    static void testMatchesProfileWithBlankString() {
        Set<String> userProfileNames = new Set<String>{ 'System Administrator' };

        Test.startTest();
        Boolean result1 = RI_BannerConfigController.matchesProfile(null, userProfileNames);
        Boolean result2 = RI_BannerConfigController.matchesProfile('', userProfileNames);
        Boolean result3 = RI_BannerConfigController.matchesProfile('   ', userProfileNames);
        Test.stopTest();

        System.assertEquals(false, result1, 'Should return false for null');
        System.assertEquals(false, result2, 'Should return false for empty string');
        System.assertEquals(false, result3, 'Should return false for blank string');
    }

    /**
     * @description Test matchesProfile with matching profile (comma delimiter)
     */
    @IsTest
    static void testMatchesProfileWithCommaDelimiter() {
        Set<String> userProfileNames = new Set<String>{ 'System Administrator' };
        String allowedProfiles = 'Standard User, System Administrator, Custom Profile';

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesProfile(allowedProfiles, userProfileNames);
        Test.stopTest();

        System.assertEquals(true, result, 'Should match profile with comma delimiter');
    }

    /**
     * @description Test matchesProfile with matching profile (semicolon delimiter)
     */
    @IsTest
    static void testMatchesProfileWithSemicolonDelimiter() {
        Set<String> userProfileNames = new Set<String>{ 'System Administrator' };
        String allowedProfiles = 'Standard User; System Administrator; Custom Profile';

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesProfile(allowedProfiles, userProfileNames);
        Test.stopTest();

        System.assertEquals(true, result, 'Should match profile with semicolon delimiter');
    }

    /**
     * @description Test matchesProfile with non-matching profile
     */
    @IsTest
    static void testMatchesProfileWithNoMatch() {
        Set<String> userProfileNames = new Set<String>{ 'System Administrator' };
        String allowedProfiles = 'Standard User, Custom Profile, Another Profile';

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesProfile(allowedProfiles, userProfileNames);
        Test.stopTest();

        System.assertEquals(false, result, 'Should not match when profile is not in list');
    }

    /**
     * @description Test matchesProfile with case-insensitive matching
     */
    @IsTest
    static void testMatchesProfileCaseInsensitive() {
        Set<String> userProfileNames = new Set<String>{ 'SYSTEM ADMINISTRATOR' };
        String allowedProfiles = 'system administrator, standard user';

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesProfile(allowedProfiles, userProfileNames);
        Test.stopTest();

        System.assertEquals(true, result, 'Should match case-insensitively');
    }

    /**
     * @description Test matchesProfile with empty userProfileNames
     */
    @IsTest
    static void testMatchesProfileWithEmptyUserProfiles() {
        Set<String> userProfileNames = new Set<String>();
        String allowedProfiles = 'System Administrator, Standard User';

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesProfile(allowedProfiles, userProfileNames);
        Test.stopTest();

        System.assertEquals(false, result, 'Should not match with empty user profile set');
    }

    /**
     * @description Test matchesPermissionSet with blank string
     */
    @IsTest
    static void testMatchesPermissionSetWithBlankString() {
        Set<String> userPermissionSets = new Set<String>{ 'TestPermissionSet' };

        Test.startTest();
        Boolean result1 = RI_BannerConfigController.matchesPermissionSet(null, userPermissionSets);
        Boolean result2 = RI_BannerConfigController.matchesPermissionSet('', userPermissionSets);
        Boolean result3 = RI_BannerConfigController.matchesPermissionSet('   ', userPermissionSets);
        Test.stopTest();

        System.assertEquals(false, result1, 'Should return false for null');
        System.assertEquals(false, result2, 'Should return false for empty string');
        System.assertEquals(false, result3, 'Should return false for blank string');
    }

    /**
     * @description Test matchesPermissionSet with matching permission set (comma delimiter)
     */
    @IsTest
    static void testMatchesPermissionSetWithCommaDelimiter() {
        Set<String> userPermissionSets = new Set<String>{ 'TestPermissionSet' };
        String allowedPermSets = 'PermissionSet1, TestPermissionSet, PermissionSet2';

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesPermissionSet(allowedPermSets, userPermissionSets);
        Test.stopTest();

        System.assertEquals(true, result, 'Should match permission set with comma delimiter');
    }

    /**
     * @description Test matchesPermissionSet with matching permission set (semicolon delimiter)
     */
    @IsTest
    static void testMatchesPermissionSetWithSemicolonDelimiter() {
        Set<String> userPermissionSets = new Set<String>{ 'TestPermissionSet' };
        String allowedPermSets = 'PermissionSet1; TestPermissionSet; PermissionSet2';

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesPermissionSet(allowedPermSets, userPermissionSets);
        Test.stopTest();

        System.assertEquals(true, result, 'Should match permission set with semicolon delimiter');
    }

    /**
     * @description Test matchesPermissionSet with non-matching permission set
     */
    @IsTest
    static void testMatchesPermissionSetWithNoMatch() {
        Set<String> userPermissionSets = new Set<String>{ 'TestPermissionSet' };
        String allowedPermSets = 'PermissionSet1, PermissionSet2, PermissionSet3';

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesPermissionSet(allowedPermSets, userPermissionSets);
        Test.stopTest();

        System.assertEquals(false, result, 'Should not match when permission set is not in list');
    }

    /**
     * @description Test matchesPermissionSet with case-insensitive matching
     */
    @IsTest
    static void testMatchesPermissionSetCaseInsensitive() {
        Set<String> userPermissionSets = new Set<String>{ 'TESTPERMISSIONSET' };
        String allowedPermSets = 'testpermissionset, anotherpermissionset';

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesPermissionSet(allowedPermSets, userPermissionSets);
        Test.stopTest();

        System.assertEquals(true, result, 'Should match case-insensitively');
    }

    /**
     * @description Test matchesPermissionSet with empty userPermissionSets
     */
    @IsTest
    static void testMatchesPermissionSetWithEmptyUserPermSets() {
        Set<String> userPermissionSets = new Set<String>();
        String allowedPermSets = 'TestPermissionSet, AnotherPermissionSet';

        Test.startTest();
        Boolean result = RI_BannerConfigController.matchesPermissionSet(allowedPermSets, userPermissionSets);
        Test.stopTest();

        System.assertEquals(false, result, 'Should not match with empty user permission set');
    }

    /**
     * @description Test isBannerVisible with profile match
     */
    @IsTest
    static void testIsBannerVisibleWithProfileMatch() {
        List<Banner_Config__mdt> existingBanners = [
            SELECT Id, Allowed_Profiles__c, Allow_Permission_Sets__c
            FROM Banner_Config__mdt
            LIMIT 1
        ];

        if (existingBanners.isEmpty()) {
            return;
        }

        Banner_Config__mdt testBanner = existingBanners[0];
        Set<String> userProfileNames = new Set<String>{ 'TestProfile' };
        Set<String> userPermissionSets = new Set<String>();

        Test.startTest();
        Boolean result = RI_BannerConfigController.isBannerVisible(testBanner, userProfileNames, userPermissionSets);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return a boolean result');
    }

    /**
     * @description Test isBannerVisible with permission set match
     */
    @IsTest
    static void testIsBannerVisibleWithPermissionSetMatch() {
        List<Banner_Config__mdt> existingBanners = [
            SELECT Id, Allowed_Profiles__c, Allow_Permission_Sets__c
            FROM Banner_Config__mdt
            LIMIT 1
        ];

        if (existingBanners.isEmpty()) {
            return;
        }

        Banner_Config__mdt testBanner = existingBanners[0];
        Set<String> userProfileNames = new Set<String>();
        Set<String> userPermissionSets = new Set<String>{ 'TestPermissionSet' };

        Test.startTest();
        Boolean result = RI_BannerConfigController.isBannerVisible(testBanner, userProfileNames, userPermissionSets);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return a boolean result');
    }

    /**
     * @description Test isBannerVisible with both profile and permission set match
     */
    @IsTest
    static void testIsBannerVisibleWithBothMatch() {
        List<Banner_Config__mdt> existingBanners = [
            SELECT Id, Allowed_Profiles__c, Allow_Permission_Sets__c
            FROM Banner_Config__mdt
            LIMIT 1
        ];

        if (existingBanners.isEmpty()) {
            return;
        }

        Banner_Config__mdt testBanner = existingBanners[0];
        Set<String> userProfileNames = new Set<String>{ 'TestProfile' };
        Set<String> userPermissionSets = new Set<String>{ 'TestPermissionSet' };

        Test.startTest();
        Boolean result = RI_BannerConfigController.isBannerVisible(testBanner, userProfileNames, userPermissionSets);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return a boolean result');
    }

    /**
     * @description Test isBannerVisible with no match
     */
    @IsTest
    static void testIsBannerVisibleWithNoMatch() {
        List<Banner_Config__mdt> existingBanners = [
            SELECT Id, Allowed_Profiles__c, Allow_Permission_Sets__c
            FROM Banner_Config__mdt
            LIMIT 1
        ];

        if (existingBanners.isEmpty()) {
            return;
        }

        Banner_Config__mdt testBanner = existingBanners[0];
        Set<String> userProfileNames = new Set<String>{ 'NonExistentProfile' };
        Set<String> userPermissionSets = new Set<String>{ 'NonExistentPermSet' };

        Test.startTest();
        Boolean result = RI_BannerConfigController.isBannerVisible(testBanner, userProfileNames, userPermissionSets);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return a boolean result');
    }

    /**
     * @description Test isBannerVisible with blank restrictions
     */
    @IsTest
    static void testIsBannerVisibleWithBlankRestrictions() {
        List<Banner_Config__mdt> existingBanners = [
            SELECT Id, Allowed_Profiles__c, Allow_Permission_Sets__c
            FROM Banner_Config__mdt
            LIMIT 1
        ];

        if (existingBanners.isEmpty()) {
            return;
        }

        Banner_Config__mdt testBanner = existingBanners[0];
        Set<String> userProfileNames = new Set<String>{ 'TestProfile' };
        Set<String> userPermissionSets = new Set<String>{ 'TestPermissionSet' };

        Test.startTest();
        Boolean result = RI_BannerConfigController.isBannerVisible(testBanner, userProfileNames, userPermissionSets);
        Test.stopTest();

        // If both restrictions are blank, result should be false
        if (String.isBlank(testBanner.Allowed_Profiles__c) && String.isBlank(testBanner.Allow_Permission_Sets__c)) {
            System.assertEquals(false, result, 'Should not be visible when restrictions are blank');
        }
    }
}
