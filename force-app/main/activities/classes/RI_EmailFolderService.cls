/**
 * @description       : Service class for email folder operations. Handles folder retrieval and filtering.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-23-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_EmailFolderService {

    /**
     * @description : Fetches email folders accessible to the current user, filtered for Public and Private folders only.
     * @return List<RI_EmailFolderDto> - List of email folders with Id and Name, filtered for Public/Private folders.
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_EmailFolderDto> getEmailFolders() {
        if (!hasRequiredPermissions()) {
            throw new AuraHandledException('You do not have access to EmailTemplate or UserRecordAccess records');
        }

        Id userId = UserInfo.getUserId();
        Map<Id, String> folderIdAndNameMap = getFolderIdToNameMap();
        Map<Id, UserRecordAccess> folderAccessMap = getUserFolderAccess(userId, folderIdAndNameMap.keySet());

        return buildFilteredFolderList(folderAccessMap, folderIdAndNameMap);
    }

    /**
     * @description : Helper method to determine if a folder is Public or Private.
     * @param folderName The name of the folder to check.
     * @return Boolean True if the folder is Public, Private, or Mortgage (business critical).
     */
    private static Boolean isPublicOrPrivateFolder(String folderName) {
        if (String.isBlank(folderName)) {
            return false;
        }

        String lowerFolderName = folderName.toLowerCase();
        return lowerFolderName.contains('public') ||
               lowerFolderName.contains('private') ||
               lowerFolderName.contains('mortgage'); // Keep mortgage as it's business critical
    }

    /**
     * @description : Checks if user has required permissions for folder operations.
     * @return Boolean True if user has required permissions.
     */
    private static Boolean hasRequiredPermissions() {
        return Schema.sObjectType.EmailTemplate.isAccessible() &&
               Schema.sObjectType.UserRecordAccess.isAccessible();
    }

    /**
     * @description : Gets a map of folder IDs to folder names from active email templates.
     * @return Map<Id, String> Map of folder ID to folder name.
     */
    private static Map<Id, String> getFolderIdToNameMap() {
        List<EmailTemplate> allEmailTemplates = [
            SELECT FolderId, FolderName
            FROM EmailTemplate
            WHERE IsActive = true
            ORDER BY FolderName
        ];

        Map<Id, String> folderIdAndNameMap = new Map<Id, String>();
        for (EmailTemplate template : allEmailTemplates) {
            if (!folderIdAndNameMap.containsKey(template.FolderId)) {
                folderIdAndNameMap.put(template.FolderId, template.FolderName);
            }
        }
        return folderIdAndNameMap;
    }

    /**
     * @description : Gets user access to folders.
     * @param userId The user ID to check access for.
     * @param folderIds The set of folder IDs to check access for.
     * @return Map<Id, UserRecordAccess> Map of folder ID to user access record.
     */
    private static Map<Id, UserRecordAccess> getUserFolderAccess(Id userId, Set<Id> folderIds) {
        return new Map<Id, UserRecordAccess>([
            SELECT RecordId, HasReadAccess
            FROM UserRecordAccess
            WHERE UserId = :userId AND RecordId IN :folderIds
        ]);
    }

    /**
     * @description : Builds the filtered list of email folders.
     * @param folderAccessMap Map of folder access records.
     * @param folderIdAndNameMap Map of folder ID to folder name.
     * @return List<RI_EmailFolderDto> Filtered list of email folders.
     */
    private static List<RI_EmailFolderDto> buildFilteredFolderList(
        Map<Id, UserRecordAccess> folderAccessMap,
        Map<Id, String> folderIdAndNameMap
    ) {
        List<RI_EmailFolderDto> emailFolderDtos = new List<RI_EmailFolderDto>();

        for (Id folderId : folderAccessMap.keySet()) {
            if (folderAccessMap.get(folderId).HasReadAccess) {
                String folderName = folderIdAndNameMap.get(folderId);
                if (isPublicOrPrivateFolder(folderName)) {
                    emailFolderDtos.add(new RI_EmailFolderDto(folderId, folderName));
                }
            }
        }

        emailFolderDtos.sort();
        return emailFolderDtos;
    }
}