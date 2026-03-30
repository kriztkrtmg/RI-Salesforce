/**
 * @description       : MCP REST endpoint for Lead Bank Pipeline features. Routes POST requests
 *                      to RI_LeadBankPipelineController and RI_LeadClaimController based on the URL path suffix.
 *                        POST /api/v2/mcp/leads/pipeline       -> getLeadBankPipelineData
 *                        POST /api/v2/mcp/leads/pipeline/count -> getLeadBankPipelineCounts
 *                        POST /api/v2/mcp/leads/assign         -> assignLead
 *                        POST /api/v2/mcp/leads/claim          -> claimLead (Lead_Bank__c)
 * @author            : MCP Integration
 * @group             : MCP API
 * @last modified on  : 03-23-2026
 **/
@RESTResource(urlMapping='/api/v2/mcp/leads/*')
global with sharing class RI_MCP_LeadAPI {
    private static final String BASE_PATH = '/api/v2/mcp/leads';
    private static final String RESOURCE_PIPELINE = 'pipeline';
    private static final String SUB_RESOURCE_COUNT = 'count';
    private static final String RESOURCE_ASSIGN = 'assign';
    private static final String RESOURCE_CLAIM = 'claim';

    /** @description Request body for lead pipeline data retrieval. */
    public class PipelineRequestBody {
        public RI_LeadBankPipelineExtractorDto params;
        public String category;
        public Boolean leadAdmin;
    }

    /** @description Request body for assigning a lead to a user. */
    public class AssignLeadBody {
        public String policyId;
        public String assignedToUserId;
        public String assignWindowDate;
        public String assignType;
    }

    /** @description Request body for claiming a lead bank record. */
    public class ClaimLeadBody {
        public String leadId;
    }

    /**
     * @description Routes POST requests to the appropriate lead pipeline action method.
     *   POST /api/v2/mcp/leads/pipeline       -> getLeadBankPipelineData
     *   POST /api/v2/mcp/leads/pipeline/count -> getLeadBankPipelineCounts
     *   POST /api/v2/mcp/leads/assign         -> assignLead
     *   POST /api/v2/mcp/leads/claim          -> claimLead
     */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String body = RestContext.request.requestBody != null ? RestContext.request.requestBody.toString() : null;

            Logger.info('MCP Lead POST request URI: ' + requestUri);

            if (String.isBlank(body)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();
            if (pathSuffix.startsWith('/')) {
                pathSuffix = pathSuffix.substring(1);
            }
            List<String> segments = pathSuffix.split('/');
            String resource = segments.isEmpty() ? '' : segments[0];

            if (RESOURCE_PIPELINE.equals(resource)) {
                if (segments.size() >= 2 && SUB_RESOURCE_COUNT.equals(segments[1])) {
                    handlePipelineCount(body);
                } else {
                    handlePipelineData(body);
                }
            } else if (RESOURCE_ASSIGN.equals(resource)) {
                handleAssignLead(body);
            } else if (RESOURCE_CLAIM.equals(resource)) {
                handleClaimLead(body);
            } else {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Unknown resource: ' + resource);
            }
        } catch (JSONException ex) {
            Logger.error('MCP Lead POST JSON parse error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
        } catch (RI_ServiceException ex) {
            Logger.error('MCP Lead POST service error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Lead POST unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void handlePipelineData(String body) {
        PipelineRequestBody req = (PipelineRequestBody) JSON.deserialize(body, PipelineRequestBody.class);

        if (req == null || req.params == null) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'params is required.');
            return;
        }

        String category = req.category != null ? req.category : '';
        Boolean leadAdmin = req.leadAdmin != null ? req.leadAdmin : false;

        // Call internal method directly to avoid RI_ServiceException from @AuraEnabled wrapper
        List<VRNA__Policy__c> records = RI_LeadBankPipelineController.getLeadBankPipelineDataInternal(
            req.params,
            category,
            leadAdmin
        );

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(records);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handlePipelineCount(String body) {
        PipelineRequestBody req = (PipelineRequestBody) JSON.deserialize(body, PipelineRequestBody.class);

        if (req == null || req.params == null) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'params is required.');
            return;
        }

        String category = req.category != null ? req.category : '';
        Boolean leadAdmin = req.leadAdmin != null ? req.leadAdmin : false;

        // Call internal method directly to avoid RI_ServiceException from @AuraEnabled wrapper
        Integer count = RI_LeadBankPipelineController.getLeadBankPipelineCountsInternal(
            req.params,
            category,
            leadAdmin
        );

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(count);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleAssignLead(String body) {
        AssignLeadBody req = (AssignLeadBody) JSON.deserialize(body, AssignLeadBody.class);

        if (req == null || String.isBlank(req.policyId)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'policyId is required.');
            return;
        }
        if (String.isBlank(req.assignType)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'assignType is required.');
            return;
        }

        Id policyId;
        try {
            policyId = Id.valueOf(req.policyId);
        } catch (Exception ex) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid policyId: ' + req.policyId);
            return;
        }

        Id assignedToUserId;
        if (String.isNotBlank(req.assignedToUserId)) {
            try {
                assignedToUserId = Id.valueOf(req.assignedToUserId);
            } catch (Exception ex) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid assignedToUserId: ' + req.assignedToUserId);
                return;
            }
        }

        Date assignWindowDate;
        if (String.isNotBlank(req.assignWindowDate)) {
            try {
                assignWindowDate = Date.valueOf(req.assignWindowDate);
            } catch (Exception ex) {
                sendErrorResponse(
                    RI_ResponseCode.BAD_REQUEST,
                    'Invalid assignWindowDate format (expected YYYY-MM-DD): ' + req.assignWindowDate
                );
                return;
            }
        }

        RI_LeadBankPipelineController.AssignLeadParams assignParams = new RI_LeadBankPipelineController.AssignLeadParams();
        assignParams.policyId = policyId;
        assignParams.assignedToUserId = assignedToUserId;
        assignParams.assignWindowDate = assignWindowDate;
        assignParams.assignType = req.assignType;

        // Call internal method directly to avoid RI_ServiceException from @AuraEnabled wrapper
        Boolean success = RI_LeadBankPipelineController.assignLeadInternal(assignParams);

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(success);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleClaimLead(String body) {
        ClaimLeadBody req = (ClaimLeadBody) JSON.deserialize(body, ClaimLeadBody.class);

        if (req == null || String.isBlank(req.leadId)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'leadId is required.');
            return;
        }

        Id leadId;
        try {
            leadId = Id.valueOf(req.leadId);
        } catch (Exception ex) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid leadId: ' + req.leadId);
            return;
        }

        // Call internal method directly to avoid RI_ServiceException from @AuraEnabled wrapper
        Map<String, Object> result = RI_LeadClaimController.claimLeadInternal(leadId);

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(result);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('MCP Lead error response [' + responseCode.getCode() + ']: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
