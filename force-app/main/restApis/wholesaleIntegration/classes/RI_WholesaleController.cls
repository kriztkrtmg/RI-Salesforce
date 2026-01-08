/**
 * @description       :
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 12-18-2025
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
            Logger.info('Creating personal submission');
            createPersonalSubmission();
            // sendError(RI_ResponseCode.BAD_REQUEST, 'Personal submission not supported yet');
        } else {
            sendError(RI_ResponseCode.NOT_FOUND, 'Path not found');
        }
    }

    private static void createCommercialSubmission() {
        try {
            Logger.info('Received commercial submission with payload: ' + request.requestBody.toString());
            RI_WholesaleDTO.CommercialDTO commercialDTO;
            try {
                commercialDTO = (RI_WholesaleDTO.CommercialDTO) JSON.deserialize(
                    request.requestBody.toString(),
                    RI_WholesaleDTO.CommercialDTO.class
                );
                if (commercialDTO == null) {
                    sendError(
                        RI_ResponseCode.BAD_REQUEST,
                        'Invalid request payload: ' + request.requestBody.toString()
                    );
                    return;
                }
            } catch (Exception e) {
                Logger.error('JSON deserialization error: ' + e.getMessage());
                sendError(RI_ResponseCode.BAD_REQUEST, 'Invalid JSON format: ' + e.getMessage());
                return;
            }

            Map<String, Object> data = RI_WholesaleService.createCommercialSubmission(commercialDTO);
            sendSuccess(RI_ResponseCode.CREATED, 'Commercial submission created successfully', data);
        } catch (Exception e) {
            Logger.error('Error creating commercial submission: ' + e.getMessage());
            sendError(e);
        } finally {
            Logger.saveLog();
        }
    }

    private static void createPersonalSubmission() {
        try {
            Logger.info('Received personal submission with payload: ' + request.requestBody.toString());
            RI_WholesaleDTO.PersonalDTO personalDTO;
            try {
                personalDTO = (RI_WholesaleDTO.PersonalDTO) JSON.deserialize(
                    request.requestBody.toString(),
                    RI_WholesaleDTO.PersonalDTO.class
                );
                if (personalDTO == null) {
                    sendError(
                        RI_ResponseCode.BAD_REQUEST,
                        'Invalid request payload: ' + request.requestBody.toString()
                    );
                    return;
                }
            } catch (Exception e) {
                Logger.error('JSON deserialization error: ' + e.getMessage());
                sendError(RI_ResponseCode.BAD_REQUEST, 'Invalid JSON format: ' + e.getMessage());
                return;
            }

            Map<String, Object> data = RI_WholesaleService.createPersonalSubmission(personalDTO);
            sendSuccess(RI_ResponseCode.CREATED, 'Personal submission created successfully', data);
        } catch (Exception e) {
            Logger.error('Error creating personal submission: ' + e.getMessage());
            sendError(e);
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
     * @description Sends an error response using the exception (preserves exception type and auto-maps response code).
     * @param e The exception to send
     */
    private static void sendError(Exception e) {
        RI_ErrorResponse errorResponse = new RI_ErrorResponse(e);
        RI_ApiResponseHelper.setResponse(errorResponse);
    }

    /**
     * @description Sends an error response with the given status code and message (for cases without an exception).
     * @param code The response code.
     * @param message The error message.
     */
    private static void sendError(RI_ResponseCode code, String message) {
        CalloutException error = new CalloutException(message);
        RI_ErrorResponse errorResponse = new RI_ErrorResponse(code, new List<RI_ApiError>{ new RI_ApiError(error) });
        RI_ApiResponseHelper.setResponse(errorResponse);
    }
}
