public with sharing class InboundLeadFormService {
    public static final String INBOUND_LEADS_ENDPOINT =  '/precis/impl/api/v1/inboundleads';
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    public static final String RENEGADE_AUTH_API = 'callout:Renegade_Auth';
    public static InboundLeadFormPostResponse makeInboundLeadFormPostCallout(
        InboundLeadFormPostRequest requestWrapper
    ) {
        HttpCalloutUtilityParams params = new HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + INBOUND_LEADS_ENDPOINT);
        params.setPayload(JSON.serialize(requestWrapper));
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Accept-Encoding' => 'gzip, deflate, br',
            'Connection' => 'keep-alive',
            'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE);
        //TODO: Add response status code check and log errors 
        String response = (String) HttpCalloutUtility.doPost(params);
        PostResponseWrapper responseWrapper = (PostResponseWrapper) JSON.deserialize(
            response,
            PostResponseWrapper.class
        );

        return responseWrapper.data;
    }

    public static InboundLeadFormPutResponse makeInboundLeadFormPutCallout(
        InboundLeadFormPutRequest requestWrapper
    ) {
        HttpCalloutUtilityParams params = new HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(
            settings.Renegade_Base_URL__c +
            INBOUND_LEADS_ENDPOINT + '/' +
            requestWrapper.insuredFormId
        );
        params.setPayload(JSON.serialize(requestWrapper));
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Accept-Encoding' => 'gzip, deflate, br',
            'Connection' => 'keep-alive',
            'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE);

        String response = (String) HttpCalloutUtility.doPut(params);
        PutResponseWrapper responseWrapper = (PutResponseWrapper) JSON.deserialize(
            response,
            PutResponseWrapper.class
        );
        return responseWrapper.data;
    }

    static String getToken() {
        return 'Bearer ' + RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }

    public class PostResponseWrapper {
        public String status;
        public String message;
        public InboundLeadFormPostResponse data;
    }

    public class PutResponseWrapper {
        public String status;
        public String message;
        public InboundLeadFormPutResponse data;
    }
}