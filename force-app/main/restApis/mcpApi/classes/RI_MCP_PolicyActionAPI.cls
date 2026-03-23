/**
 * @description       : MCP REST endpoint for Policy Pipeline bulk actions. Accepts POST requests
 *                      and delegates to RI_PolicyPipelineBulkActionService based on the URL path suffix.
 *                        POST /api/v2/mcp/policies/actions/follow-up        -> createFollowUpTasks
 *                        POST /api/v2/mcp/policies/actions/mark-lost        -> markAsLost
 *                        POST /api/v2/mcp/policies/actions/update-follow-up -> updateFollowUp
 *                        POST /api/v2/mcp/policies/actions/send-portal-links -> sendPortalLinks
 * @author            : MCP Integration
 * @group             : MCP API
 * @last modified on  : 03-23-2026
 **/
@RESTResource(urlMapping='/api/v2/mcp/policies/actions/*')
global with sharing class RI_MCP_PolicyActionAPI {
    private static final String BASE_PATH = '/api/v2/mcp/policies/actions';
    private static final String OPERATION_FOLLOW_UP = '/follow-up';
    private static final String OPERATION_MARK_LOST = '/mark-lost';
    private static final String OPERATION_UPDATE_FOLLOW_UP = '/update-follow-up';
    private static final String OPERATION_SEND_PORTAL_LINKS = '/send-portal-links';

    /**
     * @description Routes POST requests to the appropriate bulk action service method.
     */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String body = RestContext.request.requestBody != null ? RestContext.request.requestBody.toString() : null;

            Logger.info('MCP Policy Action request URI: ' + requestUri);

            if (String.isBlank(body)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            String operation = requestUri.substringAfter(BASE_PATH).trim();

            if (OPERATION_FOLLOW_UP.equals(operation)) {
                handleFollowUp(body);
            } else if (OPERATION_MARK_LOST.equals(operation)) {
                handleMarkLost(body);
            } else if (OPERATION_UPDATE_FOLLOW_UP.equals(operation)) {
                handleUpdateFollowUp(body);
            } else if (OPERATION_SEND_PORTAL_LINKS.equals(operation)) {
                handleSendPortalLinks(body);
            } else {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Unknown operation: ' + operation);
            }
        } catch (JSONException ex) {
            Logger.error('MCP Policy Action JSON parse error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
        } catch (AuraHandledException ex) {
            Logger.error('MCP Policy Action service error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Policy Action unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleFollowUp(String body) {
        RI_FollowUpTaskDto dto = (RI_FollowUpTaskDto) JSON.deserialize(body, RI_FollowUpTaskDto.class);
        if (dto == null || dto.policyIds == null || dto.policyIds.isEmpty()) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'policyIds is required.');
            return;
        }
        RI_PolicyPipelineBulkActionService.createFollowUpTasks(dto);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Follow-up tasks created successfully.');
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleMarkLost(String body) {
        List<RI_MarkAsLostDto> lostPoliciesData = (List<RI_MarkAsLostDto>) JSON.deserialize(
            body,
            List<RI_MarkAsLostDto>.class
        );
        if (lostPoliciesData == null || lostPoliciesData.isEmpty()) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body must be a non-empty list.');
            return;
        }
        RI_PolicyPipelineBulkActionService.markAsLost(lostPoliciesData);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Policies marked as lost successfully.');
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleUpdateFollowUp(String body) {
        List<Map<String, Object>> updateFollowUpData = (List<Map<String, Object>>) JSON.deserializeUntyped(body);
        if (updateFollowUpData == null || updateFollowUpData.isEmpty()) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body must be a non-empty list.');
            return;
        }
        RI_PolicyPipelineBulkActionService.updateFollowUp(updateFollowUpData);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Follow-up records updated successfully.');
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleSendPortalLinks(String body) {
        List<String> policyIds = (List<String>) JSON.deserialize(body, List<String>.class);
        if (policyIds == null || policyIds.isEmpty()) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body must be a non-empty list of policy IDs.');
            return;
        }
        RI_BulkActionResult result = RI_PolicyPipelineBulkActionService.sendPortalLinks(policyIds);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(result);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('MCP Policy Action error response [' + responseCode.getCode() + ']: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
