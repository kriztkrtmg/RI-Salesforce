/**
 * @description       : MCP REST endpoint for Policy Pipeline data. Accepts POST requests
 *                      with a JSON body matching RI_PolicyPipelineExtractorDto and delegates
 *                      to RI_PolicyPipelineExtractor based on the URL path suffix.
 * @author            : MCP Integration
 * @group             : MCP API
 * @last modified on  : 03-23-2026
 **/
@RESTResource(urlMapping='/api/v2/mcp/pipelines/policies/*')
global with sharing class RI_MCP_PolicyPipelineAPI {
    private static final String BASE_PATH = '/api/v2/mcp/pipelines/policies';
    private static final String OPERATION_COUNT = '/count';
    private static final String OPERATION_COUNTERS = '/counters';

    /**
     * @description Routes POST requests to the appropriate policy pipeline extractor method.
     *   POST /api/v2/mcp/pipelines/policies          -> getPolicyPipelineData
     *   POST /api/v2/mcp/pipelines/policies/count    -> getPolicyPipelineCount
     *   POST /api/v2/mcp/pipelines/policies/counters -> getTotalOpportunityData
     */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String body = RestContext.request.requestBody != null ? RestContext.request.requestBody.toString() : null;

            Logger.info('MCP Policy Pipeline request URI: ' + requestUri);

            if (String.isBlank(body)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            RI_PolicyPipelineExtractorDto params = (RI_PolicyPipelineExtractorDto) JSON.deserialize(
                body,
                RI_PolicyPipelineExtractorDto.class
            );

            String operation = requestUri.substringAfter(BASE_PATH).trim();

            if (OPERATION_COUNT.equals(operation)) {
                handleCount(params);
            } else if (OPERATION_COUNTERS.equals(operation)) {
                handleCounters(params);
            } else {
                handleData(params);
            }
        } catch (JSONException ex) {
            Logger.error('MCP Policy Pipeline JSON parse error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
        } catch (RI_ServiceException ex) {
            Logger.error('MCP Policy Pipeline service error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Policy Pipeline unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleData(RI_PolicyPipelineExtractorDto params) {
        List<VRNA__Policy__c> policies = RI_PolicyPipelineQueryService.queryPolicies(params);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(policies);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleCount(RI_PolicyPipelineExtractorDto params) {
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(count);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleCounters(RI_PolicyPipelineExtractorDto params) {
        Map<String, Object> opportunityData = RI_PolicyPipelineQueryService.getTotalOpportunityData(params);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(opportunityData);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('MCP Policy Pipeline error response [' + responseCode.getCode() + ']: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
