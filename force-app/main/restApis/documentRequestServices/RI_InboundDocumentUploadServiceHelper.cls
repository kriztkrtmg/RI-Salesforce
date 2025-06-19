/**
 * @description       : Service class for handling document upload operations
 * @author            : Binod
 * @group             :
 * @last modified on  : 12-18-2024
 **/
public with sharing class RI_InboundDocumentUploadServiceHelper {
    /**
     * @description Logs the request for debugging purposes.
     * @param requestBody The request body.
     */
    public static void logRequest(RI_IncomingDocumentUploadRequest requestBody) {
        String loggerInfo =
            '{ "parentId": "' +
            requestBody.parentId +
            '", "documentRequestId": "' +
            requestBody.documentRequestId +
            '", "attachmentLabel": "' +
            requestBody.attachmentLabel +
            '", "attachmentType": "' +
            requestBody.attachmentType +
            '"}';
        Logger.info('uploadFile Request: ' + loggerInfo);
    }

    /**
     * @description Validates the request body.
     * @param requestBody The request body.
     * @return The boolean value.
     */
    public static boolean isValidRequest(RI_IncomingDocumentUploadRequest requestBody) {
        return String.isNotBlank(requestBody.attachmentLabel) &&
            String.isNotBlank(requestBody.attachmentType) &&
            String.isNotBlank(requestBody.documentTypeCode);
    }

    /**
     * @description Extracts the document ID from the request URI.
     * @param request The request.
     * @return The document ID.
     */
    public static String extractDocId(RestRequest request) {
        return (String) (request.requestURI.substring(request.requestURI.lastIndexOf('/') + 1));
    }
}
