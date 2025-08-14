/**
 * @description       : Cache for Profile records based on various criteria
 * @author            : Ranjan Koirala
 * @group             : Utility Classes
 * @last modified on  : 07-17-2025
 * @last modified by  : Ranjan Koirala
 **/
public with sharing class UTILS_ProfileCache {
    // Static cache for current transaction (fastest access)
    private static Map<Id, String> profileMapById = new Map<Id, String>();
    private static Map<String, Id> profileMapByName = new Map<String, Id>();

    // Platform Cache keys
    private static final String CACHE_PARTITION_NAME = 'local.profilecache';
    private static final String PROFILES_BY_ID_KEY = 'profilesById';
    private static final String PROFILES_BY_NAME_KEY = 'profilesByName';
    private static final Integer CACHE_TTL_SECONDS = 43200; // 12 hours

    // Cache control flags
    private static Boolean isStaticCacheLoaded = false;
    private static Boolean isPlatformCacheEnabled = true;

    /**
     * @description Get Map<Id, String> for all Profiles
     * @return Map<Id, String> The Map of Profile IDs by Name
     */
    public static Map<Id, String> getProfilesById() {
        if (profileMapById.isEmpty()) {
            loadProfiles();
        }
        return profileMapById;
    }

    /**
     * @description Get Map<String, Id> for all Profiles
     * @return Map<String, Id> The Map of Profile Names by ID
     */
    public static Map<String, Id> getProfilesByName() {
        if (profileMapByName.isEmpty()) {
            loadProfiles();
        }
        return profileMapByName;
    }

    /**
     * @description Get Profile Name by ID
     * @param profileId The Profile ID
     * @return String The Profile Name, or null if not found
     */
    public static String getProfileNameById(Id profileId) {
        if (profileMapById.isEmpty()) {
            loadProfiles();
        }
        return profileMapById.get(profileId);
    }

    /**
     * @description Get Profile ID by Name
     * @param profileName The Profile Name
     * @return Id The Profile ID, or null if not found
     */
    public static Id getProfileIdByName(String profileName) {
        if (profileMapByName.isEmpty()) {
            loadProfiles();
        }
        return profileMapByName.get(profileName);
    }

    /**
     * @description Get current user's Profile Name
     * @return String The current user's Profile Name
     */
    public static String getCurrentUserProfileName() {
        Id currentUserProfileId = UserInfo.getProfileId();
        return getProfileNameById(currentUserProfileId);
    }

    /**
     * @description Get current user's Profile ID
     * @return Id The current user's Profile ID
     */
    public static Id getCurrentUserProfileId() {
        return UserInfo.getProfileId();
    }

    /**
     * @description Clear all caches (static and platform cache)
     */
    public static void clearCache() {
        profileMapById.clear();
        profileMapByName.clear();
        isStaticCacheLoaded = false;

        if (isPlatformCacheEnabled) {
            try {
                Cache.OrgPartition orgPart = new Cache.OrgPartition(CACHE_PARTITION_NAME);
                if (orgPart != null) {
                    orgPart.remove(PROFILES_BY_ID_KEY);
                    orgPart.remove(PROFILES_BY_NAME_KEY);
                }
            } catch (Exception e) {
                Logger.warn('Failed to clear platform cache: ' + e.getMessage());
            }
        }
    }

    /**
     * @description Enable or disable platform cache usage
     * @param enabled Whether to enable platform cache
     */
    public static void setPlatformCacheEnabled(Boolean enabled) {
        isPlatformCacheEnabled = enabled;
    }

    /**
     * @description Internal method to load and cache Profiles
     */
    private static void loadProfiles() {
        // Try to load from platform cache first (if enabled and not already loaded)
        if (isPlatformCacheEnabled && !isStaticCacheLoaded) {
            if (loadFromPlatformCache()) {
                isStaticCacheLoaded = true;
                return;
            }
        }

        // Load from database and cache
        loadFromDatabase();
        isStaticCacheLoaded = true;
    }

    /**
     * @description Load profiles from platform cache
     * @return Boolean True if successfully loaded from cache
     */
    private static Boolean loadFromPlatformCache() {
        try {
            Cache.OrgPartition orgPart = new Cache.OrgPartition(CACHE_PARTITION_NAME);
            if (orgPart != null) {
                Map<Id, String> cachedById = (Map<Id, String>) orgPart.get(PROFILES_BY_ID_KEY);
                Map<String, Id> cachedByName = (Map<String, Id>) orgPart.get(PROFILES_BY_NAME_KEY);

                if (cachedById != null && cachedByName != null && !cachedById.isEmpty()) {
                    profileMapById.putAll(cachedById);
                    profileMapByName.putAll(cachedByName);
                    return true;
                }
            }
        } catch (Exception e) {
            Logger.warn('Failed to load from platform cache: ' + e.getMessage());
        }
        return false;
    }

    /**
     * @description Load profiles from database and cache them
     */
    private static void loadFromDatabase() {
        if (Schema.sObjectType.Profile.isAccessible()) {
            // Query all profiles
            List<Profile> profiles = [SELECT Id, Name FROM Profile WHERE Name != NULL ORDER BY Name ASC];

            // Populate maps
            for (Profile profile : profiles) {
                profileMapById.put(profile.Id, profile.Name);
                profileMapByName.put(profile.Name, profile.Id);
            }

            // Store in platform cache if enabled
            if (isPlatformCacheEnabled) {
                storeInPlatformCache();
            }
        }
    }

    /**
     * @description Store profiles in platform cache
     */
    private static void storeInPlatformCache() {
        try {
            Cache.OrgPartition orgPart = new Cache.OrgPartition(CACHE_PARTITION_NAME);
            if (orgPart != null) {
                orgPart.put(PROFILES_BY_ID_KEY, profileMapById, CACHE_TTL_SECONDS);
                orgPart.put(PROFILES_BY_NAME_KEY, profileMapByName, CACHE_TTL_SECONDS);
            }
        } catch (Exception e) {
            Logger.warn('Failed to store in platform cache: ' + e.getMessage());
        }
    }
}
