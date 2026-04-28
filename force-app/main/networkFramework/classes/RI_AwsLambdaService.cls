/**
 * Generic, reusable service for invoking an AWS Lambda function from Apex.
 *
 * Lookup is driven by AWS_Lambda_Config__mdt records keyed on Function_Name__c.
 * Authentication is delegated to a Named Credential (typically using the
 * AWS Signature V4 external credential protocol) so no signing code lives here.
 *
 * Usage:
 *   RI_AwsLambdaService.InvokeResult r = RI_AwsLambdaService.invoke(
 *       'CommissionDisbursement',
 *       new Map<String, Object>()
 *   );
 */
public with sharing class RI_AwsLambdaService {
    @TestVisible
    private static final String INVOKE_PATH_FORMAT = '/2015-03-31/functions/{0}/invocations';

    private static final String HEADER_INVOCATION_TYPE = 'X-Amz-Invocation-Type';
    private static final String HEADER_CONTENT_TYPE = 'Content-Type';
    private static final String CONTENT_TYPE_JSON = 'application/json';
    private static final String HEADER_REQUEST_ID = 'x-amzn-RequestId';
    private static final Integer DEFAULT_TIMEOUT_MS = 120000;
    private static final String METHOD_POST = 'POST';

    private static Map<String, AWS_Lambda_Config__mdt> configsByFunctionName;

    public static InvokeResult invoke(String functionName, Object payload) {
        if (String.isBlank(functionName)) {
            throw new AwsLambdaServiceException('Function name is required.');
        }

        AWS_Lambda_Config__mdt config = getConfig(functionName);
        if (config == null) {
            throw new AwsLambdaServiceException('No AWS_Lambda_Config__mdt record found for function: ' + functionName);
        }

        HttpRequest request = buildRequest(config, payload);
        Logger.info('Invoking AWS Lambda ' + functionName + ' (' + config.Invocation_Type__c + ')');

        HttpResponse response;
        try {
            response = new Http().send(request);
        } catch (Exception e) {
            Logger.error('AWS Lambda callout failed: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AwsLambdaServiceException('AWS Lambda callout failed: ' + e.getMessage(), e);
        }

        InvokeResult result = buildResult(config, response);
        logResult(functionName, result);
        return result;
    }

    private static HttpRequest buildRequest(AWS_Lambda_Config__mdt config, Object payload) {
        HttpRequest request = new HttpRequest();
        String endpoint =
            config.Named_Credential__c + String.format(INVOKE_PATH_FORMAT, new List<String>{ config.Function_Name__c });
        request.setEndpoint(endpoint);
        request.setMethod(METHOD_POST);
        request.setHeader(HEADER_INVOCATION_TYPE, config.Invocation_Type__c);
        request.setHeader(HEADER_CONTENT_TYPE, CONTENT_TYPE_JSON);
        request.setTimeout(resolveTimeout(config));
        request.setBody(serializePayload(payload));
        return request;
    }

    private static Integer resolveTimeout(AWS_Lambda_Config__mdt config) {
        if (config.Timeout_Ms__c == null || config.Timeout_Ms__c <= 0) {
            return DEFAULT_TIMEOUT_MS;
        }
        return Math.min(DEFAULT_TIMEOUT_MS, config.Timeout_Ms__c.intValue());
    }

    private static String serializePayload(Object payload) {
        if (payload == null) {
            return '{}';
        }
        if (payload instanceof String) {
            return (String) payload;
        }
        return JSON.serialize(payload);
    }

    private static InvokeResult buildResult(AWS_Lambda_Config__mdt config, HttpResponse response) {
        InvokeResult result = new InvokeResult();
        result.statusCode = response.getStatusCode();
        result.requestId = response.getHeader(HEADER_REQUEST_ID);
        result.responseBody = response.getBody();
        result.success = isSuccessStatus(config.Invocation_Type__c, result.statusCode);
        if (!result.success) {
            result.errorMessage =
                'Service returned HTTP ' +
                result.statusCode +
                (String.isBlank(result.responseBody) ? '' : ': ' + result.responseBody);
        }
        return result;
    }

    private static Boolean isSuccessStatus(String invocationType, Integer statusCode) {
        // Event (async) returns 202; RequestResponse (sync) returns 200.
        if ('Event'.equals(invocationType)) {
            return statusCode == 202;
        }
        return statusCode == 200;
    }

    private static void logResult(String functionName, InvokeResult result) {
        if (result.success) {
            Logger.info('AWS Lambda ' + functionName + ' accepted. RequestId=' + result.requestId);
        } else {
            Logger.error('AWS Lambda ' + functionName + ' failed. ' + result.errorMessage);
        }
        Logger.saveLog();
    }

    private static AWS_Lambda_Config__mdt getConfig(String functionName) {
        if (configsByFunctionName == null) {
            loadConfigs();
        }
        return configsByFunctionName.get(functionName);
    }

    private static void loadConfigs() {
        configsByFunctionName = new Map<String, AWS_Lambda_Config__mdt>();
        for (AWS_Lambda_Config__mdt cfg : [
            SELECT Function_Name__c, Named_Credential__c, Invocation_Type__c, Timeout_Ms__c
            FROM AWS_Lambda_Config__mdt
        ]) {
            configsByFunctionName.put(cfg.Function_Name__c, cfg);
        }
    }

    @TestVisible
    private static void setConfigForTest(AWS_Lambda_Config__mdt config) {
        if (configsByFunctionName == null) {
            configsByFunctionName = new Map<String, AWS_Lambda_Config__mdt>();
        }
        configsByFunctionName.put(config.Function_Name__c, config);
    }

    public class InvokeResult {
        @AuraEnabled
        public Boolean success;
        @AuraEnabled
        public Integer statusCode;
        @AuraEnabled
        public String requestId;
        @AuraEnabled
        public String responseBody;
        @AuraEnabled
        public String errorMessage;
    }

    public class AwsLambdaServiceException extends Exception {
    }
}
