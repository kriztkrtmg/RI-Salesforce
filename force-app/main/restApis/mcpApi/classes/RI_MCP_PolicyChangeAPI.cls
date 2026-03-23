/**
 * @description MCP REST endpoint for policy change (endorsement) operations. Routes incoming
 *              requests to RI_MCPPolicyChangeService based on the URL path suffix.
 *
 *              POST /api/v2/mcp/policies/changes                -> createPolicyChange
 *              POST /api/v2/mcp/policies/changes/update-status  -> updatePolicyChangeStatus
 *              POST /api/v2/mcp/policies/changes/reinstatement  -> createReinstatement
 *              GET  /api/v2/mcp/policies/changes/check-duplicate/{policyId} -> checkDuplicateNonRenewal
 *
 * @author      MCP Integration
 * @group       MCP API
 * @last modified on  : 03-23-2026
 */
@RESTResource(urlMapping='/api/v2/mcp/policies/changes/*')
global with sharing class RI_MCP_PolicyChangeAPI {
    private static final String BASE_PATH = '/api/v2/mcp/policies/changes';
    private static final String OPERATION_UPDATE_STATUS = '/update-status';
    private static final String OPERATION_REINSTATEMENT = '/reinstatement';
    private static final String OPERATION_CHECK_DUPLICATE = '/check-duplicate/';

    /**
     * @description Routes POST requests to the appropriate policy change service method.
     */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String body = RestContext.request.requestBody != null ? RestContext.request.requestBody.toString() : null;

            Logger.info('MCP Policy Change POST request URI: ' + requestUri);

            if (String.isBlank(body)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            String operation = requestUri.substringAfter(BASE_PATH).trim();

            if (OPERATION_UPDATE_STATUS.equals(operation)) {
                handleUpdateStatus(body);
            } else if (OPERATION_REINSTATEMENT.equals(operation)) {
                handleReinstatement(body);
            } else if (String.isBlank(operation) || '/'.equals(operation)) {
                handleCreatePolicyChange(body);
            } else {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Unknown operation: ' + operation);
            }
        } catch (JSONException ex) {
            Logger.error('MCP Policy Change JSON parse error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
        } catch (AuraHandledException ex) {
            Logger.error('MCP Policy Change service error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (IllegalArgumentException ex) {
            Logger.error('MCP Policy Change validation error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Policy Change unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Routes GET requests. Supports:
     *              GET /api/v2/mcp/policies/changes/check-duplicate/{policyId}
     */
    @HttpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;

            Logger.info('MCP Policy Change GET request URI: ' + requestUri);

            String suffix = requestUri.substringAfter(BASE_PATH).trim();

            if (suffix.startsWith(OPERATION_CHECK_DUPLICATE)) {
                String policyId = suffix.substringAfter(OPERATION_CHECK_DUPLICATE).trim();
                handleCheckDuplicate(policyId);
            } else {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Unknown GET operation: ' + suffix);
            }
        } catch (IllegalArgumentException ex) {
            Logger.error('MCP Policy Change GET validation error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Policy Change GET unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    // ─── Private Handlers ─────────────────────────────────────────────────────

    private static void handleCreatePolicyChange(String body) {
        RI_MCPPolicyChangeService.CreatePolicyChangeRequest request = (RI_MCPPolicyChangeService.CreatePolicyChangeRequest) JSON.deserialize(
            body,
            RI_MCPPolicyChangeService.CreatePolicyChangeRequest.class
        );
        RI_MCPPolicyChangeService.PolicyChangeResult result = RI_MCPPolicyChangeService.createPolicyChange(request);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.CREATED);
        resp.setMessage('Policy change created successfully.');
        resp.setData(result);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleUpdateStatus(String body) {
        RI_MCPPolicyChangeService.UpdatePolicyChangeRequest request = (RI_MCPPolicyChangeService.UpdatePolicyChangeRequest) JSON.deserialize(
            body,
            RI_MCPPolicyChangeService.UpdatePolicyChangeRequest.class
        );
        RI_MCPPolicyChangeService.PolicyChangeResult result = RI_MCPPolicyChangeService.updatePolicyChangeStatus(
            request
        );
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Policy change status updated successfully.');
        resp.setData(result);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleReinstatement(String body) {
        RI_MCPPolicyChangeService.CreatePolicyChangeRequest request = (RI_MCPPolicyChangeService.CreatePolicyChangeRequest) JSON.deserialize(
            body,
            RI_MCPPolicyChangeService.CreatePolicyChangeRequest.class
        );
        RI_MCPPolicyChangeService.PolicyChangeResult result = RI_MCPPolicyChangeService.createReinstatement(request);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.CREATED);
        resp.setMessage('Reinstatement created successfully.');
        resp.setData(result);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleCheckDuplicate(String policyId) {
        if (String.isBlank(policyId)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'policyId path parameter is required.');
            return;
        }
        Boolean exists = RI_MCPPolicyChangeService.checkDuplicateNonRenewal(policyId);
        Map<String, Boolean> resultMap = new Map<String, Boolean>{ 'exists' => exists };
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Duplicate non-renewal check completed.');
        resp.setData(resultMap);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('MCP Policy Change error response [' + responseCode.getCode() + ']: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
