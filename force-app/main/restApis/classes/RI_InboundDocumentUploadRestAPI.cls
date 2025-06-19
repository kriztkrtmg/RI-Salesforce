/**
 * @description       : REST API for Document Upload
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 06-11-2025
 **/
@SuppressWarnings('PMD.EmptyStatementBlock')
@RESTResource(urlMapping='/document/upload/helper/*')
global with sharing class RI_InboundDocumentUploadRestAPI {
    /**
     * @description POST method to build upload request
     */
    @httpPost
    global static void buildUploadRequest() {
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
                    String stringUploadRequest = JSON.serialize(uploadRequest);
                    RI_ApiResponseHelper.setResponse(stringUploadRequest);
                }
            }
        } catch (Exception ex) {
            RI_InboundDocumentUploadService.setErrorResponse(ex.getMessage());
        }
    }
}
