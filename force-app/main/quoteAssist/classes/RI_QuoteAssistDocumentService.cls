/**
 * @description Service class for handling document operations in Quote Assist functionality.
 * Handles linking documents to tasks and related document management operations.
 *
 * @author Ranjan Koirala
 * @date 2025-08-13
 * @group Quote Assist
 */
public with sharing class RI_QuoteAssistDocumentService {
    /**
     * @description Links documents to a task if file data is provided
     * @param taskId The ID of the task to link documents to
     * @param fileDataJson JSON string containing document IDs
     * @param policyId The ID of the policy to unlink documents from
     */
    public static void linkDocumentsIfProvided(Id taskId, String fileDataJson, Id policyId) {
        if (String.isBlank(fileDataJson)) {
            return;
        }
        try {
            List<String> contentDocumentIds = parseFileDataJson(fileDataJson);
            if (contentDocumentIds.isEmpty()) {
                return;
            }

            // Unlink from policy then link to task
            DocumentHelper helper = new DocumentHelper();
            helper.unlinkDocuments(contentDocumentIds, policyId);
            helper.linkDocuments(createDocumentLinks(taskId, contentDocumentIds));
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error linking documents: ' + e.getMessage());
        }
    }

    /**
     * @description Parses JSON file data into a list of document IDs
     * @param fileDataJson JSON string containing document IDs
     * @return List of document IDs
     */
    private static List<String> parseFileDataJson(String fileDataJson) {
        try {
            List<String> ids = (List<String>) JSON.deserialize(fileDataJson, List<String>.class);
            return ids == null ? new List<String>() : ids;
        } catch (Exception e) {
            return new List<String>();
        }
    }

    /**
     * @description Creates ContentDocumentLink records for given document IDs
     * @param linkedEntityId The ID of the entity to link documents to
     * @param contentDocumentIds List of document IDs
     * @return List of ContentDocumentLink records
     */
    private static List<ContentDocumentLink> createDocumentLinks(Id linkedEntityId, List<String> contentDocumentIds) {
        List<ContentDocumentLink> links = new List<ContentDocumentLink>();
        for (String docId : contentDocumentIds) {
            links.add(
                new ContentDocumentLink(
                    LinkedEntityId = linkedEntityId,
                    ContentDocumentId = docId,
                    ShareType = 'V',
                    Visibility = 'AllUsers'
                )
            );
        }
        return links;
    }

    /**
     * @description Inner helper class to handle document link/unlink operations without sharing restrictions
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private without sharing class DocumentHelper {
        /**
         * @description Unlinks documents from a policy
         * @param contentDocumentIds List of document IDs
         * @param policyId The ID of the policy to unlink documents from
         */
        public void unlinkDocuments(List<String> contentDocumentIds, Id policyId) {
            if (contentDocumentIds.isEmpty() || policyId == null) {
                return;
            }
            List<ContentDocumentLink> existingLinks = [
                SELECT Id
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :policyId AND ContentDocumentId IN :contentDocumentIds
            ];
            if (!existingLinks.isEmpty()) {
                delete existingLinks;
            }
        }

        /**
         * @description Links documents to an entity
         * @param newLinks List of ContentDocumentLink records
         */
        public void linkDocuments(List<ContentDocumentLink> newLinks) {
            if (!newLinks.isEmpty()) {
                insert newLinks;
            }
        }
    }
}
