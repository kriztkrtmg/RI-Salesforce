/**
 * @description       : MCP REST endpoint for Carrier Library and Carrier Appointment features.
 *                      The /library route is backed by Carrier_Attribute__c (the legacy
 *                      Carrier_Library__c object has been retired).
 *                        GET /api/v2/mcp/carriers/library?states=TX&lobs=HOME&carrierName=Safeco&raterAvailabilities=Yes
 *                            -> Carrier_Attribute__c query
 *                        GET /api/v2/mcp/carriers/appointments?state=TX&carrier=Safeco&carrierCode=SAF&agent=John&agentRole=Producer
 *                            -> RI_CarrierAppointmentController.getAppointments
 *                        GET /api/v2/mcp/carriers/appointments/states
 *                            -> RI_CarrierAppointmentController.getStatePicklistValues
 * @author            : MCP Integration
 * @group             : MCP API
 * @last modified on  : 05-18-2026
 **/
@RESTResource(urlMapping='/api/v2/mcp/carriers/*')
global with sharing class RI_MCP_CarrierAPI {
    private static final String BASE_PATH = '/api/v2/mcp/carriers';
    private static final String RESOURCE_LIBRARY = 'library';
    private static final String RESOURCE_APPOINTMENTS = 'appointments';
    private static final String SUB_RESOURCE_STATES = 'states';
    private static final String LIST_SEPARATOR = ',';

    /**
     * @description Routes GET requests to the appropriate carrier retrieval method.
     *   GET /api/v2/mcp/carriers/library                   -> queries Carrier_Attribute__c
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
        String states = params.containsKey('states') ? params.get('states') : params.get('state');
        String lobs = params.containsKey('lobs') ? params.get('lobs') : params.get('lob');
        String carrierName = params.containsKey('carrierName') ? params.get('carrierName') : params.get('name');
        String raterAvailabilities = params.containsKey('raterAvailabilities')
            ? params.get('raterAvailabilities')
            : params.get('hasRater');

        List<CarrierLibraryEntry> carriers = queryCarrierLibrary(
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

    private static List<CarrierLibraryEntry> queryCarrierLibrary(
        String states,
        String lobs,
        String carrierName,
        String raterAvailabilities
    ) {
        List<String> selectedStates = String.isNotBlank(states) ? states.split(LIST_SEPARATOR) : null;
        List<String> selectedLobs = String.isNotBlank(lobs) ? lobs.split(LIST_SEPARATOR) : null;
        String carrierSearchText = '%' + String.escapeSingleQuotes(carrierName) + '%';
        Boolean raterFilterRequested = String.isNotBlank(raterAvailabilities);
        Boolean raterAvailableValue = parseRaterAvailability(raterAvailabilities);

        List<String> whereClauses = new List<String>();
        whereClauses.add('Source__c = \'Renegade\'');
        if (selectedStates != null) {
            whereClauses.add('State__c IN :selectedStates');
        }
        if (selectedLobs != null) {
            whereClauses.add('Appointed_LOBs__c IN :selectedLobs');
        }
        if (String.isNotBlank(carrierName)) {
            whereClauses.add('Carrier__r.Name LIKE :carrierSearchText');
        }
        if (raterFilterRequested) {
            whereClauses.add('Rater_Available__c = :raterAvailableValue');
        }

        String query =
            'SELECT Id, State__c, Appointed_LOBs__c, Carrier__r.Name, Appointment_Status__c, ' +
            'Rater_Available__c, Quoting_Portal_URL__c FROM Carrier_Attribute__c';
        if (!whereClauses.isEmpty()) {
            query += ' WHERE ' + String.join(whereClauses, ' AND ');
        }
        query += ' ORDER BY State__c';

        List<Carrier_Attribute__c> records = Database.query(query);
        List<CarrierLibraryEntry> results = new List<CarrierLibraryEntry>();
        for (Carrier_Attribute__c ca : records) {
            results.add(new CarrierLibraryEntry(ca));
        }
        return results;
    }

    private static Boolean parseRaterAvailability(String value) {
        if (String.isBlank(value)) {
            return false;
        }
        String normalized = value.trim().toLowerCase();
        return normalized == 'yes' || normalized == 'true' || normalized == 'enabled' || normalized == 'y';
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

    /**
     * @description Stable response shape for /library, sourced from Carrier_Attribute__c.
     *              Field names mirror the legacy Carrier_Library__c response so existing
     *              MCP clients don't need to change.
     */
    global class CarrierLibraryEntry {
        public Id id;
        public String state;
        public String lob;
        public String carrier;
        public String renegadeAppointment;
        public Boolean raterAvailable;
        public String link;

        public CarrierLibraryEntry(Carrier_Attribute__c source) {
            this.id = source.Id;
            this.state = source.State__c;
            this.lob = source.Appointed_LOBs__c;
            this.carrier = source.Carrier__r != null ? source.Carrier__r.Name : null;
            // DTO property name 'renegadeAppointment' intentionally retained for MCP-consumer backward compatibility.
            // The backing SF field was renamed Appointment__c → Appointment_Status__c (avoiding the Appointment__c
            // SObject name collision); the JSON contract emitted to clients is unchanged.
            this.renegadeAppointment = source.Appointment_Status__c;
            this.raterAvailable = source.Rater_Available__c;
            this.link = source.Quoting_Portal_URL__c;
        }
    }
}
