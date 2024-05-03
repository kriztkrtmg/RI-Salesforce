public with sharing class RI_HomeDetailsService {
	static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
	public static final String HOME_DETAILS_ENDPOINT = '/lookup/api/v1/HOME';
	public static RI_HomeDetailsInfo makeHomeDetailsLookupRequest(RI_HomeDetailsRequest detailsRequest) {
		RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
		params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + HOME_DETAILS_ENDPOINT);
		params.setPayload(JSON.serialize(detailsRequest));
		params.setHeaderMap(
			new Map<String, Object>{
				'Content-Type' => 'application/json',
				'Accept' => 'application/json',
				'Connection' => 'keep-alive'
			}
		);
		params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

		try {
			String response = (String) RI_HttpCalloutUtility.doPost(params);
			RI_HomeDetailsInfo responseWrapper = (RI_HomeDetailsInfo) JSON.deserialize(
				response,
				RI_HomeDetailsInfo.class
			);
            
			return returnEmptyResponseAndLogRawResponseIfTheDeseralizedLookupResponseIsInvalid(responseWrapper,response);
		} catch (Exception e) {
			System.debug(
				'Exception Occured While making REST call to ' +
					HOME_DETAILS_ENDPOINT +
					' returning empty object as default'
			);
			System.debug('Exception message is ' + e.getMessage());
			return new RI_HomeDetailsInfo();
		}
	}
    
    static RI_HomeDetailsInfo returnEmptyResponseAndLogRawResponseIfTheDeseralizedLookupResponseIsInvalid(RI_HomeDetailsInfo desearilizedResponse, String rawResponse){
        if(null == desearilizedResponse || null == desearilizedResponse.RatingInfo){
            System.debug('Failed to parse the lookup response into RI_HomeDetailsInfo '+ rawResponse);
            return new RI_HomeDetailsInfo();
        }else{
            return desearilizedResponse;
        }
    }

	static String getToken() {
		return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
	}
}