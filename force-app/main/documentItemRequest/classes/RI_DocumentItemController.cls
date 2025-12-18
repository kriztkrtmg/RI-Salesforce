/**
 * @description Controller class for Document_Item__c LWC integration
 *              Exposes service methods to Lightning Web Components
 * @author Arijeet
 * @group Document Management
 * @last modified on 10-29-2025
 */
@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_DocumentItemController {
    /**
     * @description Create Document_Item__c records from document requests
     * @param parentId ID of the parent record (Policy, Account, or Submission)
     * @param parentType Type of parent ('Policy', 'Account', or 'Submission')
     * @param requests List of DocumentItemRequest objects with document details
     * @param source Source of the request (e.g., 'Agent - Manual', 'E-Sign', 'Customer Request')
     * @return List of created Document_Item__c records
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static List<Document_Item__c> createDocumentItems(
        Id parentId,
        String parentType,
        List<RI_DocumentItemService.DocumentItemRequest> requests,
        String source
    ) {
        return RI_DocumentItemService.createDocumentItems(parentId, parentType, requests, source);
    }

    /**
     * @description Helper method to create DocumentItemRequest objects from Document_Mapper__c records
     * @param mapperIds List of Document_Mapper__c IDs
     * @return List of DocumentItemRequest objects with mapper data
     */
    @AuraEnabled
    public static List<RI_DocumentItemService.DocumentItemRequest> createRequestsFromMappers(List<Id> mapperIds) {
        return RI_DocumentItemService.createRequestsFromMappers(mapperIds);
    }

    /**
     * @description Create Document_Item__c records directly from GenCodes and labels (from API)
     * @param parentId ID of the parent record (Policy, Account, or Submission)
     * @param parentType Type of parent ('Policy', 'Account', or 'Submission')
     * @param documentTypeMap Map of GenCode to document label
     * @param otherDocuments Additional documents description (optional)
     * @return List of created Document_Item__c records with status "Requested"
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static List<Document_Item__c> createDocumentItemsFromGenCodes(
        Id parentId,
        String parentType,
        Map<String, String> documentTypeMap,
        String otherDocuments
    ) {
        // Only return early if both documentTypeMap and otherDocuments are empty
        if ((documentTypeMap == null || documentTypeMap.isEmpty()) && String.isBlank(otherDocuments)) {
            return new List<Document_Item__c>();
        }

        List<RI_DocumentItemService.DocumentItemRequest> requests = new List<RI_DocumentItemService.DocumentItemRequest>();

        // Create requests from GenCode map (if provided)
        if (documentTypeMap != null && !documentTypeMap.isEmpty()) {
            for (String genCode : documentTypeMap.keySet()) {
                String label = documentTypeMap.get(genCode);
                if (String.isBlank(label)) {
                    label = genCode; // Use GenCode as fallback if label is blank
                }

                RI_DocumentItemService.DocumentItemRequest req = new RI_DocumentItemService.DocumentItemRequest();
                req.mapperId = null;
                req.documentType = label;
                req.vdocsGenCode = genCode;
                req.description = null;
                req.isInternal = false; // Default to customer-facing
                req.needsESign = false; // Default to false
                req.isRequired = false; // Default to false
                req.parentFieldApiName = null;
                req.agentLabel = label;
                req.customerLabel = label;
                req.notes = null;
                req.status = 'Requested'; // Set status directly during creation

                requests.add(req);
            }
        }

        // Handle "Other Documents" if provided - split by comma and create separate items
        if (String.isNotBlank(otherDocuments)) {
            // Split by comma and trim each entry
            List<String> otherDocList = new List<String>();
            for (String doc : otherDocuments.split(',')) {
                String trimmed = doc.trim();
                if (String.isNotBlank(trimmed)) {
                    otherDocList.add(trimmed);
                }
            }

            // Create a separate document item for each "other document"
            for (String docName : otherDocList) {
                RI_DocumentItemService.DocumentItemRequest req = new RI_DocumentItemService.DocumentItemRequest();
                req.mapperId = null;
                req.documentType = docName;
                req.vdocsGenCode = 'OTH';
                req.description = docName;
                req.isInternal = false;
                req.needsESign = false;
                req.isRequired = false;
                req.parentFieldApiName = null;
                req.agentLabel = docName;
                req.customerLabel = docName;
                req.notes = docName;
                req.status = 'Requested'; // Set status directly during creation

                requests.add(req);
            }
        }

        // Create document items with status "Requested" directly (status is set in the request objects)
        List<Document_Item__c> createdItems = RI_DocumentItemService.createDocumentItems(
            parentId,
            parentType,
            requests,
            'Customer Request'
        );

        return createdItems;
    }

    /**
     * @description Mark document as uploaded with VDocs details
     * @param itemId Document_Item__c ID
     * @param vdocsDocId VDocs document ID
     * @param fileName Name of uploaded file
     * @return Updated Document_Item__c record
     */
    @AuraEnabled
    public static Document_Item__c markAsUploaded(Id itemId, String vdocsDocId, String fileName) {
        return RI_DocumentItemService.markAsUploaded(itemId, vdocsDocId, fileName);
    }

    /**
     * @description Mark document as uploaded with reason note
     * @param itemId Document_Item__c ID
     * @param vdocsDocId VDocs document ID
     * @param fileName Uploaded file name
     * @param reason Reason note for upload
     * @return Updated Document_Item__c record
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static Document_Item__c markAsUploadedWithNote(
        Id itemId,
        String vdocsDocId,
        String fileName,
        String reason
    ) {
        return RI_DocumentItemService.markAsUploadedWithNote(itemId, vdocsDocId, fileName, reason);
    }

    /**
     * @description Mark document as requested from customer
     * @param itemId Document_Item__c ID
     */
    @AuraEnabled
    public static void markAsRequested(Id itemId) {
        RI_DocumentItemService.markAsRequested(itemId);
    }

    /**
     * @description Mark document as cancelled (soft delete)
     * @param itemId Document_Item__c ID
     */
    @AuraEnabled
    public static void markAsCancelled(Id itemId) {
        RI_DocumentItemService.markAsCancelled(itemId);
    }

    /**
     * @description Mark document as cancelled with reason note
     * @param itemId Document_Item__c ID
     * @param reason Reason note for cancellation
     */
    @AuraEnabled
    public static void markAsCancelledWithReason(Id itemId, String reason) {
        RI_DocumentItemService.markAsCancelledWithReason(itemId, reason);
    }

    /**
     * @description Mark document as e-sign requested with submission ID
     * @param itemId Document_Item__c ID
     * @param eSignSubmissionId DocuSeal submission ID
     */
    @AuraEnabled
    public static void markAsESignRequested(Id itemId, String eSignSubmissionId) {
        RI_DocumentItemService.markAsESignRequested(itemId, eSignSubmissionId);
    }

    /**
     * @description Mark document item as waiver requested
     * @param itemId Document_Item__c ID
     * @param waiverSubmissionId Waiver submission ID
     */
    @AuraEnabled
    public static void markAsWaiverRequested(Id itemId, String waiverSubmissionId) {
        RI_DocumentItemService.markAsWaiverRequested(itemId, waiverSubmissionId);
    }

    /**
     * @description Update document status with reason note
     * @param itemId Document_Item__c ID
     * @param status New status value
     * @param vdocsDocId VDocs document ID (optional)
     * @param fileName Uploaded file name (optional)
     * @param eSignSubmissionId E-Sign submission ID (optional)
     * @param reason Reason note for status update
     * @return Updated Document_Item__c record
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static Document_Item__c updateDocumentStatusWithReason(
        Id itemId,
        String status,
        String vdocsDocId,
        String fileName,
        String eSignSubmissionId,
        String reason
    ) {
        return RI_DocumentItemService.updateDocumentStatusWithReason(
            itemId,
            status,
            vdocsDocId,
            fileName,
            eSignSubmissionId,
            reason
        );
    }

    /**
     * @description Get all Document_Item__c records for a parent
     * @param parentId ID of the parent record
     * @param parentType Type of parent ('Policy', 'Account', or 'Submission')
     * @return List of Document_Item__c records
     */
    @AuraEnabled(cacheable=true)
    public static List<Document_Item__c> getDocumentItems(Id parentId, String parentType) {
        return RI_DocumentItemService.getDocumentItems(parentId, parentType);
    }

    /**
     * @description Get all ESign_Submission__c records for a given submission ID
     * @param submissionId The DocuSeal submission ID
     * @return List of ESign_Submission__c records (one per submitter)
     */
    @AuraEnabled(cacheable=true)
    public static List<ESign_Submission__c> getESignSubmitters(String submissionId) {
        if (String.isBlank(submissionId)) {
            return new List<ESign_Submission__c>();
        }

        if (!Schema.sObjectType.ESign_Submission__c.isAccessible()) {
            throw new AuraHandledException('Insufficient permissions to access Submission records');
        }

        try {
            return [
                SELECT
                    Id,
                    Recipient_Name__c,
                    Recipient_Email__c,
                    Role__c,
                    Status__c,
                    Sent_At__c,
                    Opened_At__c,
                    Completed_At__c,
                    Declined_At__c,
                    Decline_Reason__c,
                    Completed_Document_URL__c
                FROM ESign_Submission__c
                WHERE Submission_ID__c = :submissionId
                ORDER BY CreatedDate ASC
            ];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching submitters: ' + e.getMessage());
        }
    }

    /**
     * @description Fetch documents from vdocs and create document items if none exist
     * @param parentId ID of the parent record
     * @param parentType Type of parent ('Policy', 'Account', or 'Submission')
     * @return List of created Document_Item__c records
     */
    @AuraEnabled
    public static List<Document_Item__c> fetchAndCreateDocumentItemsFromVdocs(Id parentId, String parentType) {
        return RI_VDocsDocumentItemService.fetchAndCreateDocumentItemsFromVdocs(parentId, parentType);
    }
}
