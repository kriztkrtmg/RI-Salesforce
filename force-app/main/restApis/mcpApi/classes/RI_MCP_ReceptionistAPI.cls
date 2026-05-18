/**
 * @description REST endpoint for the AI Receptionist (ElevenLabs / Vapi).
 *              Thin routing wrapper — all business logic lives in
 *              RI_ReceptionistLookupService and RI_MCPReceptionistTaskService.
 *
 *              Supported operations:
 *                POST /api/v2/mcp/receptionist/lookup
 *                POST /api/v2/mcp/receptionist/task
 *
 * @author      Claude / Renegade Engineering
 */
@RESTResource(urlMapping='/api/v2/mcp/receptionist/*')
global with sharing class RI_MCP_ReceptionistAPI {
    private static final String BASE_PATH = '/api/v2/mcp/receptionist/';

    /** @description Routes POST requests to the receptionist lookup or task service. */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();
            if (pathSuffix.endsWith('/')) {
                pathSuffix = pathSuffix.removeEnd('/');
            }

            if (RestContext.request.requestBody == null) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            if ('lookup'.equals(pathSuffix)) {
                handleLookup();
            } else if ('task'.equals(pathSuffix)) {
                handleCreateTask();
            } else {
                sendErrorResponse(
                    RI_ResponseCode.BAD_REQUEST,
                    'Unsupported POST path: "' +
                        pathSuffix +
                        '". Valid paths: /api/v2/mcp/receptionist/lookup, /api/v2/mcp/receptionist/task.'
                );
            }
        } catch (Exception ex) {
            Logger.error('RI_MCP_ReceptionistAPI.doPost error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST handlers
    // ─────────────────────────────────────────────────────────────────────────

    private static void handleLookup() {
        RI_ReceptionistLookupService.LookupRequest lookupReq;
        try {
            lookupReq = (RI_ReceptionistLookupService.LookupRequest) JSON.deserialize(
                RestContext.request.requestBody.toString(),
                RI_ReceptionistLookupService.LookupRequest.class
            );
        } catch (Exception ex) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
            return;
        }

        if (lookupReq == null || String.isBlank(lookupReq.phone)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, '"phone" is a required field.');
            return;
        }

        RI_ReceptionistLookupService.LookupResponse lookupResponse = RI_ReceptionistLookupService.lookup(lookupReq);

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Receptionist lookup completed.');
        resp.setData(lookupResponse);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleCreateTask() {
        RI_MCPReceptionistTaskService.TaskRequest taskReq;
        try {
            taskReq = (RI_MCPReceptionistTaskService.TaskRequest) JSON.deserialize(
                RestContext.request.requestBody.toString(),
                RI_MCPReceptionistTaskService.TaskRequest.class
            );
        } catch (Exception ex) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
            return;
        }

        Task createdTask;
        try {
            createdTask = RI_MCPReceptionistTaskService.createTask(taskReq);
        } catch (IllegalArgumentException iaEx) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, iaEx.getMessage());
            return;
        }

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Receptionist task created successfully.');
        resp.setData(createdTask);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('RI_MCP_ReceptionistAPI error: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
