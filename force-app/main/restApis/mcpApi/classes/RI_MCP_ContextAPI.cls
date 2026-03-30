/**
 * @description REST endpoint that returns contextual data for a given record.
 */
@RESTResource(urlMapping='/api/v2/mcp/context/*')
global with sharing class RI_MCP_ContextAPI {
    private static final String BASE_PATH = '/api/v2/mcp/context/';

    /** @description Handles GET requests to retrieve context for a record ID. */
    @HttpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;
            String recordId = requestUri.substringAfter(BASE_PATH).trim();

            if (String.isEmpty(recordId)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Record ID is required.');
                return;
            }

            handleGetContext(recordId);
        } catch (Exception ex) {
            Logger.error('RI_MCP_ContextAPI.doGet error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleGetContext(String recordId) {
        RI_ContextBuilder builder = new RI_ContextBuilder(recordId);
        builder.buildContext();

        Map<String, Object> contextResponse = new Map<String, Object>();

        if (builder.hasAccountData()) {
            contextResponse.put('account', builder.getAccountData());
        }
        if (builder.hasPolicyData()) {
            contextResponse.put('policies', builder.getPolicyData());
        }
        if (builder.hasCallLogData()) {
            contextResponse.put('callLogs', builder.getCallLogData());
        }
        if (builder.hasOpenTasksData()) {
            contextResponse.put('openTasks', builder.getOpenTasksData());
        }
        if (builder.hasEmailData()) {
            contextResponse.put('emails', builder.getEmailData());
        }
        if (builder.hasSMSData()) {
            contextResponse.put('smsEvents', builder.getSMSData());
        }

        RI_SuccessResponse resp;
        if (contextResponse.isEmpty()) {
            resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
            resp.setMessage('No context data found for record ID: ' + recordId);
        } else {
            resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Context data retrieved for record ID: ' + recordId);
            resp.setData(contextResponse);
        }
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('RI_MCP_ContextAPI error: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
