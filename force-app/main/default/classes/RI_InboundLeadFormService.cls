/**
 * @description Service class for making inbound lead form API callouts
 * @author Tridev Rai
 * @group Default
 */
public with sharing class RI_InboundLeadFormService {
    public static final String INBOUND_LEADS_ENDPOINT = '/precis/impl/api/v1/inboundleads';
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();

    /**
     * @description Makes a POST callout to create an inbound lead form
     * @param requestWrapper The request payload containing inbound lead form details
     * @return RI_InboundLeadFormPostResponse containing the created lead form response
     */
    public static RI_InboundLeadFormPostResponse makeInboundLeadFormPostCallout(
        RI_InboundLeadFormPostRequest requestWrapper
    ) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + INBOUND_LEADS_ENDPOINT);
        params.setPayload(JSON.serialize(requestWrapper));
        params.setHeaderMap(
            new Map<String, Object>{
                'Content-Type' => 'application/json',
                'Accept' => '*/*',
                'Accept-Encoding' => 'gzip, deflate, br',
                'Connection' => 'keep-alive',
                'Authorization' => getToken()
            }
        );
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        //TODO: Add response status code check and log errors
        String response = (String) RI_HttpCalloutUtility.doPost(params);
        PostResponseWrapper responseWrapper = (PostResponseWrapper) JSON.deserialize(
            response,
            PostResponseWrapper.class
        );

        return responseWrapper.data;
    }

    /**
     * @description Makes a PUT callout to update an inbound lead form
     * @param requestWrapper The request payload containing inbound lead form update details
     * @return RI_InboundLeadFormPutResponse containing the updated lead form response
     */
    public static RI_InboundLeadFormPutResponse makeInboundLeadFormPutCallout(
        RI_InboundLeadFormPutRequest requestWrapper
    ) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(
            settings.Renegade_Base_URL__c + INBOUND_LEADS_ENDPOINT + '/' + requestWrapper.insuredFormId
        );
        params.setPayload(JSON.serialize(requestWrapper));
        params.setHeaderMap(
            new Map<String, Object>{
                'Content-Type' => 'application/json',
                'Accept' => '*/*',
                'Accept-Encoding' => 'gzip, deflate, br',
                'Connection' => 'keep-alive',
                'Authorization' => getToken()
            }
        );
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

        String response = (String) RI_HttpCalloutUtility.doPut(params);
        PutResponseWrapper responseWrapper = (PutResponseWrapper) JSON.deserialize(response, PutResponseWrapper.class);
        return responseWrapper.data;
    }

    /**
     * @description Returns the Bearer token for Renegade API authentication
     * @return The Bearer token string
     */
    static String getToken() {
        if (Test.isRunningTest()) {
            return 'Bearer mock-token';
        }
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }

    /**
     * @description Response wrapper class for POST callout responses
     */
    public class PostResponseWrapper {
        public String status;
        public String message;
        public RI_InboundLeadFormPostResponse data;
    }

    /**
     * @description Response wrapper class for PUT callout responses
     */
    public class PutResponseWrapper {
        public String status;
        public String message;
        public RI_InboundLeadFormPutResponse data;
    }
}
