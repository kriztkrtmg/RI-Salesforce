/**
 * @description REST endpoint for the AI Receptionist (ElevenLabs / Vapi).
 *              Thin routing wrapper — all business logic lives in
 *              RI_ReceptionistLookupService.
 *
 *              Supported operations:
 *                POST /api/v2/mcp/receptionist/lookup
 *
 * @author      Claude / Renegade Engineering
 * @last modified on : 03-23-2026
 */
@RESTResource(urlMapping='/api/v2/mcp/receptionist/*')
global with sharing class RI_MCP_ReceptionistAPI {
    private static final String BASE_PATH = '/api/v2/mcp/receptionist/';

    /** @description Routes POST requests to the receptionist lookup service. */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();

            if (!'lookup'.equals(pathSuffix)) {
                sendErrorResponse(
                    RI_ResponseCode.BAD_REQUEST,
                    'Only /api/v2/mcp/receptionist/lookup is supported for POST.'
                );
                return;
            }

            if (RestContext.request.requestBody == null) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            RI_ReceptionistLookupService.LookupRequest lookupReq = (RI_ReceptionistLookupService.LookupRequest) JSON.deserialize(
                RestContext.request.requestBody.toString(),
                RI_ReceptionistLookupService.LookupRequest.class
            );

            if (lookupReq == null || String.isBlank(lookupReq.phone)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, '"phone" is a required field.');
                return;
            }

            RI_ReceptionistLookupService.LookupResponse lookupResponse = RI_ReceptionistLookupService.lookup(lookupReq);

            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Receptionist lookup completed.');
            resp.setData(lookupResponse);
            RI_ApiResponseHelper.setResponse(resp);
        } catch (Exception ex) {
            Logger.error('RI_MCP_ReceptionistAPI.doPost error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('RI_MCP_ReceptionistAPI error: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
