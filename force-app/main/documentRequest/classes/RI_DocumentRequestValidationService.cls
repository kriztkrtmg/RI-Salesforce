/**
 * @description Service class for validating and filtering document requests.
 * Extracted from RI_DocumentRequestDataService to reduce complexity and improve maintainability.
 * @author Sumee
 * @date 2025-08-25
 */
public with sharing class RI_DocumentRequestValidationService {
    /**
     * @description Get document requests that need email sending
     * @param newList List of new document requests
     * @param oldMap Map of old document requests by ID
     * @return List<Document_Request__c> List of document requests to process
     */
    public static List<Document_Request__c> getUpdatedDocumentRequests(
        List<Document_Request__c> newList,
        Map<Id, Document_Request__c> oldMap
    ) {
        List<Document_Request__c> updatedDocReqRecords = new List<Document_Request__c>();

        for (Document_Request__c docRequest : newList) {
            if (isDocumentRequestReadyForEmail(docRequest, oldMap)) {
                updatedDocReqRecords.add(docRequest);
            }
        }

        return updatedDocReqRecords;
    }

    /**
     * @description Check if document request is ready for email sending
     * @param docRequest The document request to check
     * @param oldMap Map of old document requests
     * @return Boolean True if ready for email, false otherwise
     */
    private static Boolean isDocumentRequestReadyForEmail(
        Document_Request__c docRequest,
        Map<Id, Document_Request__c> oldMap
    ) {
        return !oldMap.isEmpty() &&
            oldMap.get(docRequest.Id).Status__c != docRequest.Status__c &&
            docRequest.Status__c == 'Sent' &&
            (String.isNotBlank(docRequest.Policy__c) || String.isNotBlank(docRequest.Underwriting_Submission__c)) &&
            String.isNotBlank(docRequest.Document_Request_Link__c);
    }

    /**
     * @description Get document requests that need callout processing
     * @param newList List of new document requests
     * @return List<Document_Request__c> List of document requests for callout
     */
    public static List<Document_Request__c> getDocumentRequestsForCallout(List<Document_Request__c> newList) {
        List<Document_Request__c> docRequestRecords = new List<Document_Request__c>();

        for (Document_Request__c docRequest : newList) {
            if (
                (String.isNotBlank(docRequest.Document_Types__c) || String.isNotBlank(docRequest.Other_Documents__c)) &&
                (docRequest.Policy__c != null ||
                docRequest.Underwriting_Submission__c != null)
            ) {
                docRequestRecords.add(docRequest);
            }
        }

        return docRequestRecords;
    }

    /**
     * @description Extract underwriting submission IDs from document requests
     * @param updatedDocReqRecords List of document requests
     * @return Set<Id> Set of underwriting submission IDs
     */
    public static Set<Id> extractUnderwritingSubmissionIds(List<Document_Request__c> updatedDocReqRecords) {
        Set<Id> underwritingSubmissionIds = new Set<Id>();
        for (Document_Request__c docRequest : updatedDocReqRecords) {
            if (
                docRequest.Created_From_Underwriting_Submission__c == true &&
                docRequest.Underwriting_Submission__c != null
            ) {
                underwritingSubmissionIds.add(docRequest.Underwriting_Submission__c);
            }
        }
        return underwritingSubmissionIds;
    }

    /**
     * @description Extract policy IDs from document requests
     * @param updatedDocReqRecords List of document requests
     * @return List<Id> List of policy IDs
     */
    public static List<Id> extractPolicyIds(List<Document_Request__c> updatedDocReqRecords) {
        List<Id> policyIds = new List<Id>();
        for (Document_Request__c docRequest : updatedDocReqRecords) {
            if (docRequest.Policy__c != null) {
                policyIds.add(docRequest.Policy__c);
            }
        }
        return policyIds;
    }

    /**
     * @description Get user IDs from document requests
     * @param docRequestRecords List of document requests
     * @return List<Id> List of user IDs
     */
    public static List<Id> getUserIdsFromDocumentRequests(List<Document_Request__c> docRequestRecords) {
        List<Id> userIds = new List<Id>();
        for (Document_Request__c docRequest : docRequestRecords) {
            userIds.add(docRequest.OwnerId);
        }
        return userIds;
    }

    /**
     * @description Get policy IDs from document requests
     * @param docRequestRecords List of document requests
     * @return List<Id> List of policy IDs
     */
    public static List<Id> getPolicyIdsFromDocumentRequests(List<Document_Request__c> docRequestRecords) {
        List<Id> policyIds = new List<Id>();
        for (Document_Request__c docRequest : docRequestRecords) {
            policyIds.add(docRequest.Policy__c);
        }
        return policyIds;
    }
}
