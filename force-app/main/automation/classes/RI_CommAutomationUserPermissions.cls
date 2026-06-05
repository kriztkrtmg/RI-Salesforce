/**
 * @description Utility class to determine user permissions for Communication Automation role selection
 * @author Renegade
 * @date 2025
 */
@SuppressWarnings(
    'PMD.CyclomaticComplexity, PMD.StdCyclomaticComplexity, PMD.CyclomaticComplexity, PMD.CognitiveComplexity'
)
public with sharing class RI_CommAutomationUserPermissions {
    /**
     * @description Cache of userIds mapped to their System Administrator status for reuse.
     */
    private static Map<Id, Boolean> adminProfileCache = new Map<Id, Boolean>();

    /**
     * @description Cache of userIds mapped to their Agency Manager status. Mirrors
     * adminProfileCache; collapses the per-automation SOQL in the onboarding loop.
     */
    private static Map<Id, Boolean> agencyManagerCache = new Map<Id, Boolean>();

    /**
     * @description Wrapper class for user role permissions
     */

    public class UserRolePermissions {
        /** @description Whether the user can select all role options. */
        @AuraEnabled
        public Boolean canSelectAllRoles { get; set; }
        /** @description Whether the user can select agency-level roles. */
        @AuraEnabled
        public Boolean canSelectAgencyRoles { get; set; }
        /** @description Whether the user can select themselves as owner. */
        @AuraEnabled
        public Boolean canSelectOwner { get; set; }
        /** @description List of role values available to the user. */
        @AuraEnabled
        public List<String> availableRoles { get; set; }
        /** @description Default role value that should be preselected. */
        @AuraEnabled
        public String defaultRole { get; set; }

        /** @description Constructor to initialize the permissions object. */
        public UserRolePermissions() {
            this.canSelectAllRoles = false;
            this.canSelectAgencyRoles = false;
            this.canSelectOwner = false;
            this.availableRoles = new List<String>();
            this.defaultRole = 'Producer';
        }
    }

    /**
     * @description Gets the role permissions for the current user
     * @return UserRolePermissions The permissions object
     */
    @AuraEnabled(cacheable=true)
    public static UserRolePermissions getUserRolePermissions() {
        UserRolePermissions permissions = new UserRolePermissions();

        try {
            Id currentUserId = UserInfo.getUserId();

            // Step 1: Check if user is System Administrator
            if (isSystemAdministrator()) {
                permissions.canSelectAllRoles = true;
                permissions.canSelectOwner = true;
                permissions.availableRoles = new List<String>{ 'Admin', 'Agency Manager', 'Agency Member', 'Producer' };
                permissions.defaultRole = 'Producer';
                return permissions;
            }

            // Step 2: Check if user is Agency Manager
            if (isAgencyManager(currentUserId)) {
                permissions.canSelectAgencyRoles = true;
                permissions.canSelectOwner = false;
                permissions.availableRoles = new List<String>{ 'Agency Manager', 'Agency Member', 'Producer' };
                permissions.defaultRole = 'Producer';
                return permissions;
            }

            // Step 3: Default to Producer only
            permissions.canSelectAllRoles = false;
            permissions.canSelectAgencyRoles = false;
            permissions.canSelectOwner = false;
            permissions.availableRoles = new List<String>{ 'Producer' };
            permissions.defaultRole = 'Producer';
        } catch (Exception e) {
            Logger.error('Error getting user role permissions: ' + e.getMessage(), e);
            // Return default (Producer only) on error
        }

        return permissions;
    }

    /**
     * @description Gets the list of owner IDs whose automations the current user can view
     * @return List<Id> List of owner IDs (empty list means show all)
     */
    @AuraEnabled(cacheable=true)
    public static List<Id> getVisibleOwnerIds() {
        List<Id> ownerIds = new List<Id>();

        try {
            Id currentUserId = UserInfo.getUserId();

            // Step 1: System Administrators can see all automations
            if (isSystemAdministrator()) {
                return new List<Id>(); // Empty list means "no filter" - show all
            }

            // Step 2: Agency Managers/Owners can see:
            // - Their own automations
            // - Automations assigned to them
            // - Automations created by their agency members
            if (isAgencyManager(currentUserId)) {
                Set<Id> visibleUserIds = getAgencyMemberUserIds(currentUserId);
                // Also include automations assigned to the manager
                visibleUserIds.add(currentUserId);
                return new List<Id>(visibleUserIds);
            }

            // Step 3: Regular users can see:
            // - All Custom automations created by admins
            // - Their own automations
            // Note: Standard admin automations are handled separately in query
            ownerIds.add(currentUserId);

            // Also allow regular users who are agency members to see automations
            // owned by their agency manager/owner so they can subscribe to those
            // agency-level automations.
            Set<Id> managerUserIds = getAgencyManagerUserIdsForMember(currentUserId);
            if (!managerUserIds.isEmpty()) {
                ownerIds.addAll(managerUserIds);
            }
        } catch (Exception e) {
            Logger.error('Error getting visible owner IDs: ' + e.getMessage(), e);
            // Default to current user only on error
            ownerIds.add(UserInfo.getUserId());
        }

        return ownerIds;
    }

    /**
     * @description Gets all user IDs for members of an agency manager's agency
     * @param managerId The agency manager's user ID
     * @return Set<Id> Set of user IDs in the agency
     */
    @TestVisible
    private static Set<Id> getAgencyMemberUserIds(Id managerId) {
        Set<Id> userIds = new Set<Id>();
        if (managerId != null) {
            userIds.add(managerId);
        }

        try {
            if (!Schema.sObjectType.Agency_Member__c.isAccessible()) {
                return userIds;
            }

            // Find all agency memberships for this user where they are active
            List<Agency_Member__c> managerMemberships = [
                SELECT
                    Agency__c,
                    Employee_Record_Account__c,
                    Agency__r.Agency_Manager__c,
                    Agency__r.Agency_Owner_Name__c
                FROM Agency_Member__c
                WHERE User__c = :managerId AND Active_Status__c = 'Active'
            ];

            if (managerMemberships.isEmpty()) {
                return userIds;
            }

            Set<Id> agencyIds = new Set<Id>();
            for (Agency_Member__c membership : managerMemberships) {
                if (
                    membership.Agency__c != null &&
                    (membership.Employee_Record_Account__c == membership.Agency__r.Agency_Manager__c ||
                    membership.Employee_Record_Account__c == membership.Agency__r.Agency_Owner_Name__c)
                ) {
                    agencyIds.add(membership.Agency__c);
                }
            }

            if (agencyIds.isEmpty()) {
                return userIds;
            }

            // Get all active members of this agency
            List<Agency_Member__c> agencyMembers = [
                SELECT User__c
                FROM Agency_Member__c
                WHERE Agency__c IN :agencyIds AND Active_Status__c = 'Active' AND User__c != NULL
            ];

            for (Agency_Member__c member : agencyMembers) {
                userIds.add(member.User__c);
            }
        } catch (Exception e) {
            Logger.error('Error getting agency member user IDs: ' + e.getMessage(), e);
            if (managerId != null) {
                userIds.add(managerId);
            }
        }

        return userIds;
    }

    /**
     * @description Gets the user IDs for agency managers/owners associated with the
     *              agencies where the specified user is an active member. This allows
     *              agency members to see automations owned by their agency manager/owner.
     * @param memberUserId The member's User Id
     * @return Set<Id> Set of manager/owner User Ids
     */
    @TestVisible
    @SuppressWarnings('PMD.CognitiveComplexity, PMD.ApexCRUDViolation')
    private static Set<Id> getAgencyManagerUserIdsForMember(Id memberUserId) {
        Set<Id> managerUserIds = new Set<Id>();

        try {
            if (memberUserId == null) {
                return managerUserIds;
            }

            // Find active agency memberships for this user
            List<Agency_Member__c> memberships = [
                SELECT Agency__c, Agency__r.Agency_Manager__c, Agency__r.Agency_Owner_Name__c
                FROM Agency_Member__c
                WHERE User__c = :memberUserId AND Active_Status__c = 'Active'
            ];

            if (memberships.isEmpty()) {
                return managerUserIds;
            }

            // Collect agency manager/owner employee accounts
            Set<Id> managerAccountIds = new Set<Id>();
            for (Agency_Member__c membership : memberships) {
                if (membership.Agency__r != null) {
                    if (membership.Agency__r.Agency_Manager__c != null) {
                        managerAccountIds.add(membership.Agency__r.Agency_Manager__c);
                    }
                    if (membership.Agency__r.Agency_Owner_Name__c != null) {
                        managerAccountIds.add(membership.Agency__r.Agency_Owner_Name__c);
                    }
                }
            }

            if (managerAccountIds.isEmpty()) {
                return managerUserIds;
            }

            // Map those employee accounts back to their producer user records
            List<Account> managerAccounts = [
                SELECT Id, VRNA__Producers_User_Record__c
                FROM Account
                WHERE Id IN :managerAccountIds AND VRNA__Producers_User_Record__c != NULL
            ];

            for (Account acc : managerAccounts) {
                managerUserIds.add(acc.VRNA__Producers_User_Record__c);
            }
        } catch (Exception e) {
            Logger.error('Error getting agency manager user IDs for member: ' + e.getMessage(), e);
        }

        return managerUserIds;
    }

    /**
     * @description Checks if the current user has System Administrator profile
     * @return Boolean True if user is System Administrator
     */
    public static Boolean isSystemAdministrator() {
        return isSystemAdministratorUser(UserInfo.getUserId());
    }

    /**
     * @description Checks if the specified user has the System Administrator profile.
     *              Uses a simple cache to avoid repeated queries.
     * @param userId The user Id to evaluate.
     * @return Boolean True if the user has the System Administrator profile.
     */
    public static Boolean isSystemAdministratorUser(Id userId) {
        try {
            if (userId == null || !Schema.sObjectType.User.isAccessible()) {
                return false;
            }

            if (adminProfileCache.containsKey(userId)) {
                return adminProfileCache.get(userId);
            }

            User usr = [
                SELECT Profile.Name
                FROM User
                WHERE Id = :userId
                LIMIT 1
            ];

            Boolean isAdmin = usr.Profile.Name == 'System Administrator';
            adminProfileCache.put(userId, isAdmin);
            return isAdmin;
        } catch (Exception e) {
            Logger.error('Error checking System Administrator profile for user ' + userId + ': ' + e.getMessage(), e);
            return false;
        }
    }

    /**
     * @description Checks if the user is an Agency Manager
     * @param userId The user ID to check
     * @return Boolean True if user is an Agency Manager
     */
    public static Boolean isAgencyManager(Id userId) {
        try {
            if (userId != null && agencyManagerCache.containsKey(userId)) {
                return agencyManagerCache.get(userId);
            }

            // Prefer Agency_Member__c when accessible; otherwise fall back to Agency__c-based check.
            Boolean hasAgencyMemberAccess = Schema.sObjectType.Agency_Member__c.isAccessible();
            Logger.info('isAgencyManager - Agency_Member__c accessible = ' + hasAgencyMemberAccess);

            if (hasAgencyMemberAccess) {
                // Step 1: Find all active Agency_Member__c records for this user
                // (user may belong to multiple agencies; they are a manager if they manage ANY of them)
                List<Agency_Member__c> userMemberships = [
                    SELECT
                        Id,
                        Agency__c,
                        Employee_Record_Account__c,
                        Agency__r.Agency_Manager__c,
                        Agency__r.Agency_Owner_Name__c
                    FROM Agency_Member__c
                    WHERE User__c = :userId AND Active_Status__c = 'Active'
                ];

                if (userMemberships.isEmpty()) {
                    Logger.info('isAgencyManager - no active Agency_Member__c rows for user');
                } else {
                    // Step 2: Check if this user is the agency manager/owner for ANY of their agencies
                    for (Agency_Member__c membership : userMemberships) {
                        if (
                            membership.Employee_Record_Account__c == membership.Agency__r.Agency_Manager__c ||
                            membership.Employee_Record_Account__c == membership.Agency__r.Agency_Owner_Name__c
                        ) {
                            Logger.info(
                                'isAgencyManager - user is manager/owner via Agency_Member__c for agency ' +
                                membership.Agency__c
                            );
                            if (userId != null) {
                                agencyManagerCache.put(userId, true);
                            }
                            return true;
                        }
                    }
                    Logger.info(
                        'isAgencyManager - user has Agency_Member__c rows but none where they are manager/owner'
                    );
                }
            }

            // Fallback: if Agency_Member__c is not accessible or didn't prove manager status,
            // use getUserAgencies() (which relies on Agency__c + employee account) for the
            // CURRENT user only. If they have at least one managed agency, treat as manager.
            if (userId == UserInfo.getUserId()) {
                List<Agency__c> agencies = getUserAgencies();
                Logger.info('isAgencyManager - fallback getUserAgencies() returned ' + agencies.size() + ' agencies');
                Boolean result = !agencies.isEmpty();
                agencyManagerCache.put(userId, result);
                return result;
            }

            if (userId != null) {
                agencyManagerCache.put(userId, false);
            }
            return false;
        } catch (Exception e) {
            Logger.error('Error checking Agency Manager status: ' + e.getMessage(), e);
            return false;
        }
    }

    /**
     * @description Gets the list of agencies that the current user owns or manages
     * @return List<Id> List of agency IDs the user can select
     */
    @AuraEnabled(cacheable=true)
    public static List<Agency__c> getUserAgencies() {
        List<Agency__c> agencies = new List<Agency__c>();

        try {
            if (
                !Schema.sObjectType.Agency__c.isAccessible() ||
                !Schema.sObjectType.Account.isAccessible() ||
                !Schema.sObjectType.RecordType.isAccessible()
            ) {
                return agencies;
            }

            Id currentUserId = UserInfo.getUserId();

            // Admins can access all agencies
            if (isSystemAdministrator()) {
                agencies = [
                    SELECT Id, Name
                    FROM Agency__c
                    ORDER BY Name ASC
                    LIMIT 1000
                ];
                return agencies;
            }

            // Get employee account for current user
            List<Account> employeeAccounts = [
                SELECT Id
                FROM Account
                WHERE
                    RecordType.DeveloperName IN ('Employee', 'Employee_Account')
                    AND VRNA__Producers_User_Record__c = :currentUserId
                LIMIT 1
            ];

            if (employeeAccounts.isEmpty()) {
                return agencies;
            }

            Id employeeAccountId = employeeAccounts[0].Id;

            // Get agencies where user is manager or owner
            agencies = [
                SELECT Id, Name
                FROM Agency__c
                WHERE Agency_Manager__c = :employeeAccountId OR Agency_Owner_Name__c = :employeeAccountId
                ORDER BY Name ASC
                LIMIT 1000
            ];
        } catch (Exception e) {
            Logger.error('Error getting user agencies: ' + e.getMessage(), e);
        }

        return agencies;
    }

    /**
     * @description Gets the list of producers/users in the specified agencies
     * @param agencyIds Comma-separated list of agency IDs
     * @return List<Map<String, String>> List of user options with id, name, and email
     */
    @AuraEnabled
    public static List<Map<String, String>> getAgencyProducers(String agencyIds) {
        List<Map<String, String>> producerOptions = new List<Map<String, String>>();

        try {
            if (String.isBlank(agencyIds)) {
                return producerOptions;
            }

            // Parse comma-separated IDs
            List<String> agencyIdList = agencyIds.split(',');
            Set<Id> agencyIdSet = new Set<Id>();
            for (String agencyId : agencyIdList) {
                if (String.isNotBlank(agencyId.trim())) {
                    agencyIdSet.add((Id) agencyId.trim());
                }
            }

            // Get active agency members and de-duplicate producers across agencies
            List<Agency_Member__c> members = [
                SELECT User__c, User__r.Name, User__r.Email
                FROM Agency_Member__c
                WHERE Agency__c IN :agencyIdSet AND Active_Status__c = 'Active' AND User__c != NULL
                ORDER BY User__r.Name ASC
            ];

            Set<Id> addedUserIds = new Set<Id>();
            for (Agency_Member__c member : members) {
                if (member.User__c != null && !addedUserIds.contains(member.User__c)) {
                    addedUserIds.add(member.User__c);
                    producerOptions.add(
                        new Map<String, String>{
                            'id' => member.User__c,
                            'name' => member.User__r.Name,
                            'email' => member.User__r.Email
                        }
                    );
                }
            }
        } catch (Exception e) {
            Logger.error('Error getting agency producers: ' + e.getMessage(), e);
        }

        return producerOptions;
    }
}
