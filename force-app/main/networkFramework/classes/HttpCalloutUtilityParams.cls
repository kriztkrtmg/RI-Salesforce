public with sharing class HttpCalloutUtilityParams {

    private static final String PARAM_URL_OR_NAMED_CREDENTIAL = 'urlOrNamedCredential ';

    public String urlOrNamedCredential;
    public String path;
    public String pathFormat;
    public String queryString;
    public String key;
    public Map<String, Object> headerMap;
    public HttpBodyTypeEnum responseBodyType;
    public Object payload;
    public List<String> pathParams;
    public String httpCalloutErrorInterfaceImplName;

    @SuppressWarnings('PMD.EmptyStatementBlock')
    public HttpCalloutUtilityParams(){}

    public HttpCalloutUtilityParams setUrlOrNamedCredential(String urlOrNamedCredential){
        this.urlOrNamedCredential = urlOrNamedCredential;
        return this;
    }

    public HttpCalloutUtilityParams setPath(String path){
        this.path = path;
        return this;
    }

    public HttpCalloutUtilityParams setPathFormat(String pathFormat){
        this.pathFormat = pathFormat;
        return this;
    }

    public HttpCalloutUtilityParams setQueryString(String queryString){
        this.queryString = queryString;
        return this;
    }

    public HttpCalloutUtilityParams setKey(String key){
        this.key = key;
        return this;
    }

    public HttpCalloutUtilityParams setHeaderMap(Map<String, Object> headerMap){
        this.headerMap = headerMap;
        return this;
    }

    public HttpCalloutUtilityParams setHttpBodyTypeEnum(HttpBodyTypeEnum responseBodyType){
        this.responseBodyType = responseBodyType;
        return this;
    }

    public HttpCalloutUtilityParams setPayload(Object payload){
        this.payload = payload;
        return this;
    }

    public HttpCalloutUtilityParams setPathParams(List<String> pathParams){
        this.pathParams = pathParams;
        return this;
    }

    public HttpCalloutUtilityParams setErrorHandlerInterfaceImplName(String errorHandlerInterfaceName){
        this.httpCalloutErrorInterfaceImplName = errorHandlerInterfaceName;
        return this;
    }

    public override String toString(){
        return PARAM_URL_OR_NAMED_CREDENTIAL + this.urlOrNamedCredential;
    }

}