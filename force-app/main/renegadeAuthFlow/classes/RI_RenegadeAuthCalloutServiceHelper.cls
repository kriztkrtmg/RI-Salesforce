/**
 * @description Helper class for making Renegade authentication API callouts
 * @author Tridev Rai
 * @group Renegade Auth Flow
 */
public class RI_RenegadeAuthCalloutServiceHelper {
    static final String AUTH_PATH = '/oauth/token';
    static final String RENEGADE_AUTH_ENDPOINT = 'callout:Renegade_Auth';

    /**
     * @description Generates an authentication token for Renegade API
     * @return String The authentication token response
     */
    public static String generateAuthToken() {
        RI_HttpCalloutUtilityParams wrapper = new RI_HttpCalloutUtilityParams();
        wrapper.setUrlOrNamedCredential(RENEGADE_AUTH_ENDPOINT);
        wrapper.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        wrapper.path = AUTH_PATH;
        wrapper.payload = generateAuthPayload();
        wrapper.setHeaderMap(
            new Map<String, Object>{ 'Content-Type' => RI_HttpHexFormBuilder.getApplicationFormContentType() }
        );
        return (String) RI_HttpCalloutUtility.doPost(wrapper);
    }

    /**
     * @description Generates the authentication payload for the token request
     * @return String The URL-encoded authentication payload
     */
    private static String generateAuthPayload() {
        Renegade_Creds__c settings = Renegade_Creds__c.getOrgDefaults();
        if (null != settings && null != settings.User_Name__c && null != settings.Password__c) {
            String username = settings.User_Name__c;
            String password = settings.Password__c;
            String payload =
                'grant_type=password' +
                '&username=' +
                EncodingUtil.urlEncode(username, 'UTF-8') +
                '&password=' +
                EncodingUtil.urlEncode(password, 'UTF-8') +
                '&client_id=' +
                '{!HTMLENCODE($Credential.Username)}' +
                '&client_secret=' +
                '{!HTMLENCODE($Credential.Password)}';
            return payload;
        }
        return '';
    }
}
