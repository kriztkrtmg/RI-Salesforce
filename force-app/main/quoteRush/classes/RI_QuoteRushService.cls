/**
 * @description Service class for QuoteRush integration, handling lead creation and API requests.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
public class RI_QuoteRushService {
    /**
     * @description Creates a lead in QuoteRush by sending a request to the external API.
     * @param request The request DTO containing client information.
     * @return String The created lead's Id, or null if creation failed.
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
            system.debug('Error in createLead: ' + e.getMessage() + '\n' + e.getStackTraceString());
            return null;
        }
    }

    /* For Future Use
    public static RI_QuoteRushDTO.LeadInfoDTO getLeadInfo(String leadId) {
        try {
            RI_QuoteRush__c setting = getCustomSetting();
            String endpoint = setting.Api_Url__c + '/GetLeadInfo?Lead=' + leadId;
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
                RI_QuoteRushDTO.LeadInfoDTO leadInfo =
                    (RI_QuoteRushDTO.LeadInfoDTO) JSON.deserialize(response.getBody(), RI_QuoteRushDTO.LeadInfoDTO.class);
                return leadInfo;
            } else {
                throw new QuoteRushException('Non-200 response from QuoteRush API: ' + response.getStatusCode());
            }
        } catch (Exception e) {
            system.debug('Error in getLeadInfo: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw e;
        }
    }*/

    /**
     * @description Makes an HTTP request to the QuoteRush API using the provided ApiRequest DTO.
     * @param apiRequest The API request DTO with endpoint, method, headers, and body.
     * @return HttpResponse The response from the QuoteRush API.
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
     * @description Exception class for QuoteRush-specific errors.
     */
    public class QuoteRushException extends Exception {
    }
}
