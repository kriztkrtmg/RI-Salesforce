/*
 * @description: This class is used to call the Renegade Lookup API and
 * is used to get property details, auto prefill details
 *
 * @author: Sushant Babu Luitel
 * @created: 2025-05-22
 * @modified: 2025-05-22
 */
public with sharing class RI_Lookup_APICallService {
    public class HttpRequestParams {
        public String method;
        public String path;
        public String body;
        public String contentType;
    }

    // API Call to Lookup to get property details
    public static RI_Lookup_Property_Response_DTO getPropertyDetails(RI_Lookup_Property_Request_DTO request) {
        if (request == null) {
            throw new RI_Lookup_Remote_Exception('Request cannot be null', 400, '');
        }
        request.validate();

        String body = JSON.serialize(request);

        HttpRequestParams params = new HttpRequestParams();
        params.method = 'POST';
        params.path = '/api/v1/fenris/property';
        params.body = body;
        params.contentType = 'application/json';

        HttpResponse response = sendHttpRequest(params);

        if (response.getStatusCode() == 200 && response.getBody() != null) {
            try {
                return (RI_Lookup_Property_Response_DTO) JSON.deserialize(
                    response.getBody(),
                    RI_Lookup_Property_Response_DTO.class
                );
            } catch (Exception e) {
                Logger.error('Error deserializing response body', response.getBody());
                throw new RI_Lookup_Remote_Exception(
                    'Error deserializing response body',
                    response.getStatusCode(),
                    response.getBody()
                );
            }
        } else {
            Logger.error(
                'RI_Lookup_APICallService: Failed to get property details. Status: ' +
                    response.getStatusCode() +
                    ' ' +
                    response.getBody()
            );
            Logger.saveLog();
            throw new RI_Lookup_Remote_Exception(
                'Failed to get property details from Lookup Digital',
                response.getStatusCode(),
                response.getBody()
            );
        }
    }

    public static RI_Lookup_Auto_Prefill_Response_DTO getAutoPrefill(RI_Lookup_Auto_Prefill_Request_DTO request) {
        if (request == null) {
            throw new RI_Lookup_Remote_Exception('Request cannot be null', 400, '');
        }

        String body = JSON.serialize(request);

        HttpRequestParams params = new HttpRequestParams();
        params.method = 'POST';
        params.path = '/api/v1/fenris/autoprefill';
        params.body = body;
        params.contentType = 'application/json';

        HttpResponse response = sendHttpRequest(params);
        Logger.debug('response :' + response);

        if (response.getStatusCode() == 200 && response.getBody() != null) {
            try {
                return (RI_Lookup_Auto_Prefill_Response_DTO) JSON.deserialize(
                    response.getBody(),
                    RI_Lookup_Auto_Prefill_Response_DTO.class
                );
            } catch (Exception e) {
                Logger.error('Error deserializing response body', response.getBody());
                throw new RI_Lookup_Remote_Exception(
                    'Error deserializing response body',
                    response.getStatusCode(),
                    response.getBody()
                );
            }
        } else {
            Logger.error(
                'RI_Lookup_APICallService: Failed to get auto prefill details. Status: ' +
                    response.getStatusCode() +
                    ' ' +
                    response.getBody()
            );
            Logger.saveLog();
            throw new RI_Lookup_Remote_Exception(
                'Failed to get auto prefill details from Lookup Digital',
                response.getStatusCode(),
                response.getBody()
            );
        }
    }

    private static HttpResponse sendHttpRequest(HttpRequestParams params) {
        HttpRequest request = new HttpRequest();
        request.setMethod(params.method.toUpperCase());

        if (!Renegade_Lookup__c.sObjectType.getDescribe().isAccessible()) {
            Logger.error('Renegade Lookup Custom Setting is not accessible');
            return null;
        }
        List<Renegade_Lookup__c> configs = [
            SELECT Base_Url__c, Client_Id__c, Client_Secret__c
            FROM Renegade_Lookup__c
            LIMIT 1
        ];
        if (configs.isEmpty()) {
            Logger.error('No Renegade Lookup Custom Setting found');
            return null;
        }
        Renegade_Lookup__c config = configs[0];

        String baseUrl = config.Base_Url__c;
        String clientId = config.Client_Id__c;
        String clientSecret = config.Client_Secret__c;

        request.setEndpoint(baseUrl + params.path);
        request.setHeader('clientId', clientId);
        request.setHeader('clientSecret', clientSecret);
        // Use the same Bearer token auth mechanism as other Renegade services (e.g., Inbound Lead Form)
        request.setHeader('Authorization', getToken());
        // for requests with JSON body
        if (params.body != null) {
            request.setBody(params.body);
            request.setHeader('Content-Type', params.contentType);
        }

        Http http = new Http();
        return http.send(request);
    }

    /**
     * @description Returns the Bearer token for Renegade API authentication, same pattern as IBLF
     * @return The Bearer token string
     */
    private static String getToken() {
        if (Test.isRunningTest()) {
            return 'Bearer mock-token';
        }
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}
