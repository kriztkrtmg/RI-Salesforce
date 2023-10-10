public with sharing class RI_InboundLeadFormService {
    public static final String INBOUND_LEADS_ENDPOINT =  '/precis/impl/api/v1/inboundleads';
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    public static final String RENEGADE_AUTH_API = 'callout:Renegade_Auth';
    public static RI_InboundLeadFormPostResponse makeInboundLeadFormPostCallout(
        RI_InboundLeadFormPostRequest requestWrapper
    ) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + INBOUND_LEADS_ENDPOINT);
        params.setPayload(JSON.serialize(requestWrapper));
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Accept-Encoding' => 'gzip, deflate, br',
            'Connection' => 'keep-alive',
            'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        //TODO: Add response status code check and log errors 
        String response = (String) RI_HttpCalloutUtility.doPost(params);
        PostResponseWrapper responseWrapper = (PostResponseWrapper) JSON.deserialize(
            response,
            PostResponseWrapper.class
        );

        return responseWrapper.data;
    }

    public static RI_InboundLeadFormPutResponse makeInboundLeadFormPutCallout(
        RI_InboundLeadFormPutRequest requestWrapper
    ) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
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
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

        String response = (String) RI_HttpCalloutUtility.doPut(params);
        PutResponseWrapper responseWrapper = (PutResponseWrapper) JSON.deserialize(
            response,
            PutResponseWrapper.class
        );
        return responseWrapper.data;
    }

    static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }

    public class PostResponseWrapper {
        public String status;
        public String message;
        public RI_InboundLeadFormPostResponse data;
    }

    public class PutResponseWrapper {
        public String status;
        public String message;
        public RI_InboundLeadFormPutResponse data;
    }
}