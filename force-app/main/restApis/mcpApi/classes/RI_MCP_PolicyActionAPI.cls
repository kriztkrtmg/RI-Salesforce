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
        } catch (RI_ServiceException ex) {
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
        // Provide reasonable defaults for optional fields
        if (String.isBlank(dto.subject)) {
            dto.subject = 'Follow-Up';
        }
        if (String.isBlank(dto.priority)) {
            dto.priority = 'Normal';
        }
        RI_PolicyPipelineBulkActionService.createFollowUpTasks(dto);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Follow-up tasks created successfully.');
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleMarkLost(String body) {
        List<RI_MarkAsLostDto> lostPoliciesData;

        // Accept both {"policyIds":[...], "reason":"..."} and [{policyId, lostReason, ...}]
        Object parsed = JSON.deserializeUntyped(body);
        if (parsed instanceof Map<String, Object>) {
            Map<String, Object> singleReq = (Map<String, Object>) parsed;
            if (singleReq.containsKey('policyIds')) {
                lostPoliciesData = expandMarkLostRequest(singleReq);
            } else {
                // Single RI_MarkAsLostDto object
                lostPoliciesData = new List<RI_MarkAsLostDto>{
                    (RI_MarkAsLostDto) JSON.deserialize(body, RI_MarkAsLostDto.class)
                };
            }
        } else {
            lostPoliciesData = (List<RI_MarkAsLostDto>) JSON.deserialize(body, List<RI_MarkAsLostDto>.class);
        }

        if (lostPoliciesData == null || lostPoliciesData.isEmpty()) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body must contain at least one policy.');
            return;
        }
        RI_PolicyPipelineBulkActionService.markAsLost(lostPoliciesData);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Policies marked as lost successfully.');
        RI_ApiResponseHelper.setResponse(resp);
    }

    /**
     * @description Expands a single request with policyIds into per-policy RI_MarkAsLostDto entries
     */
    private static List<RI_MarkAsLostDto> expandMarkLostRequest(Map<String, Object> request) {
        List<RI_MarkAsLostDto> result = new List<RI_MarkAsLostDto>();
        List<Object> policyIds = (List<Object>) request.get('policyIds');
        String reason = String.valueOf(request.get('reason'));
        String notes = String.valueOf(request.get('notes'));

        for (Object policyIdObj : policyIds) {
            RI_MarkAsLostDto dto = new RI_MarkAsLostDto();
            dto.policyId = String.valueOf(policyIdObj);
            dto.lostReason = reason;
            dto.detailedLostReason = notes;
            result.add(dto);
        }
        return result;
    }

    private static void handleUpdateFollowUp(String body) {
        Object parsed = JSON.deserializeUntyped(body);
        List<Map<String, Object>> updateFollowUpData;

        // Accept both a single object and an array
        if (parsed instanceof List<Object>) {
            updateFollowUpData = new List<Map<String, Object>>();
            for (Object item : (List<Object>) parsed) {
                updateFollowUpData.add((Map<String, Object>) item);
            }
        } else if (parsed instanceof Map<String, Object>) {
            Map<String, Object> singleRequest = (Map<String, Object>) parsed;
            // If the single object has policyIds, expand into per-policy maps
            if (singleRequest.containsKey('policyIds')) {
                updateFollowUpData = expandUpdateFollowUpRequest(singleRequest);
            } else {
                updateFollowUpData = new List<Map<String, Object>>{ singleRequest };
            }
        } else {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body must be an object or a non-empty list.');
            return;
        }

        if (updateFollowUpData == null || updateFollowUpData.isEmpty()) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body must contain at least one policy update.');
            return;
        }
        RI_PolicyPipelineBulkActionService.updateFollowUp(updateFollowUpData);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Follow-up records updated successfully.');
        RI_ApiResponseHelper.setResponse(resp);
    }

    /**
     * @description Expands a single request with policyIds into per-policy Map entries
     *              for RI_PolicyPipelineBulkActionService.updateFollowUp
     */
    private static List<Map<String, Object>> expandUpdateFollowUpRequest(Map<String, Object> request) {
        List<Map<String, Object>> result = new List<Map<String, Object>>();
        List<Object> policyIds = (List<Object>) request.get('policyIds');
        String followUpDate = String.valueOf(request.get('followUpDate'));
        String reason = String.valueOf(request.get('reason'));

        for (Object policyIdObj : policyIds) {
            Map<String, Object> entry = new Map<String, Object>();
            entry.put('policyId', String.valueOf(policyIdObj));
            entry.put('newFollowUpDate', followUpDate);
            entry.put('newFollowUpReason', reason);
            result.add(entry);
        }
        return result;
    }

    private static void handleSendPortalLinks(String body) {
        List<String> policyIds;
        // Accept both {"policyIds": [...]} and a plain array [...]
        Object parsed = JSON.deserializeUntyped(body);
        if (parsed instanceof Map<String, Object>) {
            Map<String, Object> reqMap = (Map<String, Object>) parsed;
            List<Object> ids = (List<Object>) reqMap.get('policyIds');
            if (ids != null) {
                policyIds = new List<String>();
                for (Object id : ids) {
                    policyIds.add(String.valueOf(id));
                }
            }
        } else if (parsed instanceof List<Object>) {
            policyIds = new List<String>();
            for (Object id : (List<Object>) parsed) {
                policyIds.add(String.valueOf(id));
            }
        }
        if (policyIds == null || policyIds.isEmpty()) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'policyIds is required and must be a non-empty list.');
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
