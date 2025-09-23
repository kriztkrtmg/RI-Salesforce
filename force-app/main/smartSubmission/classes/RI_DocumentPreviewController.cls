/**
 * @description Controller for the RI_DocumentPreview component
 * @author Binod Mishra
 * @last modified on 2025-09-23
 * @last modified by Sankalpa KC
 * @since 2025-09-23
 */
public with sharing class RI_DocumentPreviewController {
    /**
     * @description Get file content from ContentVersion as base64
     * @param contentDocumentId The ContentDocument ID
     * @return String The base64 encoded file content
     */
    @AuraEnabled
    public static String getFileContentFromContentVersion(String contentDocumentId) {
        try {
            // Check if user has read access to ContentVersion
            if (!Schema.sObjectType.ContentVersion.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access files');
            }

            // Get the latest ContentVersion for the ContentDocument
            ContentVersion cv = [
                SELECT Id, VersionData, Title, FileExtension
                FROM ContentVersion
                WHERE ContentDocumentId = :contentDocumentId AND IsLatest = TRUE
                LIMIT 1
            ];

            if (cv == null) {
                throw new AuraHandledException('File not found');
            }

            // Convert VersionData to base64
            String base64Content = EncodingUtil.base64Encode(cv.VersionData);
            return base64Content;
        } catch (Exception e) {
            throw new AuraHandledException('Failed to get file content: ' + e.getMessage());
        }
    }

    /**
     * @description Get the organization domain
     * @return String The organization domain
     */
    @AuraEnabled(cacheable=true)
    public static String getOrgDomain() {
        try {
            String orgDomain = URL.getSalesforceBaseUrl().toExternalForm();
            return orgDomain;
        } catch (Exception e) {
            throw new AuraHandledException('Failed to get org domain: ' + e.getMessage());
        }
    }
}
