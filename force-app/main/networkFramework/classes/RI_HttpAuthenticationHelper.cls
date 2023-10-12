
public without sharing class RI_HttpAuthenticationHelper {

    private static final String ZOHO_DESK = 'zoho_desk';

    private static final String API_KEY_HEADER = 'API Key Header';

    private static final String API_KEY_QUERY_STRING = 'API Key Query String';

    private static final String CUSTOMIZED = 'Customized';

    private static final String CLIENT_SECRET_MERGE_VALUE = '{!$Credential.Password}';

    private static final String SPACE_CHARACTER = ' ';

    private static final String EMPTY_CHARACTER = '';

    private static final String QUERY_CHARACTER = '?';

    private static final String EQUAL_CHARACTER = '=';

    private static final String AMPS_CHARACTER = '&';

    public static void setAuthentication(HttpRequest request, Authentication_API_Settings__mdt setting, RI_HttpCalloutUtilityParams params){
        String format;
        String apiKey = String.isBlank(params?.key) ? CLIENT_SECRET_MERGE_VALUE : params.key;
        if(request != null && setting != null){
            String apiKeyPrefix = String.isBlank(setting.API_Key_Prefix__c) ? '' : setting.API_Key_Prefix__c;
            if(setting.Type__c == API_KEY_HEADER ){
                request.setHeader(setting.API_Key_Name__c , String.join(new List<String>{apiKeyPrefix, apiKey}, SPACE_CHARACTER));
            } else if(setting.Type__c ==  API_KEY_QUERY_STRING ){
                setQueryStringAuthentication(request, setting, params);
            } else if(setting.Type__c == CUSTOMIZED){
                Type typeObject = Type.forName(setting.Authentication_Apex_Class__c);
                RI_HttpCalloutAuthFormUrlEncodInterface impl = (RI_HttpCalloutAuthFormUrlEncodInterface) typeObject.newInstance();
                impl.setAuth(request, params);
            } else {
                throw new RI_HttpCalloutUtilityHelper.HttpCalloutUtilityException(String.format(System.Label.HttpCallout_setAuthentication_Invalid_Type, new List<String>{setting.Label}));
            }
        } else {
            throw new RI_HttpCalloutUtilityHelper.HttpCalloutUtilityException(System.Label.HttpRequest_Authentication_API_Settings_mdt_Null);
        }
    }

    public static String encodeAsURL(Map<String,String> params) {
        List<String> concatenates = new List<String>();
        for (String key : params.keySet()) {
            concatenates.add(concatenates.size() == 0 ? '' : '&');
            concatenates.add(key);
            concatenates.add('=');
            concatenates.add(params.get(key));
        }
        return String.join( concatenates, '');
    }

    private static void setQueryStringAuthentication(HttpRequest request, Authentication_API_Settings__mdt setting, RI_HttpCalloutUtilityParams params ){
        //Safe to overwrite because there are no named credentials merge fields in query params
        String apiKey = String.isBlank(setting.API_Key_Prefix__c) ? params.key : setting.API_Key_Prefix__c + ' ' + params.key;
        List<String> urlParts = new List<String>{request.getEndpoint()};
        if(String.isNotBlank( params?.queryString )){
            urlParts.addAll(new List<String>{AMPS_CHARACTER, setting.API_Key_Name__c, EQUAL_CHARACTER, apiKey});
        } else {
            urlParts.addAll(new List<String>{QUERY_CHARACTER, setting.API_Key_Name__c, EQUAL_CHARACTER, apiKey});
        }
        request.setEndpoint(String.join(urlParts, EMPTY_CHARACTER));
    }
}