/**
 * @description       : MCP REST endpoint for Cancellation Pipeline data. Accepts POST requests
 *                      with a JSON body matching RI_CancellationPipelineExtractorDto and delegates
 *                      to RI_CancellationPipelineExtractor based on the URL path suffix.
 * @author            : MCP Integration
 * @group             : MCP API
 * @last modified on  : 03-23-2026
 **/
@RESTResource(urlMapping='/api/v2/mcp/pipelines/cancellations/*')
global with sharing class RI_MCP_CancellationPipelineAPI {
    private static final String BASE_PATH = '/api/v2/mcp/pipelines/cancellations';
    private static final String OPERATION_COUNT = '/count';
    private static final String OPERATION_COUNTERS = '/counters';

    /**
     * @description Routes POST requests to the appropriate cancellation pipeline extractor method.
     *   POST /api/v2/mcp/pipelines/cancellations          -> getCancellationPipelineData
     *   POST /api/v2/mcp/pipelines/cancellations/count    -> getCancellationPipelineCount
     *   POST /api/v2/mcp/pipelines/cancellations/counters -> getCancellationPipelineCounterData
     */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String body = RestContext.request.requestBody != null ? RestContext.request.requestBody.toString() : null;

            Logger.info('MCP Cancellation Pipeline request URI: ' + requestUri);

            if (String.isBlank(body)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            RI_CancellationPipelineExtractorDto params = (RI_CancellationPipelineExtractorDto) JSON.deserialize(
                body,
                RI_CancellationPipelineExtractorDto.class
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
            Logger.error('MCP Cancellation Pipeline JSON parse error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Cancellation Pipeline unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleData(RI_CancellationPipelineExtractorDto params) {
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(params);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(policies);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleCount(RI_CancellationPipelineExtractorDto params) {
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(params);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(count);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleCounters(RI_CancellationPipelineExtractorDto params) {
        Map<String, Object> counterData = RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(params);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(counterData);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('MCP Cancellation Pipeline error response [' + responseCode.getCode() + ']: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
