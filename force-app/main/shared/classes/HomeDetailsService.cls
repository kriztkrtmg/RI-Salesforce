public with sharing class HomeDetailsService {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    public static final String HOME_DETAILS_ENDPOINT =  '/lookup/api/v1/HOME';
    public static HomeDetailsInfo makeHomeDetailsLookupRequest(HomeDetailsRequest detailsRequest) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + HOME_DETAILS_ENDPOINT);
        params.setPayload(JSON.serialize(detailsRequest));
        params.setHeaderMap(new Map<String, Object>{
                'Content-Type' => 'application/json',
                'Accept' => 'application/json',
                'Connection' => 'keep-alive',
                'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(RI_ HttpBodyTypeEnum.STRING_TYPE);

        String response = (String) RI_HttpCalloutUtility.doPost(params);
        HomeDetailsInfo responseWrapper = (HomeDetailsInfo) JSON.deserialize(
            response,
            HomeDetailsInfo.class
        );

        return responseWrapper;
    }

    static String getToken(){
        return 'Bearer ' + RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}