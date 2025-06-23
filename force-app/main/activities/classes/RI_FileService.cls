/**
 * @description       : Service class for file operations. Handles file removal and management.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-23-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_FileService {

    /**
     * @description : Removes files from the ContentDocument object.
     * @param contentVersionIds The list of ContentVersionIds to remove.
     */
    @AuraEnabled
    public static void removeFile(List<String> contentVersionIds) {
        try {
            if (!Schema.sObjectType.ContentVersion.isAccessible() ||
            !Schema.sObjectType.ContentDocument.isAccessible() ||
            !Schema.sObjectType.ContentDocument.isDeletable()) {
                throw new AuraHandledException('You do not have access to ContentDocument or ContentVersion records');
            }

            List<ContentDocument> contentDocs = getContentDocuments(contentVersionIds);

            if (!contentDocs.isEmpty()) {
                delete contentDocs;
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * @description : Gets content documents by content version IDs.
     * @param contentVersionIds The list of content version IDs.
     * @return List<ContentDocument> List of content documents to delete.
     */
    private static List<ContentDocument> getContentDocuments(List<String> contentVersionIds) {

        if (!Schema.sObjectType.ContentVersion.isAccessible() &&
        !Schema.sObjectType.ContentVersion.isAccessible()) {
            throw new AuraHandledException('You do not have access to ContentVersion records');
        }
        return [
            SELECT Id
            FROM ContentDocument
            WHERE Id IN (SELECT ContentDocumentId FROM ContentVersion WHERE Id IN :contentVersionIds)
        ];
    }
}