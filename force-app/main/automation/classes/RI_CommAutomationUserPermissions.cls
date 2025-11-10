/**
 * @description Utility class to determine user permissions for Communication Automation role selection
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_CommAutomationUserPermissions {
    /**
     * @description Wrapper class for user role permissions
     */
    public class UserRolePermissions {
        @AuraEnabled
        public Boolean canSelectAllRoles { get; set; }
        @AuraEnabled
        public Boolean canSelectAgencyRoles { get; set; }
        @AuraEnabled
        public Boolean canSelectOwner { get; set; }
        @AuraEnabled
        public List<String> availableRoles { get; set; }
        @AuraEnabled
        public String defaultRole { get; set; }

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

            // Step 2: Agency Managers can see automations from all their agency members
            if (isAgencyManager(currentUserId)) {
                return new List<Id>(getAgencyMemberUserIds(currentUserId));
            }

            // Step 3: Regular users can only see their own automations
            ownerIds.add(currentUserId);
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
    private static Set<Id> getAgencyMemberUserIds(Id managerId) {
        Set<Id> userIds = new Set<Id>();

        try {
            // Find the manager's agency membership
            List<Agency_Member__c> managerMemberships = [
                SELECT Agency__c
                FROM Agency_Member__c
                WHERE User__c = :managerId AND Active_Status__c = 'true'
                LIMIT 1
            ];

            if (managerMemberships.isEmpty()) {
                userIds.add(managerId);
                return userIds;
            }

            Id agencyId = managerMemberships[0].Agency__c;

            // Get all active members of this agency
            List<Agency_Member__c> agencyMembers = [
                SELECT User__c
                FROM Agency_Member__c
                WHERE Agency__c = :agencyId AND Active_Status__c = 'true' AND User__c != NULL
            ];

            for (Agency_Member__c member : agencyMembers) {
                userIds.add(member.User__c);
            }
        } catch (Exception e) {
            Logger.error('Error getting agency member user IDs: ' + e.getMessage(), e);
            userIds.add(managerId);
        }

        return userIds;
    }

    /**
     * @description Checks if the current user has System Administrator profile
     * @return Boolean True if user is System Administrator
     */
    private static Boolean isSystemAdministrator() {
        try {
            User currentUser = [
                SELECT Profile.Name
                FROM User
                WHERE Id = :UserInfo.getUserId()
                LIMIT 1
            ];

            return currentUser.Profile.Name == 'System Administrator';
        } catch (Exception e) {
            Logger.error('Error checking System Administrator profile: ' + e.getMessage(), e);
            return false;
        }
    }

    /**
     * @description Checks if the user is an Agency Manager
     * @param userId The user ID to check
     * @return Boolean True if user is an Agency Manager
     */
    private static Boolean isAgencyManager(Id userId) {
        try {
            // Check if Agency_Member__c object is accessible
            if (!Schema.sObjectType.Agency_Member__c.isAccessible()) {
                return false;
            }

            // Step 1: Find the Agency_Member__c record for this user
            List<Agency_Member__c> userMemberships = [
                SELECT
                    Id,
                    Agency__c,
                    Employee_Record_Account__c,
                    Agency__r.Agency_Manager__c,
                    Agency__r.Agency_Owner_Name__c
                FROM Agency_Member__c
                WHERE User__c = :userId AND Active_Status__c = 'true'
                LIMIT 1
            ];

            if (userMemberships.isEmpty()) {
                return false;
            }

            Agency_Member__c userMembership = userMemberships[0];

            // Step 2: Check if this user is the agency manager
            // Compare Employee_Record_Account__c with Agency__c.Agency_Manager__c
            if (
                userMembership.Employee_Record_Account__c == userMembership.Agency__r.Agency_Manager__c ||
                userMembership.Employee_Record_Account__c == userMembership.Agency__r.Agency_Owner_Name__c
            ) {
                return true;
            }

            return false;
        } catch (Exception e) {
            Logger.error('Error checking Agency Manager status: ' + e.getMessage(), e);
            return false;
        }
    }
}
