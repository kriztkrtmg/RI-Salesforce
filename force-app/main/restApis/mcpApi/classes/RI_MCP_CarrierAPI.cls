/**
 * @description       : MCP REST endpoint for Carrier Library and Carrier Appointment features.
 *                      Routes GET requests to RI_CarrierLibraryExtractor and
 *                      RI_CarrierAppointmentController based on the URL path suffix.
 *                        GET /api/v2/mcp/carriers/library?states=TX&lobs=HOME&carrierName=Safeco&raterAvailabilities=Yes
 *                            -> RI_CarrierLibraryExtractor.getAllCarrier
 *                        GET /api/v2/mcp/carriers/appointments?state=TX&carrier=Safeco&carrierCode=SAF&agent=John&agentRole=Producer
 *                            -> RI_CarrierAppointmentController.getAppointments
 *                        GET /api/v2/mcp/carriers/appointments/states
 *                            -> RI_CarrierAppointmentController.getStatePicklistValues
 * @author            : MCP Integration
 * @group             : MCP API
 * @last modified on  : 03-23-2026
 **/
@RESTResource(urlMapping='/api/v2/mcp/carriers/*')
global with sharing class RI_MCP_CarrierAPI {
    private static final String BASE_PATH = '/api/v2/mcp/carriers';
    private static final String RESOURCE_LIBRARY = 'library';
    private static final String RESOURCE_APPOINTMENTS = 'appointments';
    private static final String SUB_RESOURCE_STATES = 'states';

    /**
     * @description Routes GET requests to the appropriate carrier retrieval method.
     *   GET /api/v2/mcp/carriers/library                   -> getAllCarrier
     *   GET /api/v2/mcp/carriers/appointments              -> getAppointments
     *   GET /api/v2/mcp/carriers/appointments/states       -> getStatePicklistValues
     */
    @HttpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;
            Logger.info('MCP Carrier GET request URI: ' + requestUri);

            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();
            if (pathSuffix.startsWith('/')) {
                pathSuffix = pathSuffix.substring(1);
            }
            List<String> segments = pathSuffix.split('/');

            if (segments.isEmpty() || String.isBlank(segments[0])) {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Resource not specified.');
                return;
            }

            String resource = segments[0];

            if (RESOURCE_LIBRARY.equals(resource)) {
                handleGetLibrary();
            } else if (RESOURCE_APPOINTMENTS.equals(resource)) {
                if (segments.size() >= 2 && SUB_RESOURCE_STATES.equals(segments[1])) {
                    handleGetAppointmentStates();
                } else {
                    handleGetAppointments();
                }
            } else {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Unknown resource: ' + resource);
            }
        } catch (RI_ServiceException ex) {
            Logger.error('MCP Carrier GET service error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Carrier GET unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleGetLibrary() {
        Map<String, String> params = RestContext.request.params;
        // Accept both singular and plural param names for flexibility
        String states = params.containsKey('states') ? params.get('states') : params.get('state');
        String lobs = params.containsKey('lobs') ? params.get('lobs') : params.get('lob');
        String carrierName = params.containsKey('carrierName') ? params.get('carrierName') : params.get('name');
        String raterAvailabilities = params.containsKey('raterAvailabilities')
            ? params.get('raterAvailabilities')
            : params.get('hasRater');

        // Pass empty strings instead of null to avoid NullPointerException in escapeSingleQuotes
        List<Carrier_Library__c> carriers = RI_CarrierLibraryExtractor.getAllCarrier(
            states != null ? states : '',
            lobs != null ? lobs : '',
            carrierName != null ? carrierName : '',
            raterAvailabilities != null ? raterAvailabilities : ''
        );

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(carriers);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleGetAppointments() {
        Map<String, String> params = RestContext.request.params;
        String state = params.get('state');
        String carrier = params.get('carrier');
        String carrierCode = params.get('carrierCode');
        String agent = params.get('agent');
        String agentRole = params.get('agentRole');

        List<Appointment__c> appointments = RI_CarrierAppointmentController.getAppointments(
            state,
            carrier,
            carrierCode,
            agent,
            agentRole
        );

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(appointments);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleGetAppointmentStates() {
        List<String> states = RI_CarrierAppointmentController.getStatePicklistValues();

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(states);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('MCP Carrier error response [' + responseCode.getCode() + ']: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
