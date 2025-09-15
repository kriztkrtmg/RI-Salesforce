/**
 * @description Helper class for UW Owner operations - handles complex business logic
 * @author Sumee
 * @group Underwriting
 * @last modified on 15-09-2025
 * @last modified by Sumee
 */
public with sharing class RI_UWOwnerHelper {
    /**
     * @description Get the owner user from submission record
     * @param recordId The record ID
     * @return The owner user or null
     */
    public static User getOwnerUserFromRecord(String recordId) {
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            return null;
        }

        List<Underwriting_Submission__c> submissions = [
            SELECT UW_Owner__c, UW_Owner__r.Name, UW_Owner__r.Email, UW_Owner__r.Id, OwnerId
            FROM Underwriting_Submission__c
            WHERE Id = :recordId
            LIMIT 1
        ];

        if (submissions.isEmpty()) {
            return null;
        }

        Underwriting_Submission__c submission = submissions[0];

        if (submission.UW_Owner__c != null) {
            return submission.UW_Owner__r;
        }

        if (submission.OwnerId != null && isUser(submission.OwnerId)) {
            if (!Schema.sObjectType.User.isAccessible()) {
                return null;
            }

            List<User> ownerUsers = [
                SELECT Id, Name, Email
                FROM User
                WHERE Id = :submission.OwnerId
                LIMIT 1
            ];
            return ownerUsers.isEmpty() ? null : ownerUsers[0];
        }

        return null;
    }

    /**
     * @description Checks if the given ID belongs to a User (not a Queue or Group)
     * @param userId The ID to check
     * @return True if the ID belongs to a User
     */
    public static Boolean isUser(Id userId) {
        if (userId == null) {
            return false;
        }

        try {
            return userId.getSObjectType() == Schema.User.SObjectType;
        } catch (Exception e) {
            Logger.error('Error checking if ID is a user: ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Get the set of underwriter permission set names
     * @return Set of permission set names
     */
    public static Set<String> getUnderwriterPermissionSetNames() {
        Set<String> permissionSetNames = new Set<String>{
            'RNG_Underwriter_Queue',
            'RNG Underwriter Queue',
            'RNG_UnderwriterQueue'
        };

        if (!Schema.sObjectType.PermissionSet.isAccessible()) {
            return permissionSetNames;
        }

        List<PermissionSet> underwriterPermissionSets = [
            SELECT Id, Name
            FROM PermissionSet
            WHERE Name LIKE '%Underwriter%'
        ];

        for (PermissionSet ps : underwriterPermissionSets) {
            permissionSetNames.add(ps.Name);
        }

        return permissionSetNames;
    }

    /**
     * @description Query users with underwriter permissions
     * @param searchPattern The search pattern
     * @param permissionSetNames The permission set names
     * @return List of matching users
     */
    public static List<User> queryUnderwriterUsers(String searchPattern, Set<String> permissionSetNames) {
        if (!Schema.sObjectType.User.isAccessible() || !Schema.sObjectType.PermissionSetAssignment.isAccessible()) {
            return new List<User>();
        }

        return [
            SELECT Id, Name, Email, Title
            FROM User
            WHERE
                IsActive = TRUE
                AND Id IN (
                    SELECT AssigneeId
                    FROM PermissionSetAssignment
                    WHERE PermissionSet.Name IN :permissionSetNames
                )
                AND (Name LIKE :searchPattern
                OR Email LIKE :searchPattern)
            ORDER BY Name
            LIMIT 50
        ];
    }

    /**
     * @description Validate the update request parameters
     * @param recordId The record ID to validate
     */
    public static void validateUpdateRequest(String recordId) {
        if (String.isBlank(recordId)) {
            throw new AuraHandledException('Record ID is required');
        }

        if (!RI_UWOwnerController.hasUWAdminAccess()) {
            throw new AuraHandledException('You do not have permission to change the UW Owner');
        }
    }

    /**
     * @description Perform the actual owner update
     * @param recordId The record ID
     * @param newOwnerId The new owner ID
     */
    public static void performOwnerUpdate(String recordId, Id newOwnerId) {
        if (
            !Schema.sObjectType.Underwriting_Submission__c.isAccessible() ||
            !Schema.sObjectType.Underwriting_Submission__c.isUpdateable()
        ) {
            RI_ExceptionUtils.throwAuraHandledException('Insufficient permissions to update record');
        }

        List<Underwriting_Submission__c> currentSubmissions = [
            SELECT Id, UW_Owner__c, OwnerId, Policy__c
            FROM Underwriting_Submission__c
            WHERE Id = :recordId
            LIMIT 1
        ];

        if (currentSubmissions.isEmpty()) {
            throw new AuraHandledException('Record not found');
        }

        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Id = recordId,
            UW_Owner__c = newOwnerId,
            OwnerId = newOwnerId
        );

        update submission;
    }

    /**
     * @description Perform sync if conditions are met
     * @param recordId The record ID
     * @return Boolean indicating if sync was performed
     */
    public static Boolean performSyncIfNeeded(String recordId) {
        if (
            !Schema.sObjectType.Underwriting_Submission__c.isAccessible() ||
            !Schema.sObjectType.Underwriting_Submission__c.isUpdateable()
        ) {
            return false;
        }

        List<Underwriting_Submission__c> submissions = [
            SELECT Id, OwnerId, UW_Owner__c
            FROM Underwriting_Submission__c
            WHERE Id = :recordId
            LIMIT 1
        ];

        if (submissions.isEmpty()) {
            return false;
        }

        Underwriting_Submission__c submission = submissions[0];

        if (submission.OwnerId == null || !isUser(submission.OwnerId) || submission.UW_Owner__c == submission.OwnerId) {
            return false;
        }

        submission.UW_Owner__c = submission.OwnerId;
        update submission;
        return true;
    }
}
