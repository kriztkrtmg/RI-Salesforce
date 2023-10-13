public class RI_ChoiceCalloutServiceHelper {
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
    static final String BASE_URL = '/phoenix/api/v2/{0}/{1}/choices';

    public static String getChoices(String lobType, String questionToGetChoicesFor, String requestPayload){
        String choiceEndpoint = settings.Renegade_Base_URL__c + string.format(BASE_URL, new List<Object>{ lobType, questionToGetChoicesFor });
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(choiceEndpoint);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.setHeaderMap( new Map<String, Object>{
            'Authorization' => getToken(),
            'Content-Type' => 'application/json'
        });
        wrapper.payload = requestPayload;
        return ( String ) RI_HttpCalloutUtility.doPost(wrapper);
    }

    static String getToken(){
        return 'Bearer ' + RI_ RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }
}
