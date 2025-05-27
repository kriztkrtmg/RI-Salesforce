public class RI_QuoteRush_Service {
    
    // Cache the settings to avoid repeated calls to getOrgDefaults()
    private static RI_QuoteRush__c cachedCustomSetting;
    
    public static String createLead(RI_QuoteRush_DTO.RequestDTO request) {
        try {
            RI_QuoteRush__c setting = getCustomSetting();
            String endpoint = setting.Importer_Url__c + '/Json/Import/' + setting.Username__c;
            Map<String, String> headers = new Map<String, String>{
                'Content-Type' => 'application/json',
                'Webpassword' => setting.Password__c
            };
                
            RI_QuoteRush_DTO.ApiRequest apiRequest = new RI_QuoteRush_DTO.ApiRequest()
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
    public static RI_QuoteRush_DTO.LeadInfoDTO getLeadInfo(String leadId) {
        try {
            RI_QuoteRush__c setting = getCustomSetting();
            String endpoint = setting.Api_Url__c + '/GetLeadInfo?Lead=' + leadId;
            Map<String, String> headers = new Map<String, String>{
                'WebId' => setting.Username__c,
                'WebIdPassword' => setting.Password__c
            };
                
            RI_QuoteRush_DTO.ApiRequest apiRequest = new RI_QuoteRush_DTO.ApiRequest()
                .setEndpoint(endpoint)
                .setMethod('GET')
                .setHeaders(headers);
            
            HttpResponse response = makeRequest(apiRequest);
            if (response.getStatusCode() == 200) {
                RI_QuoteRush_DTO.LeadInfoDTO leadInfo =
                    (RI_QuoteRush_DTO.LeadInfoDTO) JSON.deserialize(response.getBody(), RI_QuoteRush_DTO.LeadInfoDTO.class);
                return leadInfo;
            } else {
                throw new QuoteRushException('Non-200 response from QuoteRush API: ' + response.getStatusCode());
            }
        } catch (Exception e) {
            system.debug('Error in getLeadInfo: ' + e.getMessage() + '\n' + e.getStackTraceString());
            throw e;
        }
    }*/
    
    public static HttpResponse makeRequest(RI_QuoteRush_DTO.ApiRequest apiRequest) {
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
     * Gets the QuoteRush settings, using a cached version if available
     * @return RI_QuoteRush__c The settings
     */
    private static RI_QuoteRush__c getCustomSetting(){
        if (cachedCustomSetting != null) {
            return cachedCustomSetting;
        }
        RI_QuoteRush__c settings = RI_QuoteRush__c.getOrgDefaults();
        cachedCustomSetting = settings;
        return settings;
    }
    
    public class QuoteRushException extends Exception {}
}