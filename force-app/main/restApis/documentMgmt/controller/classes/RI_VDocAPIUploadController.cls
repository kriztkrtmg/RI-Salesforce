/**
 * @description       : Controller class for VDoc Upload Document
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-13-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
@RestResource(urlMapping='/vdocs/file')
global with sharing class RI_VDocAPIUploadController {
    @HttpPost
    global static void uploadFile() {
        try {
            // Deserialize request body
            RI_VDocUploadFileRequest request = (RI_VDocUploadFileRequest) JSON.deserialize(
                RestContext.request.requestBody.toString(), RI_VDocUploadFileRequest.class);

            Logger.info('RI_VDocAPIUploadController: Upload Request for: ' 
                    + request.fileName 
                    + '-' 
                    + request.policyId
                    + '-'
                    + request.fileCode); 
            
            // Call the upload service
            RI_VDocFileResponse response = RI_VDocAPIService.uploadFile(request);
            
            // Handle successful response
            if (response == null) {
                // Handle null response (unexpected situation)
                Logger.error('RI_VDocAPIUploadController: Unexpected error: No response received'); 
                RI_VDocHTTPUtilService.setResponse(new RI_VDocFileResponse(
                                'Unexpected error: No response received', 500
                            ),500);
            } else if (response.getStatusCode() != 200)  {    
                Logger.error('RI_VDocAPIUploadController: Upload response: ' + JSON.serialize(response, true)); 
                RI_VDocHTTPUtilService.setResponse(response, response.getStatusCode());
            } else {    
                Logger.info('RI_VDocAPIUploadController: Upload response: ' + JSON.serialize(response, true)); 
                RI_VDocHTTPUtilService.setResponse(response, 200);
            }
        } catch (Exception e) {
            // Handle unexpected exceptions
            Logger.error('VDoc Upload: Unexpected error: ' + e.getMessage()); 
            RI_VDocFileResponse errorResponse = new RI_VDocFileResponse(
                'RI_VDocAPIUploadController: Error uploading file: ' + e.getMessage(), 500
            );
            RI_VDocHTTPUtilService.setResponse(errorResponse, 500);
        }
    }
}