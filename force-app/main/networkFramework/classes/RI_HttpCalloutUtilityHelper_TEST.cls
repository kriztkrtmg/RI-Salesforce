@IsTest
private class RI_HttpCalloutUtilityHelper_TEST {

    private static final String MOCK_URL = 'https://www.test.com';

    private static final String DOT_RESULT_URL = 'DOT/path?param=value';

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
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        try{
            RI_HttpCalloutUtilityHelper.sendRequest(request, params);
        }catch(Exception e){
            System.assertEquals(System.Label.HttpRequest_Null , e.getMessage());
        }
    }

    @IsTest
    static void sendRequest() {
        HttpRequest request = new HttpRequest();
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        params.setUrlOrNamedCredential(DOT);
        params.setHeaderMap( new Map<String, Object>{ ACCEPT => APPLICATION_JSON } );
        Test.setMock(HttpCalloutMock.class, new RI_HttpCalloutGenericMockImpl());
        String result = (String) RI_HttpCalloutUtilityHelper.sendRequest(request, params);
        System.assertEquals(RI_HttpCalloutGenericMockImpl.JSON_RESPOMSE, result);
    }

    @IsTest
    static void createRequest() {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.BLOB_TYPE);
        params.setPayload( Blob.valueOf( RI_HttpCalloutGenericMockImpl.JSON_RESPOMSE ) );
        params.setHeaderMap( new Map<String, Object>{ ACCEPT => APPLICATION_JSON } );
        params.setPathParams(new List<String>{DOT_ID});
        params.setUrlOrNamedCredential(DOT);
        params.setPath(PATH);
        params.setQueryString(PARAM_VALUE);
        HttpRequest request = RI_HttpCalloutUtilityHelper.createRequest(params, RI_HttpCalloutUtilityHelper.GET);
        System.assertEquals(DOT_RESULT_URL, request.getEndpoint());
    }

    @IsTest
    static void createRequestNonNamedCredential() {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.BLOB_TYPE);
        params.setPayload( Blob.valueOf( RI_HttpCalloutGenericMockImpl.JSON_RESPOMSE ) );
        params.setUrlOrNamedCredential(MOCK_URL);
        params.setPath(PATH);
        params.setQueryString(PARAM_VALUE);
        HttpRequest request = RI_HttpCalloutUtilityHelper.createRequest(params, RI_HttpCalloutUtilityHelper.GET);
        System.assertEquals(MOCK_RESULT_URL, request.getEndpoint());
    }

    @IsTest
    static void createRequestCheckNoQueryString() {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.BLOB_TYPE);
        params.setPayload( Blob.valueOf( RI_HttpCalloutGenericMockImpl.JSON_RESPOMSE ) );
        params.setHeaderMap( new Map<String, Object>{ ACCEPT => APPLICATION_JSON } );
        params.setUrlOrNamedCredential(MOCK_URL);
        params.setPath(PATH);
        HttpRequest request = RI_HttpCalloutUtilityHelper.createRequest(params, RI_HttpCalloutUtilityHelper.GET);
        System.assertEquals(NO_QUERY_STRING_RESULT_URL, request.getEndpoint());
    }

    @IsTest
    static void createRequestCheckOnlyUrl() {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.DOC_TYPE);
        params.setPayload( new Dom.Document() );
        params.setHeaderMap( new Map<String, Object>{ ACCEPT => APPLICATION_JSON } );
        params.setUrlOrNamedCredential(MOCK_URL);
        HttpRequest request = RI_HttpCalloutUtilityHelper.createRequest(params, RI_HttpCalloutUtilityHelper.GET);
        System.assertEquals(MOCK_URL, request.getEndpoint());
    }
    @IsTest
    static void setHeader() {
        HttpRequest request = new HttpRequest();
        RI_HttpCalloutUtilityHelper.setHeaders(request, OPTION_HEADER, new Map<String, Object>() );
        System.assertEquals(APPLICATION_JSON ,request.getHeader(ACCEPT));
    }

    @IsTest
    static void setHeaderJsonException() {
        HttpRequest request = new HttpRequest();
        try {
            RI_HttpCalloutUtilityHelper.setHeaders(request, WRONG_JSON_STRING, null );
        } catch (RI_HttpCalloutUtilityHelper.HttpCalloutUtilityException e){
            System.assertEquals(System.Label.Option_is_not_JSON, e.getMessage());
        }
    }

    @IsTest
    static void setBody() {
        HttpRequest requestStringg = new HttpRequest();
        RI_HttpCalloutUtilityHelper.setBody(requestStringg, MOCK_RESULT_URL);
        System.assertEquals(MOCK_RESULT_URL, requestStringg.getBody());
        HttpRequest requestBlob = new HttpRequest();
        RI_HttpCalloutUtilityHelper.setBody(requestBlob, Blob.valueOf(MOCK_RESULT_URL));
        System.assertEquals(Blob.valueOf(MOCK_RESULT_URL), requestBlob.getBodyAsBlob());
        HttpRequest requestDoc = new HttpRequest();
        Dom.Document doc = new Dom.Document();
        RI_HttpCalloutUtilityHelper.setBody(requestDoc, doc);
        System.assertEquals(doc, requestDoc.getBodyDocument());

    }
}