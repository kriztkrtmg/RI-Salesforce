/**
 * @description       : Controller class for VDoc Get Documents
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-29-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
@RestResource(urlMapping='/vdocs/documents')
global with sharing class RI_VDocAPIDocsController {
    @HttpPost
    global static void getLinkedDocs() {
        try {
            // Deserialize request body
            RI_VDocSearchRequest request = (RI_VDocSearchRequest) JSON.deserialize(
                RestContext.request.requestBody.toString(),
                RI_VDocSearchRequest.class
            );
            Logger.info('RI_VDocAPIDocsController: Get Documents Request: ' + request.toString());
            // Call the upload service
            RI_VDocFileSearchResponse response = RI_VDocAPIService.searchLinkedDocument(request);
            
            // Handle successful response
            if (response != null && response.getStatusCode() == 200){
                Logger.info('RI_VDocAPIDocsController: Documents found: ' + response.documents.size()); 
                RI_VDocHTTPUtilService.setResponse(response,200);
            } else if (response == null || response.documents == null) {
                // Handle null response (unexpected situation)
                Logger.error('RI_VDocAPIDocsController: No or empty response received'); 
                RI_VDocHTTPUtilService.setResponse(new RI_VDocFileSearchResponse
                    ('RI_VDocAPIDocsController: No or empty response received',response.getStatusCode()
                ),400);
            } else {
                Logger.error('RI_VDocAPIDocsController: Unexpected response'); 
                RI_VDocHTTPUtilService.setResponse(new RI_VDocFileSearchResponse
                    ('RI_VDocAPIDocsController: Unexpected response',response.getStatusCode()
                ),response.getStatusCode());
            }
        } catch (Exception e) {
            // Handle unexpected exceptions
            Logger.error('RI_VDocAPIDocsController: Unexpected error: ' + e.getMessage()); 
            RI_VDocHTTPUtilService.setResponse(new RI_VDocFileSearchResponse(
                'RI_VDocAPIDocsController: Error getting file: ' + e.getMessage(), 500),500);
        }

    }
    @HttpDelete
    global static void deleteDoc() {
        String docId = RestContext.request.params.get('docId');
        Logger.info('RI_VDocAPIDocsController: Delete Documents Request: ' + docId);
        RI_VDocFileResponse response = RI_VDocAPIService.deleteDocument(docId);
        if (response != null && response.getStatusCode() == 200){
            Logger.info('RI_VDocAPIDocsController: Document deleted'); 
            RI_VDocHTTPUtilService.setResponse(response,200);
        } else {
            Logger.error('RI_VDocAPIDocsController: Failed to delete file. Status:' 
                    + response.getStatusCode() + ' ' + response.getMessage());
            RI_VDocHTTPUtilService.setResponse(new RI_VDocFileResponse(
                 'RI_VDocAPIDocsController: Failed to delete file', response.getStatusCode()
                 ),response.getStatusCode());
        }
    }

    @HttpGet
    global static void downloadDoc() {
        String docId = RestContext.request.params.get('docId');
        Logger.info('RI_VDocAPIDocsController: download Document Request : ' + docId);
        RI_VDocDownloadFileResponse response = RI_VDocAPIService.downloadDocument(docId);
        if (response != null && response.getStatusCode() == 200){
            Logger.info('RI_VDocAPIDocsController: Document found');
            RI_VDocHTTPUtilService.setResponse(response,200);
        } else {
            Logger.error('RI_VDocAPIDocsController: Failed to get file. Status:'
                + response.getStatusCode() + ' ' + response.getMessage());
            RI_VDocHTTPUtilService.setResponse(new RI_VDocFileResponse(
                 'RI_VDocAPIDocsController: Failed to get file', response.getStatusCode()
                 ),response.getStatusCode());
        }
    }
}