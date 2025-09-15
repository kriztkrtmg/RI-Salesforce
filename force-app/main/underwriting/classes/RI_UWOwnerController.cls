/**
 * @description Controller for UW Owner LWC component - handles field operations and permission checks
 * @author Sumee
 * @group Underwriting
 * @last modified on 15-09-2025
 * @last modified by Sumee
 */
public with sharing class RI_UWOwnerController {
    /**
     * @description Check if current user has UW Admin Access permission set
     * @return True if user has the permission set
     */
    @AuraEnabled(cacheable=true)
    public static Boolean hasUWAdminAccess() {
        try {
            if (!Schema.sObjectType.PermissionSetAssignment.isAccessible()) {
                return false;
            }

            List<PermissionSetAssignment> assignments = [
                SELECT Id
                FROM PermissionSetAssignment
                WHERE AssigneeId = :UserInfo.getUserId() AND PermissionSet.Name = 'UW_Admin_Access'
                LIMIT 1
            ];

            return !assignments.isEmpty();
        } catch (Exception e) {
            Logger.error('Error checking UW Admin Access: ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Get the current UW Owner value from the record
     * @param recordId The record ID
     * @return The UW Owner user information
     */
    @AuraEnabled(cacheable=true)
    public static User getUWOwner(String recordId) {
        try {
            if (String.isBlank(recordId)) {
                return null;
            }

            return RI_UWOwnerHelper.getOwnerUserFromRecord(recordId);
        } catch (Exception e) {
            Logger.error('Error getting UW Owner: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Search for users with RNG Underwriter Queue permission
     * @param searchTerm The search term
     * @return List of matching users
     */
    @AuraEnabled(cacheable=true)
    public static List<User> searchUnderwriters(String searchTerm) {
        try {
            if (String.isBlank(searchTerm) || searchTerm.length() < 2) {
                return new List<User>();
            }

            String searchPattern = '%' + searchTerm + '%';
            Set<String> permissionSetNames = RI_UWOwnerHelper.getUnderwriterPermissionSetNames();

            return RI_UWOwnerHelper.queryUnderwriterUsers(searchPattern, permissionSetNames);
        } catch (Exception e) {
            Logger.error('Error searching underwriters: ' + e.getMessage());
            return new List<User>();
        }
    }

    /**
     * @description Update the UW Owner field
     * @param recordId The record ID
     * @param userId The new user ID
     * @return Success status
     */
    @AuraEnabled
    public static Boolean updateUWOwner(String recordId, String userId) {
        try {
            RI_UWOwnerHelper.validateUpdateRequest(recordId);
            Id newOwnerId = String.isBlank(userId) ? null : userId;
            RI_UWOwnerHelper.performOwnerUpdate(recordId, newOwnerId);
            return true;
        } catch (Exception e) {
            Logger.error('Error updating UW Owner: ' + e.getMessage());
            throw new AuraHandledException('Failed to update UW Owner: ' + e.getMessage());
        }
    }

    /**
     * @description Sync UW_Owner__c with OwnerId (called from trigger)
     * @param recordId The record ID
     * @param ownerId The OwnerId value
     */
    public static void syncWithOwnerId(String recordId, Id ownerId) {
        try {
            if (String.isBlank(recordId) || ownerId == null || !RI_UWOwnerHelper.isUser(ownerId)) {
                return;
            }

            if (!Schema.sObjectType.Underwriting_Submission__c.isUpdateable()) {
                return;
            }

            Underwriting_Submission__c submission = new Underwriting_Submission__c(
                Id = recordId,
                UW_Owner__c = ownerId
            );

            update submission;
        } catch (Exception e) {
            Logger.error('Error syncing UW Owner with OwnerId: ' + e.getMessage());
        }
    }

    /**
     * @description Sync UW_Owner__c with current OwnerId for existing records
     * @param recordId The record ID
     * @return Boolean indicating if sync was successful
     */
    @AuraEnabled
    public static Boolean syncCurrentOwner(String recordId) {
        try {
            if (String.isBlank(recordId)) {
                return false;
            }

            return RI_UWOwnerHelper.performSyncIfNeeded(recordId);
        } catch (Exception e) {
            Logger.error('Error syncing current owner: ' + e.getMessage());
            return false;
        }
    }
}
