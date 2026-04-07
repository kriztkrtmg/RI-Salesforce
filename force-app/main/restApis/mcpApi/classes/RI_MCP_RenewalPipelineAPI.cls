/**
 * @description       : MCP REST endpoint for Renewal Pipeline data. Accepts POST requests
 *                      with a JSON body matching RI_RenewalPipelineExtractorDto and delegates
 *                      to RI_RenewalPipelineExtractor based on the URL path suffix.
 * @author            : MCP Integration
 * @group             : MCP API
 * @last modified on  : 03-23-2026
 **/
@RESTResource(urlMapping='/api/v2/mcp/pipelines/renewals/*')
global with sharing class RI_MCP_RenewalPipelineAPI {
    private static final String BASE_PATH = '/api/v2/mcp/pipelines/renewals';
    private static final String OPERATION_COUNT = '/count';
    private static final String OPERATION_COUNTERS = '/counters';

    /**
     * @description Routes POST requests to the appropriate renewal pipeline extractor method.
     *   POST /api/v2/mcp/pipelines/renewals          -> getRenewalPipelineData
     *   POST /api/v2/mcp/pipelines/renewals/count    -> getRenewalPipelineCount
     *   POST /api/v2/mcp/pipelines/renewals/counters -> getRenewalPipelineCounterData
     */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String body = RestContext.request.requestBody != null ? RestContext.request.requestBody.toString() : null;

            Logger.info('MCP Renewal Pipeline request URI: ' + requestUri);

            if (String.isBlank(body)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            RI_RenewalPipelineExtractorDto params = (RI_RenewalPipelineExtractorDto) JSON.deserialize(
                body,
                RI_RenewalPipelineExtractorDto.class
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
            Logger.error('MCP Renewal Pipeline JSON parse error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Renewal Pipeline unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleData(RI_RenewalPipelineExtractorDto params) {
        List<VRNA__Policy__c> policies = RI_RenewalPipelineExtractor.getRenewalPipelineData(params, '');
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(policies);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleCount(RI_RenewalPipelineExtractorDto params) {
        Integer count = RI_RenewalPipelineExtractor.getRenewalPipelineCount(params, '');
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(count);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleCounters(RI_RenewalPipelineExtractorDto params) {
        Map<String, Object> counterData = RI_RenewalPipelineExtractor.getRenewalPipelineCounterData(params);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(counterData);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('MCP Renewal Pipeline error response [' + responseCode.getCode() + ']: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
