public with sharing class RI_DocumentRequestService {
    public static final String DOCUMENT_REQUEST_ENDPOINT =  '/precis/impl/api/v1/outboundleads/documents';
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    public static final String RENEGADE_AUTH_API = 'callout:Renegade_Auth';

    public static ResponseWrapper makeDocumentRequestCallout(RI_DocumentRequestPayload requestWrapper) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + DOCUMENT_REQUEST_ENDPOINT);
        params.setPayload(JSON.serialize(requestWrapper));
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Accept-Encoding' => 'gzip, deflate, br',
            'Connection' => 'keep-alive',
            'Authorization' => getToken()
        });

        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

        String response  = (String) RI_HttpCalloutUtility.doPost(params);
        ResponseWrapper resWrapper = new ResponseWrapper();
        try {
            resWrapper = (ResponseWrapper) JSON.deserialize(response, ResponseWrapper.class);            
        }
        catch (Exception ex) {
            Logger.error(ex.getMessage(), ex); 
            Logger.saveLog(); 
        
            resWrapper.status = null;
            resWrapper.status = null;
            resWrapper.data = new RI_DocumentResponsePayload();
        }
        return resWrapper;
    }

    static String getToken() {
        String accessToken = 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
        return accessToken;
    }

    public class ResponseWrapper {
        public Integer status;
        public String httpStatus;
        public RI_DocumentResponsePayload data;
    }
}