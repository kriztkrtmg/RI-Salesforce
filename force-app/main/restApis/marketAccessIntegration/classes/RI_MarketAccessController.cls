/**
 * @description       : REST Controller for Market Access API to fetch carrier market access data
 * @author            : Saurav Upreti
 * @group             :
 * @last modified on  : 12-24-2025
 * @last modified by  : Saurav Upreti
 **/
@RestResource(urlMapping='/api/v1/market-access/*')
global with sharing class RI_MarketAccessController {
    public static RestRequest request = RestContext.request;
    public static RestResponse response = RestContext.response;
    private static final String BASE_PATH = '/api/v1/market-access/';
    private static final String CARRIERS_PATH = 'carriers';

    /**
     * @description Handles the GET request for the market access API
     */
    @HttpGet
    global static void handleGet() {
        response.addHeader('Content-Type', 'application/json');
        String uri = request.requestURI;
        String path = uri.substringAfter(BASE_PATH);

        if (path.equalsIgnoreCase(CARRIERS_PATH)) {
            Logger.info('Getting market access carriers');
            getCarriers();
        } else {
            sendError(RI_ResponseCode.NOT_FOUND, 'Path not found: ' + path);
        }
    }

    /**
     * @description Gets carriers based on query parameters
     */
    private static void getCarriers() {
        try {
            Logger.info('Received request: ' + request.requestURI);
            
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = parseRequestParams();
            
            if (requestDTO == null) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'Invalid request parameters');
                return;
            }
            
            Map<String, Object> data = RI_MarketAccessService.getMarketAccessCarriers(requestDTO);
            
            sendSuccess(RI_ResponseCode.OK, 'Carriers retrieved successfully', data);
            
        } catch (RI_MissingParamException e) {
            Logger.error('Missing parameter error: ' + e.getMessage());
            sendError(RI_ResponseCode.BAD_REQUEST, e.getMessage());
        } catch (Exception e) {
            Logger.error('Error getting carriers: ' + e.getMessage());
            sendError(e);
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Parses query parameters into request DTO
     * @return MarketAccessRequestDTO populated with query parameters
     */
    private static RI_MarketAccessDTO.MarketAccessRequestDTO parseRequestParams() {
        Map<String, String> params = request.params;
        RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
        
        requestDTO.policyId = params.get('policyId');
        requestDTO.riskState = params.get('riskState');
        requestDTO.policyType = params.get('policyType');
        requestDTO.department = params.get('department');
        
        requestDTO.raterAvailable = parseBooleanParam(params, 'raterAvailable');
        requestDTO.includeAppointments = parseBooleanParam(params, 'includeAppointments');
        requestDTO.includeMarketShare = parseBooleanParam(params, 'includeMarketShare');
        
        return requestDTO;
    }

    /**
     * @description Parses a boolean parameter from the params map
     * @param params Map of query parameters
     * @param key The parameter key
     * @return Boolean value or null if not present
     */
    private static Boolean parseBooleanParam(Map<String, String> params, String key) {
        return params.containsKey(key) ? Boolean.valueOf(params.get(key)) : null;
    }

    /**
     * @description Sends a success response with the given status code, message and data
     * @param code The response code
     * @param message The success message
     * @param data The data to be sent in the response
     */
    private static void sendSuccess(RI_ResponseCode code, String message, Map<String, Object> data) {
        RI_SuccessResponse successResponse = new RI_SuccessResponse(code);
        successResponse.setMessage(message);
        successResponse.setData(data);
        RI_ApiResponseHelper.setResponse(successResponse);
    }

    /**
     * @description Sends an error response using the exception (preserves exception type and auto-maps response code)
     * @param e The exception to send
     */
    private static void sendError(Exception e) {
        RI_ErrorResponse errorResponse = new RI_ErrorResponse(e);
        RI_ApiResponseHelper.setResponse(errorResponse);
    }

    /**
     * @description Sends an error response with the given status code and message (for cases without an exception)
     * @param code The response code
     * @param message The error message
     */
    private static void sendError(RI_ResponseCode code, String message) {
        CalloutException error = new CalloutException(message);
        RI_ErrorResponse errorResponse = new RI_ErrorResponse(code, new List<RI_ApiError>{ new RI_ApiError(error) });
        RI_ApiResponseHelper.setResponse(errorResponse);
    }
}