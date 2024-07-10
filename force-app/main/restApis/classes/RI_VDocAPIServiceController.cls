/**
 * @description       : Controller class for VDoc Management
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-10-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
@RestResource(urlMapping='/vdocs')
global with sharing class RI_VDocAPIServiceController {
    @HttpPost
    @RestResource(urlMapping='/file')
    public static JSON uploadFile() {
        try {
            Logger.info('RI_VDocAPIServiceController: Upload Request: ' + RestContext.request.requestBody.toString()); 

            // Deserialize request body
            RI_VDocUploadFileRequest request = JSON.deserialize(
                RestContext.request.requestBody.toString(),
                RI_VDocUploadFileRequest.class
            );
            
            // Call the upload service
            RI_VDocFileResponse response = RI_VDocAPIService.uploadFile(request);
            
            // Handle successful response
            if (response == null) {
                // Handle null response (unexpected situation)
                Logger.error('RI_VDocAPIServiceController: Unexpected error: No response received'); 
                return JSON.serialize(new RI_VDocFileResponse(
                    'Unexpected error: No response received', 500
                ));
            } else {
                JSON jsonResponse = JSON.serialize(response);
                Logger.info('RI_VDocAPIServiceController: Upload response: ' + jsonResponse); 
                return jsonResponse;
            }
        } catch (Exception e) {
            // Handle unexpected exceptions
            Logger.error('VDoc Upload: Unexpected error: ' + e.getMessage()); 
            RI_VDocFileResponse errorResponse = new RI_VDocFileResponse(
                'RI_VDocAPIServiceController: Error uploading file: ' + e.getMessage(), 500
            );
            return JSON.serialize(errorResponse); 
        }
    }

    @HttpPost
    @RestResource(urlMapping='/documents')
    public static JSON getLinkedDocs() {
        try {
            Logger.info('RI_VDocAPIServiceController: Get Documents Request: ' + RestContext.request.requestBody.toString()); 

            // Deserialize request body
            RI_VDocLinkFileRequest request = JSON.deserialize(
                RestContext.request.requestBody.toString(),
                RI_VDocLinkFileRequest.class
            );
            
            // Call the upload service
            List<RI_VDocFileResponse> response = RI_VDocAPIService.searchLinkedDocument(request);
            
            // Handle successful response
            if (response == null) {
                // Handle null response (unexpected situation)
                Logger.error('RI_VDocAPIServiceController: Unexpected error: No response received'); 
                return JSON.serialize(new RI_VDocFileResponse(
                    'Unexpected error: No response received', 500
                ));
            } else if (response.size() == 0) {
                // Handle empty response
                Logger.error('RI_VDocAPIServiceController : Empty Response'); 
                return JSON.serialize(new RI_VDocFileResponse(
                    'No documents available', 200
                ));
            } else {
                JSON jsonResponse = JSON.serialize(response);
                Logger.info('RI_VDocAPIServiceController: Get Documents Response: ' + jsonResponse); 
                return jsonResponse;
            }
        } catch (Exception e) {
            // Handle unexpected exceptions
            Logger.error('RI_VDocAPIServiceController: Unexpected error: ' + e.getMessage()); 
            RI_VDocFileResponse errorResponse = new RI_VDocFileResponse(
                'Error uploading file: ' + e.getMessage(), 500
            );
            return JSON.serialize(errorResponse); 
        }

    }

}