/**
 * @description Handler class for Document Request operations
 * @author Arijeet
 * @date 2025-08-21
 */
public with sharing class RI_DocumentRequestHandler {
    /**
     * @description Method to save Document Request record
     * @param documentTypes The types of documents being requested
     * @param otherDocuments Additional documents description
     * @param recordId The ID of the record (Policy or Underwriting Submission)
     * @return Document_Request__c The created document request record
     * @throws AuraHandledException When no policy is found or invalid record ID
     */
    @AuraEnabled
    public static Document_Request__c saveDocumentRequest(String documentTypes, String otherDocuments, Id recordId) {
        // Validate CRUD permissions
        if (!RI_DocumentRequestHelper.validatePermissions()) {
            RI_ExceptionUtils.throwAuraHandledException('Insufficient permissions to perform this operation');
        }

        // Validate inputs
        if (!RI_DocumentRequestHelper.validateInputs(documentTypes, otherDocuments, recordId)) {
            return null;
        }

        // Get the actual policy ID
        Id actualRecordId = getActualPolicyId(recordId);

        // Get policy data
        VRNA__Policy__c policy = RI_DocumentRequestHelper.getPolicyData(actualRecordId);
        if (policy == null) {
            RI_ExceptionUtils.throwAuraHandledException('No policy found with the provided ID');
        }

        // Create and insert document request
        Document_Request__c docRequest = RI_DocumentRequestHelper.createDocumentRequest(
            documentTypes,
            otherDocuments,
            policy,
            recordId
        );

        // Validate insert permission before DML operation
        if (!Schema.sObjectType.Document_Request__c.isCreateable()) {
            RI_ExceptionUtils.throwAuraHandledException('Insufficient permissions to create Document Request records');
        }
        insert docRequest;

        // CAP submission status sync: mirror SF "Send Info Request" into the
        // link row so an outbound callback fires. Non-CAP policies have no
        // link row and throw AuraHandledException — swallow that, log else.
        try {
            RI_SubmissionStatusSyncService.recordTransition(actualRecordId, 'Info Needed');
        } catch (AuraHandledException ahe) {
            // policy isn't CAP-originated — no link row exists. Non-fatal.
            System.debug(LoggingLevel.WARN, 'recordTransition skipped: ' + ahe.getMessage());
        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, 'recordTransition failed: ' + ex.getMessage());
        }

        return docRequest;
    }

    /**
     * @description Method to get policy ID from underwriting submission
     * @param recordId The ID of the underwriting submission record
     * @return Id The policy ID associated with the underwriting submission, or null if not found
     */
    @AuraEnabled
    public static Id getPolicyIdFromUnderwritingSubmission(Id recordId) {
        if (!RI_DocumentRequestHelper.isUnderwritingSubmission(recordId)) {
            return null;
        }

        try {
            return RI_DocumentRequestHelper.getPolicyIdFromUnderwritingSubmission(recordId);
        } catch (AuraHandledException e) {
            return null;
        }
    }

    /**
     * @description Method to get policy data for document request
     * @param policyId The ID of the policy record
     * @return Map<String, String> Map containing policy type and department information
     */
    @AuraEnabled
    public static Map<String, String> getPolicyDataForDocumentRequest(Id policyId) {
        return RI_DocumentRequestHelper.getPolicyDataForDocumentRequest(policyId);
    }

    /**
     * @description Gets the actual policy ID, handling underwriting submission conversion
     * @param recordId The original record ID
     * @return Id The actual policy ID
     * @throws AuraHandledException When no policy is found for underwriting submission
     */
    private static Id getActualPolicyId(Id recordId) {
        if (RI_DocumentRequestHelper.isUnderwritingSubmission(recordId)) {
            return RI_DocumentRequestHelper.getPolicyIdFromUnderwritingSubmission(recordId);
        }
        return recordId;
    }
}
