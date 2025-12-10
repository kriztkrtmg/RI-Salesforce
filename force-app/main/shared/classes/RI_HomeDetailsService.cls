/**
 * @description Service class for making home details lookup API callouts
 * @author Tridev Rai
 */
public with sharing class RI_HomeDetailsService {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    public static final String HOME_DETAILS_ENDPOINT = '/lookup/api/v1/HOME';

    /**
     * @description Makes a POST callout to retrieve home details information
     * @param detailsRequest The request wrapper containing home details lookup parameters
     * @return RI_HomeDetailsInfo containing the home details response
     */
    public static RI_HomeDetailsInfo makeHomeDetailsLookupRequest(RI_HomeDetailsRequest detailsRequest) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + HOME_DETAILS_ENDPOINT);
        params.setPayload(JSON.serialize(detailsRequest));
        params.setHeaderMap(
            new Map<String, Object>{
                'Content-Type' => 'application/json',
                'Accept' => 'application/json',
                'Connection' => 'keep-alive',
                'Authorization' => getToken()
            }
        );
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

        try {
            String response = (String) RI_HttpCalloutUtility.doPost(params);
            RI_HomeDetailsInfo responseWrapper = (RI_HomeDetailsInfo) JSON.deserialize(
                response,
                RI_HomeDetailsInfo.class
            );

            return handleInvalidLookupResponse(responseWrapper, response);
        } catch (Exception e) {
            Logger.error(
                'Exception Occured While making REST call to ' +
                    HOME_DETAILS_ENDPOINT +
                    ' returning empty object as default',
                e
            );
            Logger.saveLog();
            return new RI_HomeDetailsInfo();
        }
    }

    /**
     * @description Handles invalid lookup responses by checking if the deserialized response is valid
     * @param desearilizedResponse The deserialized response object
     * @param rawResponse The raw response string for logging purposes
     * @return RI_HomeDetailsInfo Returns empty object if invalid, otherwise returns the valid response
     */
    static RI_HomeDetailsInfo handleInvalidLookupResponse(RI_HomeDetailsInfo desearilizedResponse, String rawResponse) {
        if (null == desearilizedResponse || null == desearilizedResponse.RatingInfo) {
            Logger.warn('Failed to parse the lookup response into RI_HomeDetailsInfo ' + rawResponse);
            Logger.saveLog();
            return new RI_HomeDetailsInfo();
        } else {
            return desearilizedResponse;
        }
    }

    /**
     * @description Returns the Bearer token for Renegade API authentication
     * @return The Bearer token string
     */
    static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}
