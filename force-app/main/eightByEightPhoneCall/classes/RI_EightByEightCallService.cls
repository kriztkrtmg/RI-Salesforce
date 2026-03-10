/**
 * @description
 * Service class for making callouts to the 8x8 telephony API.
 */
public with sharing class RI_EightByEightCallService {
    // Endpoint for 8x8 callout integration
    private static final String EIGHT_X8_ENDPOINT = 'callout:Eightx8_API/api/v1/tenants/renegadeinsurance01/calls';

    // Default country code prefix (e.g., '1' for US)
    private static final String DEFAULT_PREFIX = '1';

    // Dial plan ID required by 8x8
    private static final String DIALPLAN_ID = '11';

    /**
     * @description
     * Makes an API callout to 8x8 to initiate a phone call.
     *
     * @param request - The call request object with all necessary data
     * @throws AuraHandledException - If the callout fails
     */
    public static void makeCallout(RI_CallRequestDTO request) {
        String jsonBody = buildJSONBody(request);
        HttpRequest httpRequest = buildHttpRequest(jsonBody);
        HttpResponse response = getHttpResponse(httpRequest);
        handleResponse(response, request);
    }

    /**
     * @description
     * Builds the JSON body for the 8x8 API request.
     *
     * @param callRequest - The populated call request object
     * @return String - JSON string representing the request body
     */
    private static String buildJSONBody(RI_CallRequestDTO callRequest) {
        // Build external transaction data with non-null checks
        List<Map<String, String>> extTransactionData = new List<Map<String, String>>{
            new Map<String, String>{
                'name' => 'AccountID',
                'value' => callRequest.accountId != null ? callRequest.accountId : ''
            },
            new Map<String, String>{
                'name' => 'PolicyID',
                'value' => callRequest.policyId != null ? callRequest.policyId : ''
            },
            new Map<String, String>{
                'name' => 'TaskID',
                'value' => callRequest.taskId != null ? callRequest.taskId : ''
            },
            new Map<String, String>{
                'name' => 'PartnerID',
                'value' => callRequest.partnerId != null ? callRequest.partnerId : ''
            },
            new Map<String, String>{
                'name' => 'Name',
                'value' => callRequest.accountName != null ? callRequest.accountName : ''
            },
            new Map<String, String>{
                'name' => 'Source',
                'value' => callRequest.callSource != null ? callRequest.callSource : ''
            }
        };

        // Construct main request body
        Map<String, Object> body = new Map<String, Object>{
            'agentId' => callRequest.agentId,
            'prefix' => DEFAULT_PREFIX,
            'number' => callRequest.contactNumber,
            'callerId' => callRequest.callerId,
            'queueId' => callRequest.queueId,
            'forceCall' => true,
            'dialplanId' => DIALPLAN_ID,
            'extTransactionData' => extTransactionData
        };

        String jsonBody = JSON.serialize(body);
        Logger.info('8x8 API Request Payload: ' + jsonBody);

        return jsonBody;
    }

    /**
     * @description
     * Creates and configures the HTTP request for the 8x8 API callout.
     *
     * @param jsonBody - The JSON string to be sent in the request body
     * @return HttpRequest - Configured HTTP request object
     */
    private static HttpRequest buildHttpRequest(String jsonBody) {
        HttpRequest request = new HttpRequest();
        request.setEndpoint(EIGHT_X8_ENDPOINT);
        request.setMethod('POST');
        request.setHeader('Content-Type', 'application/json');
        request.setBody(jsonBody);

        return request;
    }

    /**
     * @description
     * Sends the HTTP request to the 8x8 API and handles any callout exceptions.
     *
     * @param request - The configured HTTP request
     * @return HttpResponse - Response from the 8x8 API
     * @throws AuraHandledException - If the callout fails
     */
    private static HttpResponse getHttpResponse(HttpRequest request) {
        Http http = new Http();
        try {
            HttpResponse response = http.send(request);
            Logger.info('8x8 API Response Status: ' + response.getStatusCode());
            Logger.info('8x8 API Response Body: ' + response.getBody());

            return response;
        } catch (System.CalloutException e) {
            Logger.error('Callout failed: ' + e.getMessage());
            Logger.saveLog();

            String msg = 'Network error while initiating the call. Please try again later.';
            AuraHandledException ahe = new AuraHandledException(msg);
            ahe.setMessage(msg);
            throw ahe;
        }
    }

    /**
     * @description
     * Processes the response from the 8x8 API.
     * Creates a call interaction record and updates policy status based on the response.
     *
     * @param response - HTTP response from the 8x8 API
     * @param callRequest - Original call request object
     * @throws AuraHandledException - If the call initiation fails
     */
    private static void handleResponse(HttpResponse response, RI_CallRequestDTO callRequest) {
        if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
            if (responseMap.containsKey('interactionGuid') && responseMap.get('interactionGuid') != null) {
                RI_CallServiceHelper.createCallInteraction(responseMap, callRequest);
                if (callRequest.callSource == 'Risk Review Call') {
                    RI_CallServiceHelper.updateCallStatusOnPolicy(callRequest.policyId, true);
                }
            } else {
                if (callRequest.callSource == 'Risk Review Call') {
                    RI_CallServiceHelper.updateCallStatusOnPolicy(callRequest.policyId, false);
                }
                Logger.error('Failed to initiate call. Response: ' + response.getBody());
                Logger.saveLog();

                String msg = 'Please mark yourself available on 8x8 Contact Center and try again.';
                AuraHandledException ahe = new AuraHandledException(msg);
                ahe.setMessage(msg);
                throw ahe;
            }
        } else {
            String errorMsg = 'Status code: ' + response.getStatusCode() + ' - Response: ' + response.getBody();
            Logger.error('Callout failed with ' + errorMsg);
            Logger.saveLog();

            String msg = 'Call service unavailable. Please mark yourself available on 8x8 Contact Center and try again.';
            AuraHandledException ahe = new AuraHandledException(msg);
            ahe.setMessage(msg);
            throw ahe;
        }
    }
}
