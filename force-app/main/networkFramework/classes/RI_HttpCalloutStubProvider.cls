/**
 * Created by ysamumac on 17/08/22.
 */

@IsTest
public class RI_HttpCalloutStubProvider implements System.StubProvider {

    private static final String GET_AUTH_API_SETTINGS_METHOD = 'getAuthenticationAPISettings';

    private static final String NAMED_CREDENTIAL_VALUE = 'callout:Mock';

    private static final String ACCEPT = 'Accept';

    private static final String OPTIONS_STRING = '{ \"Accept\" : \"application/json\" }';

    private static final String AUTHORIZATION = 'Authorization';

    private static final String API_KEY_HEADER = 'API Key Header';

    private static final String API_KEY_QUERY_STRING = 'API Key Query String';

    @SuppressWarnings('PMD.ExcessiveParameterList')
    public Object handleMethodCall(Object stubbedObject, String stubbedMethodName,
            Type returnType, List<Type> listOfParamTypes, List<String> listOfParamNames,
            List<Object> listOfArgs) {

        Object result;

        if(stubbedMethodName == GET_AUTH_API_SETTINGS_METHOD && listOfArgs.get(0) == RI_HttpAuthenticationHelper_TEST.AUTH_API_SETTING_RECORD_HEADER) {
            Authentication_API_Settings__mdt setting = new Authentication_API_Settings__mdt();
            setting.Named_Credential__c = NAMED_CREDENTIAL_VALUE;
            setting.DeveloperName = RI_HttpAuthenticationHelper_TEST.AUTH_API_SETTING_RECORD_HEADER;
            setting.Label = RI_HttpAuthenticationHelper_TEST.AUTH_API_SETTING_RECORD_HEADER;
            setting.Type__c = API_KEY_HEADER;
            setting.Options__c = OPTIONS_STRING;
            setting.API_Key_Name__c = AUTHORIZATION;
            result = setting;
        }
        if(stubbedMethodName == GET_AUTH_API_SETTINGS_METHOD && listOfArgs.get(0) == RI_HttpAuthenticationHelper_TEST.AUTH_API_SETTING_RECORD_QUERY_STRING) {
            Authentication_API_Settings__mdt setting = new Authentication_API_Settings__mdt();
            setting.Named_Credential__c = NAMED_CREDENTIAL_VALUE;
            setting.DeveloperName = RI_HttpAuthenticationHelper_TEST.AUTH_API_SETTING_RECORD_QUERY_STRING;
            setting.Label = RI_HttpAuthenticationHelper_TEST.AUTH_API_SETTING_RECORD_QUERY_STRING;
            setting.Type__c = API_KEY_QUERY_STRING;
            setting.Options__c = OPTIONS_STRING;
            setting.API_Key_Name__c = AUTHORIZATION;
            result = setting;
        }
        return result;
    }
}