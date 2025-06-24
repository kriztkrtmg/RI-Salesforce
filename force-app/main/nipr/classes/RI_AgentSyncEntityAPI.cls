/**
 * @class RI_AgentSyncEntityAPI
 * @description REST API endpoint for agent sync requests
 *
 * @author Binod Mishra
 * @created 2024
 */
@RESTResource(urlMapping='/v1/agent-sync/entities/*')
global with sharing class RI_AgentSyncEntityAPI {
    /**
     * @method doPost
     * @description Handles POST requests for agent sync requests.
     */
    @HttpPost
    global static void doPost() {
        try {
            Logger.info('Create agent sync requested: ' + RestContext.request.requestBody.toString());
            List<RI_AgentSyncRequest> requestWrapper = (List<RI_AgentSyncRequest>) JSON.deserialize(
                RestContext.request.requestBody.toString(),
                List<RI_AgentSyncRequest>.class
            );

            Logger.info('Agent sync request size: ' + requestWrapper.size());
            RI_AgentSyncEntityMapperBatch batch = new RI_AgentSyncEntityMapperBatch(requestWrapper);
            Database.executeBatch(batch);
        } catch (Exception ex) {
            Logger.error('Exception occurred: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @method sendErrorResponse
     * @description Sends an error response to the client.
     * @param responseCode The response code to send.
     * @param message The error message to send.
     */
    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('Error response: ' + responseCode + ' - ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
