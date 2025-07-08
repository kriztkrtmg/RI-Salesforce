/**
 * @description Service class for interacting with the Quote Rush API
 * @details This class provides methods to create leads and retrieve lead information
 *          from the Quote Rush external system via HTTP API calls
 */
public class RI_QuoteRushService {
    /**
     * @description Creates a new lead in the Quote Rush system
     * @param request The request DTO containing lead information to be created
     * @return String The lead ID if successful, null if failed
     * @exception Logs errors and returns null on failure
     */
    public static String createLead(RI_QuoteRushDTO.RequestDTO request) {
        try {
            RI_QuoteRush__c setting = RI_QuoteRushHelper.getCustomSetting();
            String endpoint = setting.Importer_Url__c + '/Json/Import/' + setting.Username__c;
            Map<String, String> headers = new Map<String, String>{
                'Content-Type' => 'application/json',
                'Webpassword' => setting.Password__c
            };

            RI_QuoteRushDTO.ApiRequest apiRequest = new RI_QuoteRushDTO.ApiRequest()
                .setEndpoint(endpoint)
                .setMethod('POST')
                .setHeaders(headers)
                .setBody(JSON.serialize(request));

            HttpResponse response = makeRequest(apiRequest);
            if (response.getStatusCode() == 200) {
                String responseString = response.getBody();
                String afterLeadHash = responseString.substringAfter('Lead #');
                String leadId = afterLeadHash.substringBefore(' for');
                return leadId;
            } else {
                return null;
            }
        } catch (Exception e) {
            Logger.error('Error in createLead: ' + e.getMessage() + '\n' + e.getStackTraceString());
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Retrieves lead information from the Quote Rush system
     * @param leadId The ID of the lead to retrieve information for
     * @return RI_QuoteRushDTO.LeadInfoDTO The lead information if successful
     * @throws QuoteRushException If the API returns a non-200 status code
     * @throws Exception If any other error occurs during the API call
     */
    public static RI_QuoteRushDTO.LeadInfoDTO getLeadInfo(Integer leadId) {
        try {
            RI_QuoteRush__c setting = RI_QuoteRushHelper.getCustomSetting();
            String endpoint = setting.Api_Url__c + '/GetLeadInfo?Lead=' + String.valueOf(leadId);
            Map<String, String> headers = new Map<String, String>{
                'WebId' => setting.Username__c,
                'WebIdPassword' => setting.Password__c
            };

            RI_QuoteRushDTO.ApiRequest apiRequest = new RI_QuoteRushDTO.ApiRequest()
                .setEndpoint(endpoint)
                .setMethod('GET')
                .setHeaders(headers);

            HttpResponse response = makeRequest(apiRequest);
            if (response.getStatusCode() == 200) {
                RI_QuoteRushDTO.LeadInfoDTO leadInfo = (RI_QuoteRushDTO.LeadInfoDTO) JSON.deserialize(
                    response.getBody(),
                    RI_QuoteRushDTO.LeadInfoDTO.class
                );
                return leadInfo;
            } else {
                throw new QuoteRushException('Non-200 response from QuoteRush API: ' + response.getStatusCode());
            }
        } catch (Exception e) {
            Logger.error('Error in getLeadInfo: ' + e.getMessage() + '\n' + e.getStackTraceString());
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Makes an HTTP request to the Quote Rush API
     * @param apiRequest The API request object containing endpoint, method, headers, and body
     * @return HttpResponse The HTTP response from the API call
     * @details This is a utility method that handles the HTTP request setup and execution
     */
    public static HttpResponse makeRequest(RI_QuoteRushDTO.ApiRequest apiRequest) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(apiRequest.endpoint);
        req.setMethod(apiRequest.method);

        if (apiRequest.headers != null) {
            for (String key : apiRequest.headers.keySet()) {
                req.setHeader(key, apiRequest.headers.get(key));
            }
        }

        if (apiRequest.body != null && apiRequest.method == 'POST') {
            req.setBody(apiRequest.body);
        }

        Http http = new Http();
        return http.send(req);
    }

    /**
     * @description Custom exception class for Quote Rush API related errors
     * @details Used to handle specific errors that occur during Quote Rush API interactions
     */
    public class QuoteRushException extends Exception {
    }
}
