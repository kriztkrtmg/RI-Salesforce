public with sharing class RI_HttpCalloutUtilityParams {

    private static final String PARAM_URL_OR_NAMED_CREDENTIAL = 'urlOrNamedCredential ';

    public String urlOrNamedCredential;
    public String path;
    public String pathFormat;
    public String queryString;
    public String key;
    public Map<String, Object> headerMap;
    public RI_HttpBodyTypeEnum responseBodyType;
    public Object payload;
    public List<String> pathParams;
    public String httpCalloutErrorInterfaceImplName;

    @SuppressWarnings('PMD.EmptyStatementBlock')
    public RI_HttpCalloutUtilityParams(){}

    public RI_HttpCalloutUtilityParams setUrlOrNamedCredential(String urlOrNamedCredential){
        this.urlOrNamedCredential = urlOrNamedCredential;
        return this;
    }

    public RI_HttpCalloutUtilityParams setPath(String path){
        this.path = path;
        return this;
    }

    public RI_HttpCalloutUtilityParams setPathFormat(String pathFormat){
        this.pathFormat = pathFormat;
        return this;
    }

    public RI_HttpCalloutUtilityParams setQueryString(String queryString){
        this.queryString = queryString;
        return this;
    }

    public RI_HttpCalloutUtilityParams setKey(String key){
        this.key = key;
        return this;
    }

    public RI_HttpCalloutUtilityParams setHeaderMap(Map<String, Object> headerMap){
        this.headerMap = headerMap;
        return this;
    }

    public RI_HttpCalloutUtilityParams setHttpBodyTypeEnum(RI_HttpBodyTypeEnum responseBodyType){
        this.responseBodyType = responseBodyType;
        return this;
    }

    public RI_HttpCalloutUtilityParams setPayload(Object payload){
        this.payload = payload;
        return this;
    }

    public RI_HttpCalloutUtilityParams setPathParams(List<String> pathParams){
        this.pathParams = pathParams;
        return this;
    }

    public RI_HttpCalloutUtilityParams setErrorHandlerInterfaceImplName(String errorHandlerInterfaceName){
        this.httpCalloutErrorInterfaceImplName = errorHandlerInterfaceName;
        return this;
    }

    public override String toString(){
        return PARAM_URL_OR_NAMED_CREDENTIAL + this.urlOrNamedCredential;
    }

}