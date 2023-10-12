public with sharing class RI_HttpCalloutUtilityHelper {

    public static final String GET = 'GET';

    public static final String POST = 'POST';

    public static final String PUT = 'PUT';

    public static final String PATCH = 'PATCH';

    private static final String SLASH = '/';
    
    private static final String CALLOUT = 'callout:';

    private static final String QUERY_SYMBOL = '?';

    private static final String COMMA = ',';

    private static final String EMPTY_STRING = '';

    private static final List<Authentication_API_Settings__mdt> SETTINGS = [SELECT Id, Label, DeveloperName, Named_Credential__c, Type__c, Options__c, API_Key_Name__c, API_Key_Prefix__c, Processed_HTTP_Response_Status_Code__c, Authentication_Apex_Class__c FROM Authentication_API_Settings__mdt WHERE Active__c = TRUE ];

    private static final Map<String, Authentication_API_Settings__mdt> NAMED_CREDENTIAL_TO_SETTINGS = new Map<String, Authentication_API_Settings__mdt>();

    private static final List<Integer> VALID_HTTP_RESPONCE_CODE_LIST = new List<Integer>{ 200, 201};

    static{
        for( Authentication_API_Settings__mdt setting : SETTINGS){
            NAMED_CREDENTIAL_TO_SETTINGS.put(setting.Label, setting);
        }
    }

    public Authentication_API_Settings__mdt getAuthenticationAPISettings(String authSettingLabel){
        return NAMED_CREDENTIAL_TO_SETTINGS.get(authSettingLabel);
    }

    public static Object sendRequest(HttpRequest request, RI_HttpCalloutUtilityParams params){
        Http httpSender = new Http();
        HttpResponse response;
        if(request != null){
            Logger.info('Sending Request...\n' + String.valueOf(request) + '\n Body: \n' + request.getBody());
            try{
                response = httpSender.send(request);
                Logger.info('Received Response:\n' + String.valueOf(response) + '\n Body: \n' + response.getBody());
            } catch(Exception e){
                Logger.error('Received Error:\n' + e.getMessage(), e);
                throw new RI_HttpCalloutUtilityHelper.HttpCalloutUtilityException(e.getMessage(), e);
            }
        } else {
            throw new HttpCalloutUtilityException(System.Label.HttpRequest_Null);
        }
        Logger.saveLog();
        return processCalloutResponse( response, params );
    }

    public static HttpRequest createRequest(RI_HttpCalloutUtilityParams params, String httpMethod){
        String endpoint;
        String baseEndpoint;
        String options;
        HttpRequest request = new HttpRequest();
        request.setMethod(httpMethod);
        Authentication_API_Settings__mdt setting;
        if(NAMED_CREDENTIAL_TO_SETTINGS.containsKey(params.urlOrNamedCredential)){
            setting = NAMED_CREDENTIAL_TO_SETTINGS.get(params.urlOrNamedCredential);
            baseEndpoint = CALLOUT + setting.Named_Credential__c;
            options = setting.Options__c;
        } else if(String.isNotBlank(params.urlOrNamedCredential)) {
            baseEndpoint = params.urlOrNamedCredential;
        } else {
            throw new HttpCalloutUtilityException(System.Label.HttpRequest_Param_NamedCredential_BLANK);
        }
        setEndpoint(request, baseEndpoint, params);
        setHeaders(request, options, params.headerMap);
        if(params.payload != null && request.getMethod() == POST || request.getMethod() == PUT || request.getMethod() == PATCH){
            setBody(request, params.payload);
        }
        if(setting != null){
            //Needs to run AFTER setEndpoint has run
            RI_HttpAuthenticationHelper.setAuthentication(request, setting, params );
        }
        request.setTimeout(120000);
        Logger.debug(request.toString());
        return request;
    }

    @TestVisible
    private static void setHeaders(HttpRequest request, String options, Map<String, Object> paramsHeaderMap) {
        Map<String, Object> headerMap;
        if (paramsHeaderMap != null) {
            headerMap = paramsHeaderMap;
        } else {
            headerMap = new Map<String, Object>();
        }
        if (String.isNotBlank(options)) {
            try {
                Map<String, Object> optionsMap = (Map<String, Object>) JSON.deserializeUntyped(options);
                headerMap.putAll(optionsMap);
            } catch (JSONException e) {
                Logger.error(e.getMessage());
                Logger.error(e.getStackTraceString());
                throw new HttpCalloutUtilityException(System.Label.Option_is_not_JSON, e);
            }
        }
        for (String headerName : headerMap.keySet()) {
            String headerValue = (String) headerMap.get(headerName);
            if (String.isNotBlank(headerValue)) {
                request.setHeader(headerName, headerValue);
            }
        }
    }


    @TestVisible
    private static HttpRequest setBody(HttpRequest request, Object payload){
        if(payload instanceof String){
            request.setBody((String) payload);
        } else if(payload instanceof Blob){
            request.setBodyAsBlob((Blob)payload);
        } else if(payload instanceof Dom.Document){
            request.setBodyDocument((Dom.Document) payload);
        } else {
            throw new HttpCalloutUtilityException(System.Label.HttpRequest_Body);
        }
        return request;
    }

    private static String concatenateStrings(String namedCredential, String path, String queryString){
        String result;
        List<String> words;
        if(String.isNotBlank(namedCredential) && String.isNotBlank(path) && String.isNotBlank(queryString)) {
            words = new List<String>{ namedCredential, path, QUERY_SYMBOL, queryString };
        } else if(String.isNotBlank(namedCredential) && String.isNotBlank(path)){
            words = new List<String>{namedCredential, path};
        } else if(String.isNotBlank(namedCredential)){
            result = namedCredential;
        } else {
            throw new HttpCalloutUtilityException(String.join(new List<String>{System.Label.Concatenation_ERROR, namedCredential, path, queryString}, ', '));
        }
        if(words != null){
            result = String.join(words, EMPTY_STRING );
        }
        return result;
    }

    private static void setEndpoint(HttpRequest request, String base, RI_HttpCalloutUtilityParams params){
        String result;
        String path;
        if(String.isNotBlank(params.pathFormat)){
            path = String.format(params.pathFormat, params.pathParams );
        } else if(String.isNotBlank(params.path)) {
            path = params.path;
        }
        try{
            result = concatenateStrings(base, path, params.queryString);
        } catch(Exception e){
            Exception newException = new HttpCalloutUtilityException(System.Label.HttpCallout_createEndpoint_Error, e);
            Logger.error(e.getMessage(), newException);
            throw  newException;
        }
        request.setEndpoint(result);
    }

    private static Object processCalloutResponse(HttpResponse response, RI_HttpCalloutUtilityParams params){
        Object result;
        RI_HttpBodyTypeEnum bodyType = params.responseBodyType;
        if(response != null && bodyType != null && response.getStatusCode() == 200){
            switch on bodyType {
                when STRING_TYPE {
                    result = (String) response.getBody();
                }
                when BLOB_TYPE {
                    result = (Blob) response.getBodyAsBlob();
                }
                when DOC_TYPE {
                    result = (Dom.Document) response.getBodyDocument();
                }
            }
        } else if(response != null && bodyType != null && String.isNotBlank(params?.httpCalloutErrorInterfaceImplName)){
                Type typeObject = Type.forName(params.httpCalloutErrorInterfaceImplName);
                RI_HttpCalloutErrorHandlerInterface impl = (RI_HttpCalloutErrorHandlerInterface) typeObject.newInstance();
                result = impl.processError(response, params);
        } else {
            throw new HttpCalloutUtilityException(System.Label.HttpResponse_ERROR + '\nWith Reponse: ' + response.getBody());
        }
        return result;
    }

    public class HttpCalloutUtilityException extends Exception { }
}