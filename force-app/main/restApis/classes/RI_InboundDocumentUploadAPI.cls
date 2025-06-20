/**
 * @description       : REST API for Document Upload
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 06-11-2025
 **/
@SuppressWarnings('PMD.EmptyStatementBlock')
@RESTResource(urlMapping='/document/upload/*')
global with sharing class RI_InboundDocumentUploadAPI {
    /**
     * @description POST method to upload a document
     */
    @httpPost
    global static void doPost() {
        try {
            RI_IncomingDocumentUploadRequest requestBody = (RI_IncomingDocumentUploadRequest) JSON.deserialize(
                RestContext.request.requestBody.toString(),
                RI_IncomingDocumentUploadRequest.class
            );
            RI_InboundDocumentUploadServiceHelper.logRequest(requestBody);
            if (RI_InboundDocumentUploadServiceHelper.isValidRequest(requestBody)) {
                RI_VDocUploadFileRequest uploadRequest = RI_InboundDocumentUploadService.createUploadRequest(
                    requestBody
                );
                if (uploadRequest != null) {
                    RI_ApiResponseHelper.setResponse(
                        RI_InboundDocumentUploadService.processUploadRequest(uploadRequest)
                    );
                }
            }
        } catch (Exception ex) {
            RI_InboundDocumentUploadService.setErrorResponse(ex.getMessage());
        }
    }

    /**
     * @description DELETE method to delete a document
     */
    @HttpDelete
    global static void doDelete() {
        try {
            Logger.info('DeleteFile Request: ' + RestContext.request.requestURI);
            RestRequest request = RestContext.request;
            String docId = RI_InboundDocumentUploadServiceHelper.extractDocId(request);

            if (docId != null) {
                RI_ApiResponseHelper.setResponse(RI_InboundDocumentUploadService.handleFileDeletion(docId));
            }

            Logger.saveLog();
        } catch (Exception ex) {
            RI_InboundDocumentUploadService.setErrorResponse(ex.getMessage());
        }
    }
}
