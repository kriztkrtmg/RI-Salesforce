@IsTest
public class RI_HttpAuthenticationHelper_TEST {

    public static final String AUTH_API_SETTING_RECORD_HEADER = 'HeaderMockProviderStub';

    public static final String AUTH_API_SETTING_RECORD_QUERY_STRING = 'QueryStringMockProviderStub';

    private static final String AUTH_KEY_HEADER = 'Authorization';

    private static final String HEADER_PASSWORD_RESULT = ' {!$Credential.Password}';

    private static final String PASSWORD = 'abc123';

    private static final String QUERY_STRING_PASSWORD_RESULT = '?Authorization=abc123';

    @IsTest
    public static void setAuthenticationHttpRequestNull(){
        try{
            RI_HttpAuthenticationHelper.setAuthentication(new HttpRequest(), null, null );
        } catch(RI_HttpCalloutUtilityHelper.HttpCalloutUtilityException e){
            System.assertEquals(System.Label.HttpRequest_Authentication_API_Settings_mdt_Null, e.getMessage());
        }
    }

    @IsTest
    public static void setAuthenticationAuthAPISettingNull(){
        try{
            RI_HttpCalloutUtilityHelper stub = (RI_HttpCalloutUtilityHelper) Test.createStub(RI_HttpCalloutUtilityHelper.class, new RI_HttpCalloutStubProvider());
            Authentication_API_Settings__mdt setting = stub.getAuthenticationAPISettings(AUTH_API_SETTING_RECORD_HEADER);
            RI_HttpAuthenticationHelper.setAuthentication(null, setting, null);
        } catch(RI_HttpCalloutUtilityHelper.HttpCalloutUtilityException e){
            System.assertEquals(System.Label.HttpRequest_Authentication_API_Settings_mdt_Null, e.getMessage());
        }
    }

    @IsTest
    public static void setAuthenticationHttpRequestParametersNull(){
        try{
            RI_HttpAuthenticationHelper.setAuthentication(null, null, null);
        } catch(RI_HttpCalloutUtilityHelper.HttpCalloutUtilityException e){
            System.assertEquals(System.Label.HttpRequest_Authentication_API_Settings_mdt_Null,e.getMessage());
        }
    }

    @IsTest
    public static void setAuthenticationPositiveTest(){
        HttpRequest request = new HttpRequest();
        RI_HttpCalloutUtilityHelper stub = (RI_HttpCalloutUtilityHelper) Test.createStub(RI_HttpCalloutUtilityHelper.class, new RI_HttpCalloutStubProvider());
        Authentication_API_Settings__mdt setting = stub.getAuthenticationAPISettings(AUTH_API_SETTING_RECORD_HEADER);
        System.assertEquals(AUTH_API_SETTING_RECORD_HEADER,setting.Label);
        RI_HttpAuthenticationHelper.setAuthentication(request, setting, null);
        System.assertEquals(HEADER_PASSWORD_RESULT, request.getHeader(AUTH_KEY_HEADER));
    }

    @IsTest
    public static void setAuthenticationQueryStringPositiveTest(){
        RI_HttpCalloutUtilityHelper stub = (RI_HttpCalloutUtilityHelper) Test.createStub(RI_HttpCalloutUtilityHelper.class, new RI_HttpCalloutStubProvider());
        Authentication_API_Settings__mdt setting = stub.getAuthenticationAPISettings(AUTH_API_SETTING_RECORD_QUERY_STRING);
        HttpRequest request = new HttpRequest();
        request.setEndpoint('');
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.key = PASSWORD;
        RI_HttpAuthenticationHelper.setAuthentication(request, setting, params);
        System.assertEquals(QUERY_STRING_PASSWORD_RESULT, request.getEndpoint());
    }
}