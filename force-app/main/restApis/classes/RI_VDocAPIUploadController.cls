/**
 * @description       : Controller class for VDoc Upload Document
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-12-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
@RestResource(urlMapping='/vdocs/file')
global with sharing class RI_VDocAPIUploadController {
    @HttpPost
    global static void uploadFile() {
        try {
            Logger.info('RI_VDocAPIUploadController: Upload Request: ' + RestContext.request.requestBody.toString()); 

            // Deserialize request body
            RI_VDocUploadFileRequest request = (RI_VDocUploadFileRequest) JSON.deserialize(
                RestContext.request.requestBody.toString(), RI_VDocUploadFileRequest.class);
            
            // Call the upload service
            RI_VDocFileResponse response = RI_VDocAPIService.uploadFile(request);
            
            // Handle successful response
            if (response == null) {
                // Handle null response (unexpected situation)
                Logger.error('RI_VDocAPIUploadController: Unexpected error: No response received'); 
                setResponse(new RI_VDocFileResponse(
                                'Unexpected error: No response received', 500
                            ),500);
            } else if (response.getStatusCode() != 200)  {    
                Logger.error('RI_VDocAPIUploadController: Upload response: ' + JSON.serialize(response, true)); 
                setResponse(response, 500);
            } else {    
                Logger.info('RI_VDocAPIUploadController: Upload response: ' + JSON.serialize(response, true)); 
                setResponse(response, 200);
            }
        } catch (Exception e) {
            // Handle unexpected exceptions
            Logger.error('VDoc Upload: Unexpected error: ' + e.getMessage()); 
            RI_VDocFileResponse errorResponse = new RI_VDocFileResponse(
                'RI_VDocAPIUploadController: Error uploading file: ' + e.getMessage(), 500
            );
            setResponse(errorResponse, 500);
        }
    }

    public static void setResponse(Object response, Integer statusCode){
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(response, true));
        RestContext.response.statusCode = statusCode;
    }

    // @HttpPost
    // @RestResource(urlMapping='/documents')
    // public static JSON getLinkedDocs() {
    //     try {
    //         Logger.info('RI_VDocAPIUploadController: Get Documents Request: ' + RestContext.request.requestBody.toString()); 

    //         // Deserialize request body
    //         RI_VDocLinkFileRequest request = JSON.deserialize(
    //             RestContext.request.requestBody.toString(),
    //             RI_VDocLinkFileRequest.class
    //         );
            
    //         // Call the upload service
    //         List<RI_VDocFileResponse> response = RI_VDocAPIService.searchLinkedDocument(request);
            
    //         // Handle successful response
    //         if (response == null) {
    //             // Handle null response (unexpected situation)
    //             Logger.error('RI_VDocAPIUploadController: Unexpected error: No response received'); 
    //             return JSON.serialize(new RI_VDocFileResponse(
    //                 'Unexpected error: No response received', 500
    //             ));
    //         } else if (response.size() == 0) {
    //             // Handle empty response
    //             Logger.error('RI_VDocAPIUploadController : Empty Response'); 
    //             return JSON.serialize(new RI_VDocFileResponse(
    //                 'No documents available', 200
    //             ));
    //         } else {
    //             JSON jsonResponse = JSON.serialize(response);
    //             Logger.info('RI_VDocAPIUploadController: Get Documents Response: ' + jsonResponse); 
    //             return jsonResponse;
    //         }
    //     } catch (Exception e) {
    //         // Handle unexpected exceptions
    //         Logger.error('RI_VDocAPIUploadController: Unexpected error: ' + e.getMessage()); 
    //         RI_VDocFileResponse errorResponse = new RI_VDocFileResponse(
    //             'Error uploading file: ' + e.getMessage(), 500
    //         );
    //         return JSON.serialize(errorResponse); 
    //     }

    // }

}