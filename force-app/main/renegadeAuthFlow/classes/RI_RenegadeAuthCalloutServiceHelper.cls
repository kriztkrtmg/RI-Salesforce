public class RI_RenegadeAuthCalloutServiceHelper {
    static final String AUTH_PATH = '/realms/master/protocol/openid-connect/token/';
    static final String RENEGADE_AUTH_ENDPOINT = 'callout:Renegade_Auth';
    static final String INSURED_AUTH_ENDPOINT = 'callout:LeadFormAPI';
    static final String INSURED_AUTH_PATH = '/oauth/token'; 

    public static String generateAuthToken(){
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(RENEGADE_AUTH_ENDPOINT);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.path = AUTH_PATH;
        wrapper.payload = generateAuthPayload();
        wrapper.setHeaderMap(new Map<String, Object>{
            'Content-Type' => RI_HttpHexFormBuilder.getApplicationFormContentType()
        });
	    return (String) RI_HttpCalloutUtility.doPost(wrapper);
    }

    private static String generateAuthPayload() {
        Renegade_Creds__c settings = Renegade_Creds__c.getOrgDefaults();
        if(null != settings && null != settings.User_Name__c && null != settings.Password__c){
        String username = settings.User_Name__c;
        String password = settings.Password__c;
        String payload = 'grant_type=password' +
            '&username=' + EncodingUtil.urlEncode(username, 'UTF-8') +
            '&password=' + EncodingUtil.urlEncode(password, 'UTF-8') +
            '&client_id=' + '{!HTMLENCODE($Credential.Username)}' +
            '&client_secret=' + '{!HTMLENCODE($Credential.Password)}';
        return payload;  
        }
        return '';
    }
}