/**
 * @description       : Cache for PermissionSet records based on various criteria
 * @author            : Ranjan Koirala
 * @group             : Utility Classes
 * @last modified on  : 12-10-2025
 * @last modified by  : Ranjan Koirala
 **/
public with sharing class UTILS_PermissionSetCache {
    // Static cache for current transaction (fastest access)
    private static Map<Id, String> permissionSetMapById = new Map<Id, String>();
    private static Map<String, Id> permissionSetMapByName = new Map<String, Id>();

    // User permission set assignment cache (per transaction)
    private static Set<String> currentUserPermissionSetNames;

    // Platform Cache keys
    private static final String CACHE_PARTITION_NAME = 'local.permissionsetcache';
    private static final String PERMISSIONSETS_BY_ID_KEY = 'permissionSetsById';
    private static final String PERMISSIONSETS_BY_NAME_KEY = 'permissionSetsByName';
    private static final Integer CACHE_TTL_SECONDS = 43200; // 12 hours

    // Cache control flags
    private static Boolean isStaticCacheLoaded = false;
    private static Boolean isPlatformCacheEnabled = true;

    /**
     * @description Get Map<Id, PermissionSet> for all PermissionSets
     * @return Map<Id, PermissionSet> The Map of PermissionSet IDs by Name
     */
    public static Map<Id, String> getPermissionSetsById() {
        if (permissionSetMapById.isEmpty()) {
            loadPermissionSets();
        }
        return permissionSetMapById;
    }

    /**
     * @description Get Map<Name, Id> for all PermissionSets
     * @return Map<String, Id> The Map of PermissionSet IDs by Name
     */
    public static Map<String, Id> getPermissionSetIdsByName() {
        if (permissionSetMapByName.isEmpty()) {
            loadPermissionSets();
        }
        return permissionSetMapByName;
    }

    /**
     * @description Get PermissionSet Id by Name
     * @param permissionSetName The Name of the PermissionSet to get
     * @return Id The ID of the PermissionSet
     */
    public static Id getPermissionSetId(String permissionSetName) {
        return getPermissionSetIdsByName().get(permissionSetName);
    }

    /**
     * @description Get PermissionSet by Id
     * @param permissionSetId The Id of the PermissionSet to get
     * @return String The PermissionSet record
     */
    public static String getPermissionSetById(Id permissionSetId) {
        return getPermissionSetsById().get(permissionSetId);
    }

    /**
     * @description Get PermissionSet by Name
     * @param permissionSetName The Name of the PermissionSet to get
     * @return String The PermissionSet record
     */
    public static String getPermissionSetByName(String permissionSetName) {
        Id permissionSetId = getPermissionSetId(permissionSetName);
        return permissionSetId != null ? getPermissionSetById(permissionSetId) : null;
    }

    /**
     * @description Check if the current user has a specific permission set assigned.
     *              Results are cached per transaction to avoid repeated queries.
     * @param permissionSetName The Name of the PermissionSet to check
     * @return Boolean True if the current user has the permission set assigned
     */
    public static Boolean currentUserHasPermissionSet(String permissionSetName) {
        if (String.isBlank(permissionSetName)) {
            return false;
        }
        loadCurrentUserPermissionSets();
        return currentUserPermissionSetNames.contains(permissionSetName);
    }

    /**
     * @description Get all permission set names assigned to the current user.
     *              Results are cached per transaction.
     * @return Set<String> Set of permission set names assigned to the current user
     */
    public static Set<String> getCurrentUserPermissionSetNames() {
        loadCurrentUserPermissionSets();
        return currentUserPermissionSetNames;
    }

    /**
     * @description Load current user's permission set assignments into cache
     */
    private static void loadCurrentUserPermissionSets() {
        if (currentUserPermissionSetNames != null) {
            return;
        }

        currentUserPermissionSetNames = new Set<String>();

        if (!Schema.sObjectType.PermissionSetAssignment.isAccessible()) {
            return;
        }

        for (PermissionSetAssignment psa : [
            SELECT PermissionSet.Name
            FROM PermissionSetAssignment
            WHERE AssigneeId = :UserInfo.getUserId() AND PermissionSet.Name != NULL
        ]) {
            currentUserPermissionSetNames.add(psa.PermissionSet.Name);
        }
    }

    /**
     * @description Clear all caches (static and platform cache)
     */
    public static void clearCache() {
        permissionSetMapById.clear();
        permissionSetMapByName.clear();
        currentUserPermissionSetNames = null;
        isStaticCacheLoaded = false;

        if (isPlatformCacheEnabled) {
            try {
                Cache.OrgPartition orgPart = new Cache.OrgPartition(CACHE_PARTITION_NAME);
                if (orgPart != null) {
                    orgPart.remove(PERMISSIONSETS_BY_ID_KEY);
                    orgPart.remove(PERMISSIONSETS_BY_NAME_KEY);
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
     * @description Internal method to load and cache PermissionSets
     */
    private static void loadPermissionSets() {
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
     * @description Load permission sets from platform cache
     * @return Boolean True if successfully loaded from cache
     */
    private static Boolean loadFromPlatformCache() {
        try {
            Cache.OrgPartition orgPart = new Cache.OrgPartition(CACHE_PARTITION_NAME);
            if (orgPart != null) {
                Map<Id, String> cachedById = (Map<Id, String>) orgPart.get(PERMISSIONSETS_BY_ID_KEY);
                Map<String, Id> cachedByName = (Map<String, Id>) orgPart.get(PERMISSIONSETS_BY_NAME_KEY);

                if (cachedById != null && cachedByName != null && !cachedById.isEmpty()) {
                    permissionSetMapById.putAll(cachedById);
                    permissionSetMapByName.putAll(cachedByName);
                    return true;
                }
            }
        } catch (Exception e) {
            Logger.warn('Failed to load from platform cache: ' + e.getMessage());
        }
        return false;
    }

    /**
     * @description Load permission sets from database and cache them
     */
    private static void loadFromDatabase() {
        // Initialize maps
        Map<Id, String> idMap = new Map<Id, String>();
        Map<String, Id> nameMap = new Map<String, Id>();

        if (Schema.sObjectType.PermissionSet.isAccessible()) {
            for (PermissionSet ps : [SELECT Id, Name FROM PermissionSet WHERE Name != NULL ORDER BY Name ASC]) {
                idMap.put(ps.Id, ps.Name);
                nameMap.put(ps.Name, ps.Id);
            }
        }

        permissionSetMapById.putAll(idMap);
        permissionSetMapByName.putAll(nameMap);

        // Store in platform cache if enabled
        if (isPlatformCacheEnabled) {
            storeInPlatformCache();
        }
    }

    /**
     * @description Store permission sets in platform cache
     */
    private static void storeInPlatformCache() {
        try {
            Cache.OrgPartition orgPart = new Cache.OrgPartition(CACHE_PARTITION_NAME);
            if (orgPart != null) {
                orgPart.put(PERMISSIONSETS_BY_ID_KEY, permissionSetMapById, CACHE_TTL_SECONDS);
                orgPart.put(PERMISSIONSETS_BY_NAME_KEY, permissionSetMapByName, CACHE_TTL_SECONDS);
            }
        } catch (Exception e) {
            Logger.warn('Failed to store in platform cache: ' + e.getMessage());
        }
    }
}
