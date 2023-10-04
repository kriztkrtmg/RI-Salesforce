@IsTest
private class HttpCalloutUtilityHelper_TEST {

    private static final String MOCK_URL = 'https://www.test.com';

    private static final String DOT_RESULT_URL = 'callout:dot/path?param=value';

    private static final String MOCK_RESULT_URL = 'https://www.test.com/path?param=value';

    private static final String NO_QUERY_STRING_RESULT_URL = 'https://www.test.com/path';

    private static final String OPTION_HEADER =  '{"accept" : "application/json"}';

    private static final String WRONG_JSON_STRING =  '{"accept" , "application/json"';

    private static final String ACCEPT = 'accept';

    private static final String APPLICATION_JSON = 'application/json';

    private static final String PATH = '/path';

    private static final String PARAM_VALUE = 'param=value';

    private static final String DOT = 'DOT';

    private static final String DOT_ID = '123456';

    @IsTest
    static void sendRequestNullRequest() {
        HttpRequest request;
        HttpCalloutUtilityParams params = new HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE);
        try{
            HttpCalloutUtilityHelper.sendRequest(request, params);
        }catch(Exception e){
            System.assertEquals(System.Label.HttpRequest_Null , e.getMessage());
        }
    }

    @IsTest
    static void sendRequest() {
        HttpRequest request = new HttpRequest();
        HttpCalloutUtilityParams params = new HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE);
        params.setUrlOrNamedCredential(DOT);
        params.setHeaderMap( new Map<String, Object>{ ACCEPT => APPLICATION_JSON } );
        Test.setMock(HttpCalloutMock.class, new HttpCalloutGenericMockImpl());
        String result = (String) HttpCalloutUtilityHelper.sendRequest(request, params);
        System.assertEquals(HttpCalloutGenericMockImpl.JSON_RESPOMSE, result);
    }

    @IsTest
    static void createRequest() {
        HttpCalloutUtilityParams params = new HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(HttpBodyTypeEnum.BLOB_TYPE);
        params.setPayload( Blob.valueOf( HttpCalloutGenericMockImpl.JSON_RESPOMSE ) );
        params.setHeaderMap( new Map<String, Object>{ ACCEPT => APPLICATION_JSON } );
        params.setPathParams(new List<String>{DOT_ID});
        params.setUrlOrNamedCredential(DOT);
        params.setPath(PATH);
        params.setQueryString(PARAM_VALUE);
        HttpRequest request = HttpCalloutUtilityHelper.createRequest(params, HttpCalloutUtilityHelper.GET);
        System.assertEquals(DOT_RESULT_URL, request.getEndpoint());
    }

    @IsTest
    static void createRequestNonNamedCredential() {
        HttpCalloutUtilityParams params = new HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(HttpBodyTypeEnum.BLOB_TYPE);
        params.setPayload( Blob.valueOf( HttpCalloutGenericMockImpl.JSON_RESPOMSE ) );
        params.setUrlOrNamedCredential(MOCK_URL);
        params.setPath(PATH);
        params.setQueryString(PARAM_VALUE);
        HttpRequest request = HttpCalloutUtilityHelper.createRequest(params, HttpCalloutUtilityHelper.GET);
        System.assertEquals(MOCK_RESULT_URL, request.getEndpoint());
    }

    @IsTest
    static void createRequestCheckNoQueryString() {
        HttpCalloutUtilityParams params = new HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(HttpBodyTypeEnum.BLOB_TYPE);
        params.setPayload( Blob.valueOf( HttpCalloutGenericMockImpl.JSON_RESPOMSE ) );
        params.setHeaderMap( new Map<String, Object>{ ACCEPT => APPLICATION_JSON } );
        params.setUrlOrNamedCredential(MOCK_URL);
        params.setPath(PATH);
        HttpRequest request = HttpCalloutUtilityHelper.createRequest(params, HttpCalloutUtilityHelper.GET);
        System.assertEquals(NO_QUERY_STRING_RESULT_URL, request.getEndpoint());
    }

    @IsTest
    static void createRequestCheckOnlyUrl() {
        HttpCalloutUtilityParams params = new HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(HttpBodyTypeEnum.DOC_TYPE);
        params.setPayload( new Dom.Document() );
        params.setHeaderMap( new Map<String, Object>{ ACCEPT => APPLICATION_JSON } );
        params.setUrlOrNamedCredential(MOCK_URL);
        HttpRequest request = HttpCalloutUtilityHelper.createRequest(params, HttpCalloutUtilityHelper.GET);
        System.assertEquals(MOCK_URL, request.getEndpoint());
    }
    @IsTest
    static void setHeader() {
        HttpRequest request = new HttpRequest();
        HttpCalloutUtilityHelper.setHeaders(request, OPTION_HEADER, new Map<String, Object>() );
        System.assertEquals(APPLICATION_JSON ,request.getHeader(ACCEPT));
    }

    @IsTest
    static void setHeaderJsonException() {
        HttpRequest request = new HttpRequest();
        try {
            HttpCalloutUtilityHelper.setHeaders(request, WRONG_JSON_STRING, null );
        } catch (HttpCalloutUtilityHelper.HttpCalloutUtilityException e){
            System.assertEquals(System.Label.Option_is_not_JSON, e.getMessage());
        }
    }

    @IsTest
    static void setBody() {
        HttpRequest requestStringg = new HttpRequest();
        HttpCalloutUtilityHelper.setBody(requestStringg, MOCK_RESULT_URL);
        System.assertEquals(MOCK_RESULT_URL, requestStringg.getBody());
        HttpRequest requestBlob = new HttpRequest();
        HttpCalloutUtilityHelper.setBody(requestBlob, Blob.valueOf(MOCK_RESULT_URL));
        System.assertEquals(Blob.valueOf(MOCK_RESULT_URL), requestBlob.getBodyAsBlob());
        HttpRequest requestDoc = new HttpRequest();
        Dom.Document doc = new Dom.Document();
        HttpCalloutUtilityHelper.setBody(requestDoc, doc);
        System.assertEquals(doc, requestDoc.getBodyDocument());

    }
}