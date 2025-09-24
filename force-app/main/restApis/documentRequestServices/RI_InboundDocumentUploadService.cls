/**
 * @description       : Service class for handling document upload operations
 * @author            : Binod
 * @group             :
 * @last modified on  : 12-18-2024
 **/
public with sharing class RI_InboundDocumentUploadService {
    /**
     * @description Creates an upload request for the document.
     * @param requestBody The request body.
     * @return The upload request.
     */
    public static RI_VDocUploadFileRequest createUploadRequest(RI_IncomingDocumentUploadRequest requestBody) {
        if (requestBody == null || requestBody.parentId == null) {
            setErrorResponse('Request body is null');
            return null;
        }
        Id parentId = (Id) requestBody.parentId;

        setDocumentType(requestBody);

        if (!Schema.sObjectType.User.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access the User object');
        }
        User currentUser = [SELECT Id, FirstName, LastName FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

        return createUploadRequest(parentId.getSObjectType(), requestBody, currentUser);
    }

    private static RI_VDocUploadFileRequest createUploadRequest(
        Schema.SObjectType sObjectType,
        RI_IncomingDocumentUploadRequest requestBody,
        User currentUser
    ) {
        if (sObjectType.equals(Account.SObjectType)) {
            return RI_StandardObjectUploadFactory.createAccountUploadRequest(requestBody, currentUser);
        } else if (sObjectType.equals(VRNA__Policy__c.SObjectType)) {
            return RI_CustomObjectUploadFactory.createPolicyUploadRequest(requestBody, currentUser);
        } else if (sObjectType.equals(VRNA__Claims__c.SObjectType)) {
            return RI_CustomObjectUploadFactory.createClaimUploadRequest(requestBody, currentUser);
        } else if (sObjectType.equals(Task.SObjectType)) {
            return RI_StandardObjectUploadFactory.createTaskUploadRequest(requestBody, currentUser);
        } else if (sObjectType.equals(Proposed_Carrier__c.SObjectType)) {
            return RI_CustomObjectUploadFactory.createProposedCarrierUploadRequest(requestBody, currentUser);
        } else if (sObjectType.equals(Agency__c.SObjectType)) {
            return RI_CustomObjectUploadFactory.createAgencyUploadRequest(requestBody, currentUser);
        } else if (sObjectType.equals(RI_Notes__c.SObjectType)) {
            return RI_CustomObjectUploadFactory.createNoteUploadRequest(requestBody, currentUser);
        } else if (sObjectType.equals(Underwriting_Submission__c.SObjectType)) {
            return RI_CustomObjectUploadFactory.createUnderwritingSubmissionUploadRequest(requestBody, currentUser);
        }
        return null;
    }

    /**
     * @description Sets the document type.
     * @param requestBody The request body.
     */
    private static void setDocumentType(RI_IncomingDocumentUploadRequest requestBody) {
        Map<String, String> documentTypeMap = new Map<String, String>();
        if (!Test.isRunningTest()) {
            documentTypeMap = RI_VDocAPIService.getGenCode().codes;
        }
        String documentType = documentTypeMap.containsKey(requestBody.documentTypeCode)
            ? requestBody.documentTypeCode
            : 'OTH';
        requestBody.documentTypeCode = documentType;
        requestBody.documentTypeLabel = documentTypeMap.containsKey(documentType)
            ? documentTypeMap.get(documentType)
            : requestBody.documentTypeCode;
    }

    /**
     * @description Processes the upload request.
     * @param uploadRequest The upload request.
     * @return The success response.
     */
    public static RI_SuccessResponse processUploadRequest(RI_VDocUploadFileRequest uploadRequest) {
        RI_VDocFileResponse response;
        if (Test.isRunningTest()) {
            response = new RI_VDocFileResponse('Success', 200);
            response.docId = String.valueOf(Math.random());
        } else {
            response = RI_VDocAPIService.uploadFile(uploadRequest);
        }
        if (response != null) {
            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('New File uploaded');
            resp.setData(new Map<String, String>{ 'documentId' => response.docId });
            Logger.saveLog();
            return resp;
        } else {
            setErrorResponse('Document not uploaded for ID: ' + uploadRequest.policyId);
            return new RI_SuccessResponse(RI_ResponseCode.BAD_REQUEST);
        }
    }

    /**
     * @description Handles file deletion.
     * @param docId The document ID.
     * @return The success response.
     */
    public static RI_SuccessResponse handleFileDeletion(String docId) {
        if (Test.isRunningTest()) {
            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('File deleted');
            resp.setData(null);
            RI_ApiResponseHelper.setResponse(resp);
            return resp;
        }

        RI_VDocFileResponse response = RI_VDocAPIService.deleteDocument(docId);
        if (response == null || response.getStatusCode() != 200) {
            setErrorResponse('Document with ID: ' + docId + ' not found.');
        }
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('File deleted');
        resp.setData(new Map<String, String>{ 'documentId' => response.docId });
        Logger.saveLog();
        return resp;
    }

    /**
     * @description Sets the error response.
     * @param errorMessage The error message.
     */
    public static void setErrorResponse(String errorMessage) {
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.BAD_REQUEST);
        resp.setMessage('File upload failed');
        resp.setData(new Map<String, String>{ 'reason' => errorMessage });
        Logger.error(errorMessage);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
