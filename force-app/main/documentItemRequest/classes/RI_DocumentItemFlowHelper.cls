/**
 * @description Helper for Flows to create and update Document_Item__c records
 *              based on already-uploaded VDocs documents for a given parent.
 *
 * Typical usage in Flow:
 * - Triggered when a Document_Request__c (or similar) moves to a "Submitted" / "Completed" status
 * - Flow passes:
 *   - parentId      : Policy / Account / Submission Id
 *   - parentType    : 'Policy', 'Account', or 'Submission'
 *   - requestedGenCodes : comma/semicolon-separated list of VDocs GenCodes that were requested
 * - This class:
 *   - Looks up all VDocs documents for the parent
 *   - Filters by requested GenCodes
 *   - Skips any VDocs docs that already have a Document_Item__c
 *   - Creates new Document_Item__c records via RI_DocumentItemService
 *   - Marks them as 'Uploaded' and links the VDocs docId + fileName
 *
 * Email notifications should be handled in Flow (Email Alerts) after this Apex returns.
 */
@SuppressWarnings('PMD.CyclomaticComplexity, PMD.CognitiveComplexity')
public with sharing class RI_DocumentItemFlowHelper {
    /**
     * @description Input class for the Flow
     * @param parentId Id of the parent record
     * @param parentType String containing the parent type
     * @param requestedGenCodes String containing the requested GenCodes
     */
    public class FlowInput {
        /** Parent record Id (Policy, Account, or Submission) */
        @InvocableVariable(required=true)
        public Id parentId;

        /** Parent type string: 'Policy', 'Account', or 'Submission' */
        @InvocableVariable(required=true)
        public String parentType;

        /**
         * Comma- or semicolon-separated list of requested VDocs gen codes
         * e.g. "SIGNAPP;ACORD125,ACORD130"
         */
        @InvocableVariable(required=true)
        public String requestedGenCodes;
    }

    /**
     * @description Result class for the Flow
     * @param parentId Id of the parent record
     * @param createdCount Integer containing the number of created items
     * @param createdItemIds List of Id containing the created item ids
     */
    public class FlowResult {
        @InvocableVariable
        public Id parentId;

        @InvocableVariable
        public Integer createdCount;

        @InvocableVariable
        public List<Id> createdItemIds;
    }

    @InvocableMethod(
        label='Create Document Items from VDocs uploads'
        description='For the given parent and requested GenCodes, creates Document_Item__c records for matching VDocs documents and marks them Uploaded.'
        callout=true
    )
    /**
     * @description Create Document Items from VDocs uploads
     * @param inputs List of FlowInput objects containing the parentId, parentType, and requestedGenCodes
     * @return List of FlowResult objects containing the parentId, createdCount, and createdItemIds
     */
    public static List<FlowResult> createItemsForUploadedRequestedDocs(List<FlowInput> inputs) {
        List<FlowResult> results = new List<FlowResult>();

        if (inputs == null || inputs.isEmpty()) {
            return results;
        }

        for (FlowInput input : inputs) {
            FlowResult result = processSingleInput(input);
            results.add(result);
        }

        return results;
    }

    /**
     * @description Process a single FlowInput and return the corresponding FlowResult
     * @param input FlowInput object containing the parentId, parentType, and requestedGenCodes
     * @return FlowResult object containing the parentId, createdCount, and createdItemIds
     */
    private static FlowResult processSingleInput(FlowInput input) {
        FlowResult result = initFlowResult(input);

        if (input == null || input.parentId == null || String.isBlank(input.parentType)) {
            return result;
        }

        Set<String> requestedCodes = parseRequestedGenCodes(input.requestedGenCodes);

        try {
            List<RI_VDocFileResponse> allFiles = fetchUploadedDocuments(input.parentId);
            if (allFiles == null || allFiles.isEmpty()) {
                return result;
            }

            List<RI_VDocFileResponse> matchingFiles = filterMatchingFiles(allFiles, requestedCodes);
            if (matchingFiles.isEmpty()) {
                return result;
            }

            Map<String, Document_Item__c> existingByDocId = findExistingDocumentItems(input.parentId, matchingFiles);

            DocumentItemBuildResult buildResult = buildDocumentItemRequests(matchingFiles, existingByDocId);
            if (buildResult == null || buildResult.requests.isEmpty()) {
                return result;
            }

            createAndMarkDocumentItems(input.parentId, buildResult.requests, buildResult.filesToCreate, result);
            return result;
        } catch (Exception e) {
            logException(e);
            return result;
        }
    }

    /**
     * @description Initialize a FlowResult for a given FlowInput
     * @param input FlowInput object containing the parentId, parentType, and requestedGenCodes
     * @return FlowResult object containing the parentId, createdCount, and createdItemIds
     */
    private static FlowResult initFlowResult(FlowInput input) {
        FlowResult result = new FlowResult();
        if (input != null) {
            result.parentId = input.parentId;
        }
        result.createdItemIds = new List<Id>();
        result.createdCount = 0;
        return result;
    }

    /**
     * @description Parse requested GenCodes string into a Set
     * @param requestedGenCodes String containing the requested GenCodes
     * @return Set of requested GenCodes
     */
    private static Set<String> parseRequestedGenCodes(String requestedGenCodes) {
        Set<String> requestedCodes = new Set<String>();
        if (!String.isBlank(requestedGenCodes)) {
            for (String part : requestedGenCodes.split('[,;]')) {
                String trimmed = part == null ? null : part.trim();
                if (!String.isBlank(trimmed)) {
                    requestedCodes.add(trimmed);
                }
            }
        }
        return requestedCodes;
    }

    /**
     * @description Fetch uploaded documents from VDocs for a given parent
     * @param parentId Id of the parent record
     * @return List of RI_VDocFileResponse objects containing the uploaded documents
     */
    private static List<RI_VDocFileResponse> fetchUploadedDocuments(Id parentId) {
        return RI_DocumentUploadController.getUploadedDocuments(String.valueOf(parentId), null, null);
    }

    /**
     * @description Filter all files by requested gen codes (if provided) and presence of docId
     * @param allFiles List of RI_VDocFileResponse objects containing all uploaded documents
     * @param requestedCodes Set of requested GenCodes
     * @return List of RI_VDocFileResponse objects containing the matching documents
     */
    private static List<RI_VDocFileResponse> filterMatchingFiles(
        List<RI_VDocFileResponse> allFiles,
        Set<String> requestedCodes
    ) {
        List<RI_VDocFileResponse> matchingFiles = new List<RI_VDocFileResponse>();
        for (RI_VDocFileResponse file : allFiles) {
            if (file == null || String.isBlank(file.docId)) {
                continue;
            }
            if (!requestedCodes.isEmpty()) {
                if (requestedCodes.contains(file.genCode)) {
                    matchingFiles.add(file);
                }
            } else {
                matchingFiles.add(file);
            }
        }
        return matchingFiles;
    }

    /**
     * @description Find existing Document_Item__c records by VDocs docId for a given parent
     * @param parentId Id of the parent record
     * @param matchingFiles List of RI_VDocFileResponse objects containing the matching documents
     * @return Map of VDocs docId to Document_Item__c record
     */
    private static Map<String, Document_Item__c> findExistingDocumentItems(
        Id parentId,
        List<RI_VDocFileResponse> matchingFiles
    ) {
        Map<String, Document_Item__c> existingByDocId = new Map<String, Document_Item__c>();
        if (matchingFiles == null || matchingFiles.isEmpty() || !Schema.sObjectType.Document_Item__c.isAccessible()) {
            return existingByDocId;
        }

        Set<String> candidateDocIds = new Set<String>();
        for (RI_VDocFileResponse file : matchingFiles) {
            if (file != null && !String.isBlank(file.docId)) {
                candidateDocIds.add(file.docId);
            }
        }

        if (candidateDocIds.isEmpty()) {
            return existingByDocId;
        }

        String parentIdStr = String.valueOf(parentId);
        for (Document_Item__c existing : [
            SELECT Id, VDocs_Document_ID__c
            FROM Document_Item__c
            WHERE Parent_Record_Id__c = :parentIdStr AND VDocs_Document_ID__c IN :candidateDocIds
        ]) {
            if (!String.isBlank(existing.VDocs_Document_ID__c)) {
                existingByDocId.put(existing.VDocs_Document_ID__c, existing);
            }
        }

        return existingByDocId;
    }

    /**
     * @description Container for document item build results
     */
    private class DocumentItemBuildResult {
        List<RI_DocumentItemService.DocumentItemRequest> requests;
        List<RI_VDocFileResponse> filesToCreate;
    }

    /**
     * @description Build document item requests and corresponding files-to-create list
     * @param matchingFiles List of RI_VDocFileResponse objects containing the matching documents
     * @param existingByDocId Map of VDocs docId to Document_Item__c record
     * @return DocumentItemBuildResult object containing the requests and filesToCreate
     */
    private static DocumentItemBuildResult buildDocumentItemRequests(
        List<RI_VDocFileResponse> matchingFiles,
        Map<String, Document_Item__c> existingByDocId
    ) {
        DocumentItemBuildResult result = new DocumentItemBuildResult();
        result.requests = new List<RI_DocumentItemService.DocumentItemRequest>();
        result.filesToCreate = new List<RI_VDocFileResponse>();

        if (matchingFiles == null || matchingFiles.isEmpty()) {
            return result;
        }

        for (RI_VDocFileResponse file : matchingFiles) {
            if (file == null || existingByDocId.containsKey(file.docId)) {
                continue; // already tracked or invalid
            }

            RI_DocumentItemService.DocumentItemRequest req = new RI_DocumentItemService.DocumentItemRequest();

            req.mapperId = null;
            // Use GenCode as both the VDocs GenCode and the human label when no mapper context is provided.
            req.documentType = String.isNotBlank(file.genCode) ? file.genCode : file.fileName;
            req.vdocsGenCode = file.genCode;
            req.description = file.description;
            req.isInternal = true;
            req.needsESign = false;
            req.parentFieldApiName = null;
            req.agentLabel = file.fileName;
            req.customerLabel = null;
            req.isRequired = false;
            req.notes = file.notes;

            result.requests.add(req);
            result.filesToCreate.add(file);
        }

        return result;
    }

    /**
     * @description Create Document_Item__c records and mark them as uploaded
     * @param parentId Id of the parent record
     * @param requests List of RI_DocumentItemService.DocumentItemRequest objects containing the document requests
     * @param filesToCreate List of RI_VDocFileResponse objects containing the files to create
     * @param result FlowResult object containing the parentId, createdCount, and createdItemIds
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void createAndMarkDocumentItems(
        Id parentId,
        List<RI_DocumentItemService.DocumentItemRequest> requests,
        List<RI_VDocFileResponse> filesToCreate,
        FlowResult result
    ) {
        if (requests == null || requests.isEmpty()) {
            return;
        }

        List<Document_Item__c> createdItems = RI_DocumentItemService.createDocumentItems(
            parentId,
            'Policy',
            requests,
            'Customer Upload - Flow'
        );

        Integer idx = 0;
        for (Document_Item__c item : createdItems) {
            if (idx >= filesToCreate.size()) {
                break;
            }
            RI_VDocFileResponse file = filesToCreate[idx++];
            RI_DocumentItemService.markAsUploadedWithNote(
                item.Id,
                file.docId,
                file.fileName,
                'Document synced from VDocs based on requested gen code'
            );
            result.createdItemIds.add(item.Id);
        }

        result.createdCount = result.createdItemIds.size();
    }

    /**
     * @description Common exception logging for this helper
     * @param e Exception object containing the exception message and stack trace
     */
    private static void logException(Exception e) {
        Logger.error('@@RI_DocumentItemFlowHelper error: ' + e.getMessage());
        Logger.error('@@Stack trace: ' + e.getStackTraceString());
        Logger.saveLog();
    }
}
