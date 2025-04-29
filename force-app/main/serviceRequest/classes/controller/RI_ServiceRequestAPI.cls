@RestResource(urlMapping='/v1/service-request/*')
global without sharing class RI_ServiceRequestAPI {
    
    @HttpPost
    global static void doPost() {
        // Log the incoming request body for debugging
        String requestBody = RestContext.request.requestBody.toString();
        Logger.info('Create Service Request called: ' + requestBody);

        // Deserialize the request
        RI_ServiceRequestDto requestWrapper = (RI_ServiceRequestDto) JSON.deserialize(
            requestBody,
            RI_ServiceRequestDto.class
        );

        // Create the response DTO
        RI_ServiceRequestResponseDto response = new RI_ServiceRequestResponseDto();

        try {
            // Get the appropriate handler based on service type and subtype
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                requestWrapper.serviceType, 
                requestWrapper.serviceSubType
            );
            
            // Process the request
            String taskId = handler.processRequest(requestWrapper);
            
            // Set success response
            response.success = true;
            response.id = taskId;
            response.error = null;
            RestContext.response.statusCode = 200;
        } catch (Exception ex) {
            // Handle any errors
            Logger.error(ex.getMessage(), ex);
            response.success = false;
            response.id = null;
            response.error = ex.getMessage();
            
            // Set proper status code based on error type
            if (ex instanceof HandledException) {
                RestContext.response.statusCode = 400; // Bad request or business validation error
            } else {
                RestContext.response.statusCode = 500; // Internal server error
            }
        }

        // Return the response
        RestContext.response.addHeader('Content-Type', 'application/json');
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(response));
    }
}