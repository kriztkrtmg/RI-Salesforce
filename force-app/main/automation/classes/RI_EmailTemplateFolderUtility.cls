/**
 * @description Shared utility class for email template folder operations
 * Provides common methods for finding and managing email template folders
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_EmailTemplateFolderUtility {
    /**
     * @description Gets folder ID by lifecycle stage name
     * Tries exact Name match first, then normalized DeveloperName
     * @param lifecycleStage The lifecycle stage name
     * @return Id The folder ID, or null if not found
     */
    public static Id getFolderByLifecycleStage(String lifecycleStage) {
        try {
            Logger.info('getFolderByLifecycleStage called with: ' + lifecycleStage);

            if (!Schema.sObjectType.Folder.isAccessible()) {
                Logger.warn('User does not have access to Folder object');
                return null;
            }

            // First try exact Name match
            Logger.info('Attempting to find folder by exact Name: ' + lifecycleStage);
            List<Folder> folders = [
                SELECT Id, Name, DeveloperName
                FROM Folder
                WHERE Name = :lifecycleStage AND Type = 'Email'
                LIMIT 1
            ];

            if (!folders.isEmpty()) {
                Logger.info(
                    'Found folder by Name: ' +
                        folders[0].Name +
                        ' (ID: ' +
                        folders[0].Id +
                        ', DeveloperName: ' +
                        folders[0].DeveloperName +
                        ')'
                );
                return folders[0].Id;
            }

            return getPublicEmailTemplateFolderId();
        } catch (Exception e) {
            Logger.error('Error getting folder by lifecycle stage: ' + e.getMessage(), e);
            return null;
        }
    }

    /**
     * @description Gets the folder ID for the public templates folder
     * Prefers DeveloperName 'Renegade_Public_Templates', then Name 'Renegade Public Templates',
     * then any public email folder as a fallback
     * @return Id The folder ID, or null if not found
     */
    public static Id getPublicEmailTemplateFolderId() {
        try {
            if (!Schema.sObjectType.Folder.isAccessible()) {
                Logger.warn('User does not have access to Folder object');
                return null;
            }

            // Try developer name first for stability across orgs
            List<Folder> publicEmailTemplateFolders = [
                SELECT Id, Name
                FROM Folder
                WHERE Type = 'Email' AND DeveloperName = 'Renegade_Public_Templates'
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];
            if (!publicEmailTemplateFolders.isEmpty()) {
                Logger.info('Using Renegade Public Templates folder (ID: ' + publicEmailTemplateFolders[0].Id + ')');
                return publicEmailTemplateFolders[0].Id;
            }

            return null;
        } catch (Exception e) {
            Logger.error('Error finding public email template folder: ' + e.getMessage(), e);
            return null;
        }
    }
}
