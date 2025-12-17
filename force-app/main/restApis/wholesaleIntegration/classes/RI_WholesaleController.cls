/**
 * @description       :
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 12-17-2025
 * @last modified by  : Sankalpa KC
 **/
@RestResource(urlMapping='/api/v1/wholesale/*')
global with sharing class RI_WholesaleController {
    public static RestRequest request = RestContext.request;
    public static RestResponse response = RestContext.response;
    private static final String BASE_PATH = '/api/v1/wholesale/';
    private static final String COMMERCIAL_PATH = 'commercial';
    private static final String PERSONAL_PATH = 'personal';

    /**
     * @description Handles the POST request for the wholesale integration.
     */
    @HttpPost
    global static void handlePost() {
        response.addHeader('Content-Type', 'application/json');
        String uri = request.requestURI;
        String path = uri.substringAfter(BASE_PATH);

        if (path.equalsIgnoreCase(COMMERCIAL_PATH)) {
            Logger.info('Creating commercial submission');
            createCommercialSubmission();
        } else if (path.equalsIgnoreCase(PERSONAL_PATH)) {
            sendError(RI_ResponseCode.BAD_REQUEST, 'Personal submission not supported yet');
        } else {
            sendError(RI_ResponseCode.NOT_FOUND, 'Path not found');
        }
    }

    private static void createCommercialSubmission() {
        try {
            Logger.info('Received commercial submission');
            RI_WholesaleDTO.CommercialDTO commercialDTO = (RI_WholesaleDTO.CommercialDTO) JSON.deserialize(
                request.requestBody.toString(),
                RI_WholesaleDTO.CommercialDTO.class
            );
            Map<String, Object> data = RI_WholesaleService.createCommercialSubmission(commercialDTO);
            sendSuccess(RI_ResponseCode.OK, 'Commercial submission created', data);
        } catch (Exception e) {
            Logger.error('Error creating commercial submission: ' + e.getMessage());
            sendError(RI_ResponseCode.SERVER_ERROR, e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Sends a success response with the given status code, message and data.
     * @param code The response code.
     * @param message The success message.
     * @param data The data to be sent in the response.
     */
    private static void sendSuccess(RI_ResponseCode code, String message, Map<String, Object> data) {
        RI_SuccessResponse successResponse = new RI_SuccessResponse(code);
        successResponse.setMessage(message);
        successResponse.setData(data);
        RI_ApiResponseHelper.setResponse(successResponse);
    }

    /**
     * @description Sends an error response with the given status code, message and array of error objects.
     * @param code The response code.
     * @param message The error message.
     */
    private static void sendError(RI_ResponseCode code, String message) {
        CalloutException error = new CalloutException(message);
        RI_ErrorResponse errorResponse = new RI_ErrorResponse(code, new List<RI_ApiError>{ new RI_ApiError(error) });
        RI_ApiResponseHelper.setResponse(errorResponse);
    }
}
