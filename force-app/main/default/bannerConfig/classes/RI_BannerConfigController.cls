/**
 * @description Optimized Apex controller for Holiday Banner system
 * Combines simplicity with correct string matching logic
 * Returns metadata directly (no wrapper) for better performance
 *
 * Key improvements over original:
 * - Direct Profile query (more efficient)
 * - Exact string matching (fixes .contains() bug)
 * - Returns metadata directly (no transformation overhead)
 * - Simpler, more maintainable code
 * - Supports both API Name and Label for profiles and permission sets
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_BannerConfigController {
    /**
     * @description Retrieves active banners for the current user
     * Filters by: Is_Active__c, date/time range, and user visibility
     * @return List<Banner_Config__mdt> List of active banners sorted by Display_Order__c
     */
    @AuraEnabled(cacheable=true)
    public static List<Banner_Config__mdt> getActiveBanners() {
        DateTime now = System.now();
        Set<String> userProfileNames = getUserProfileNames();
        Set<String> userPermissionSets = getUserPermissionSets();

        List<Banner_Config__mdt> visibleBanners = new List<Banner_Config__mdt>();

        for (Banner_Config__mdt banner : queryActiveBanners(now)) {
            if (banner.Show_to_All__c == true || isBannerVisible(banner, userProfileNames, userPermissionSets)) {
                visibleBanners.add(banner);
            }
        }

        return visibleBanners;
    }

    /**
     * @description Gets the current user's profile names
     * @return Set<String> Set of profile names (typically just the Name field)
     */
    private static Set<String> getUserProfileNames() {
        Set<String> userProfileNames = new Set<String>();
        Profile userProfile = [
            SELECT Name
            FROM Profile
            WHERE Id = :UserInfo.getProfileId()
            LIMIT 1
        ];
        if (String.isNotBlank(userProfile.Name)) {
            userProfileNames.add(userProfile.Name);
        }
        return userProfileNames;
    }

    /**
     * @description Gets the current user's permission sets (both Name and Label)
     * @return Set<String> Set of permission set names and labels
     */
    private static Set<String> getUserPermissionSets() {
        Set<String> userPermissionSets = new Set<String>();
        for (PermissionSetAssignment psa : [
            SELECT PermissionSet.Name, PermissionSet.Label
            FROM PermissionSetAssignment
            WHERE AssigneeId = :UserInfo.getUserId()
        ]) {
            if (String.isNotBlank(psa.PermissionSet.Name)) {
                userPermissionSets.add(psa.PermissionSet.Name);
            }
            if (String.isNotBlank(psa.PermissionSet.Label)) {
                userPermissionSets.add(psa.PermissionSet.Label);
            }
        }
        return userPermissionSets;
    }

    /**
     * @description Queries active banners within the date range
     * @param now Current date/time
     * @return List<Banner_Config__mdt> List of active banners
     */
    private static List<Banner_Config__mdt> queryActiveBanners(DateTime now) {
        return [
            SELECT
                Id,
                DeveloperName,
                Label,
                Banner_Title__c,
                Banner_Message__c,
                Main_Image__c,
                Sub_Image__c,
                Interval_Seconds__c,
                Display_Order__c,
                Start_Date_Time__c,
                End_Date_Time__c,
                Show_to_All__c,
                Allowed_Profiles__c,
                Allow_Permission_Sets__c,
                Show_Top_Banner__c,
                Is_Active__c,
                Show_Animation__c
            FROM Banner_Config__mdt
            WHERE Is_Active__c = TRUE AND Start_Date_Time__c <= :now AND End_Date_Time__c >= :now
            ORDER BY Display_Order__c ASC
        ];
    }

    /**
     * @description Checks if a banner is visible to the current user
     * @param banner Banner configuration to check
     * @param userProfileNames User's profile names
     * @param userPermissionSets User's permission set names and labels
     * @return Boolean True if banner is visible
     */
    @TestVisible
    private static Boolean isBannerVisible(
        Banner_Config__mdt banner,
        Set<String> userProfileNames,
        Set<String> userPermissionSets
    ) {
        Boolean profileMatch = matchesProfile(banner.Allowed_Profiles__c, userProfileNames);
        Boolean permissionMatch = matchesPermissionSet(banner.Allow_Permission_Sets__c, userPermissionSets);
        return profileMatch || permissionMatch;
    }

    /**
     * @description Checks if user's profile matches allowed profiles
     * Case-insensitive matching, supports comma and semicolon delimiters
     * @param allowedProfilesStr Comma or semicolon separated list of allowed profiles
     * @param userProfileNames User's profile names
     * @return Boolean True if profile matches
     */
    @TestVisible
    private static Boolean matchesProfile(String allowedProfilesStr, Set<String> userProfileNames) {
        if (String.isBlank(allowedProfilesStr)) {
            return false;
        }

        String profilesStr = allowedProfilesStr.replace(';', ',');
        List<String> allowedProfiles = profilesStr.split(',');

        for (String profile : allowedProfiles) {
            String trimmedProfile = profile.trim();
            if (String.isNotBlank(trimmedProfile) && matchesAny(trimmedProfile, userProfileNames)) {
                return true;
            }
        }
        return false;
    }

    /**
     * @description Checks if user's permission sets match allowed permission sets
     * Case-insensitive matching, supports comma and semicolon delimiters
     * @param allowedPermSetsStr Comma or semicolon separated list of allowed permission sets
     * @param userPermissionSets User's permission set names and labels
     * @return Boolean True if permission set matches
     */
    @TestVisible
    private static Boolean matchesPermissionSet(String allowedPermSetsStr, Set<String> userPermissionSets) {
        if (String.isBlank(allowedPermSetsStr)) {
            return false;
        }

        String permSetsStr = allowedPermSetsStr.replace(';', ',');
        List<String> allowedPermSets = permSetsStr.split(',');

        for (String permSet : allowedPermSets) {
            String trimmedPermSet = permSet.trim();
            if (String.isNotBlank(trimmedPermSet) && matchesAny(trimmedPermSet, userPermissionSets)) {
                return true;
            }
        }
        return false;
    }

    /**
     * @description Checks if a trimmed value matches any value in the set (case-insensitive)
     * @param trimmedValue Value to match
     * @param valueSet Set of values to match against
     * @return Boolean True if match found
     */
    @TestVisible
    private static Boolean matchesAny(String trimmedValue, Set<String> valueSet) {
        for (String value : valueSet) {
            if (value != null && value.equalsIgnoreCase(trimmedValue)) {
                return true;
            }
        }
        return false;
    }
}
