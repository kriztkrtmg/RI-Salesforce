public class RenegadeAuthCalloutServiceHelper {
    static final String AUTH_PATH = '/realms/master/protocol/openid-connect/token/';
    static final String RENEGADE_AUTH_ENDPOINT = 'callout:Renegade_Auth';
    static final String INSURED_AUTH_ENDPOINT = 'callout:LeadFormAPI';
    static final String INSURED_AUTH_PATH = '/oauth/token'; 

    public static String generateAuthToken(){
        HttpCalloutUtilityParams wrapper = new HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(RENEGADE_AUTH_ENDPOINT);
        wrapper.setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE);
        wrapper.path = AUTH_PATH;
        wrapper.payload = generateAuthPayload();
        wrapper.setHeaderMap(new Map<String, Object>{
            'Content-Type' => HttpHexFormBuilder.getApplicationFormContentType()
        });
	    return (String) HttpCalloutUtility.doPost(wrapper);
    }

    private static String generateAuthPayload() {
        String username = EncodingUtil.base64Decode(System.Label.Renegade_Username).toString();
        String password = EncodingUtil.base64Decode(System.Label.Renegade_Password).toString();
        String payload = 'grant_type=password' +
            '&username=' + EncodingUtil.urlEncode(username, 'UTF-8') +
            '&password=' + EncodingUtil.urlEncode(password, 'UTF-8') +
            '&client_id=' + '{!HTMLENCODE($Credential.Username)}' +
            '&client_secret=' + '{!HTMLENCODE($Credential.Password)}';
        return payload;
    }
}
