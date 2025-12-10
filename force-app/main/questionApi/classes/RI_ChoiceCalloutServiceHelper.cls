/**
 * @description Helper class for making choice-related API callouts
 * @author Tridev Rai
 * @group Question API
 */
public class RI_ChoiceCalloutServiceHelper {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String BASE_URL = '/phoenix/api/v2/{0}/{1}/choices';

    /**
     * @description Retrieves choices for a specific question based on line of business
     * @param lobType The line of business type
     * @param questionToGetChoicesFor The question identifier
     * @param requestPayload The JSON payload for the request
     * @return String The response containing the choices
     */
    public static String getChoices(String lobType, String questionToGetChoicesFor, String requestPayload) {
        String choiceEndpoint =
            settings.Renegade_Base_URL__c +
            string.format(BASE_URL, new List<Object>{ lobType, questionToGetChoicesFor });
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(choiceEndpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap(
            new Map<String, Object>{ 'Content-Type' => 'application/json', 'Authorization' => getToken() }
        );
        wrapper.payload = requestPayload;
        return (String) RI_HttpCalloutUtility.doPost(wrapper);
    }

    /**
     * @description Returns the Bearer token for Renegade API authentication
     * @return The Bearer token string
     */
    static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}
