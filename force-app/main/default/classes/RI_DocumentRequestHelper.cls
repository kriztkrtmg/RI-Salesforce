/**
 * @description Helper class for Document Request operations to reduce cyclomatic complexity
 * @author Sumee
 * @date 2025-08-21
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_DocumentRequestHelper {
    /**
     * @description Validates CRUD permissions for required objects
     * @return Boolean True if user has required permissions, false otherwise
     */
    public static Boolean validatePermissions() {
        if (
            !Schema.sObjectType.VRNA__Policy__c.isAccessible() ||
            !Schema.sObjectType.Underwriting_Submission__c.isAccessible() ||
            !Schema.sObjectType.Document_Request__c.isCreateable()
        ) {
            return false;
        }
        return true;
    }

    /**
     * @description Validates input parameters for document request creation
     * @param documentTypes The types of documents being requested
     * @param otherDocuments Additional documents description
     * @param recordId The ID of the record
     * @return Boolean True if inputs are valid, false otherwise
     */
    public static Boolean validateInputs(String documentTypes, String otherDocuments, Id recordId) {
        return !String.isBlank(recordId) && (!String.isBlank(documentTypes) || !String.isBlank(otherDocuments));
    }

    /**
     * @description Determines if the record is an underwriting submission
     * @param recordId The ID of the record to check
     * @return Boolean True if it's an underwriting submission, false otherwise
     */
    public static Boolean isUnderwritingSubmission(Id recordId) {
        return recordId != null && recordId.getSObjectType() == Underwriting_Submission__c.SObjectType;
    }

    /**
     * @description Gets the policy ID from underwriting submission with CRUD checks
     * @param recordId The ID of the underwriting submission record
     * @return Id The policy ID associated with the underwriting submission, or null if not found
     * @throws AuraHandledException When no policy is found for the underwriting submission
     */
    public static Id getPolicyIdFromUnderwritingSubmission(Id recordId) {
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            return null;
        }

        List<Underwriting_Submission__c> submissions = [
            SELECT Policy__c
            FROM Underwriting_Submission__c
            WHERE Id = :recordId
            LIMIT 1
        ];

        if (!submissions.isEmpty() && submissions[0].Policy__c != null) {
            return submissions[0].Policy__c;
        }

        RI_ExceptionUtils.throwAuraHandledException('No policy found for this underwriting submission');
        return null;
    }

    /**
     * @description Gets the underwriting submission ID from policy ID
     * @param policyId The ID of the policy record
     * @return Id The underwriting submission ID associated with the policy, or null if not found
     */
    public static Id getUnderwritingSubmissionIdFromPolicy(Id policyId) {
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            return null;
        }

        List<Underwriting_Submission__c> submissions = [
            SELECT Id
            FROM Underwriting_Submission__c
            WHERE Policy__c = :policyId
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        return !submissions.isEmpty() ? submissions[0].Id : null;
    }

    /**
     * @description Gets policy data with CRUD checks
     * @param policyId The ID of the policy record
     * @return VRNA__Policy__c The policy record, or null if not found
     */
    public static VRNA__Policy__c getPolicyData(Id policyId) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return null;
        }

        List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(policyId);
        return (policies != null && !policies.isEmpty()) ? policies[0] : null;
    }

    /**
     * @description Gets policy data for document request with CRUD checks
     * @param policyId The ID of the policy record
     * @return Map<String, String> Map containing policy type and department information
     */
    public static Map<String, String> getPolicyDataForDocumentRequest(Id policyId) {
        Map<String, String> result = new Map<String, String>();

        if (policyId != null && Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            List<VRNA__Policy__c> policies = [
                SELECT VRNA__Policy_Type__c, VRNA__Department__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];

            if (!policies.isEmpty()) {
                result.put('policyType', policies[0].VRNA__Policy_Type__c);
                result.put('departmentType', policies[0].VRNA__Department__c);
            }
        }

        return result;
    }

    /**
     * @description Creates a document request record
     * @param documentTypes The types of documents being requested
     * @param otherDocuments Additional documents description
     * @param policy The policy record
     * @param originalRecordId The original record ID (could be policy or underwriting submission)
     * @return Document_Request__c The created document request record
     */
    public static Document_Request__c createDocumentRequest(
        String documentTypes,
        String otherDocuments,
        VRNA__Policy__c policy,
        Id originalRecordId
    ) {
        Document_Request__c docRequest = new Document_Request__c();
        docRequest.Document_Types__c = documentTypes;
        docRequest.Other_Documents__c = otherDocuments;
        docRequest.Policy__c = policy.Id;
        docRequest.Type__c = policy.VRNA__Department__c;
        docRequest.Product_Type__c = 'ANY';
        docRequest.Status__c = 'New';
        docRequest.Policy_Type__c = policy.VRNA__Policy_Type__c;
        if (originalRecordId != null && Underwriting_Submission__c.SObjectType == originalRecordId.getSobjectType()) {
            docRequest.Underwriting_Submission__c = originalRecordId;
            docRequest.Created_From_Underwriting_Submission__c = true;
        }

        return docRequest;
    }

    /**
     * @description Creates a document request record (backward compatibility)
     * @param documentTypes The types of documents being requested
     * @param otherDocuments Additional documents description
     * @param policy The policy record
     * @return Document_Request__c The created document request record
     */
    public static Document_Request__c createDocumentRequest(
        String documentTypes,
        String otherDocuments,
        VRNA__Policy__c policy
    ) {
        return createDocumentRequest(documentTypes, otherDocuments, policy, null);
    }
}
